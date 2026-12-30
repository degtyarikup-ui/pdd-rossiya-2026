import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/notifier_api.dart';
import 'package:pdd_app/data/services/payment_mode.dart';
import 'package:pdd_app/data/services/premium_service.dart';

enum CheckoutPhase { ready, creating, pending, paid, existing }

enum CheckoutIssue { promo, network, rejected, priceChanged, email, account }

typedef CheckoutOffer = ({String period, num amount, String currency});

class CheckoutSnapshot {
  const CheckoutSnapshot(
    this.phase, {
    this.offers = const [],
    this.url,
    this.open = false,
    this.discounted = false,
    this.retry,
    this.failed = false,
    this.grantApplied = false,
    this.expires,
    this.switchFrom,
  });

  final CheckoutPhase phase;
  final List<CheckoutOffer> offers;
  final Uri? url;
  final bool open;
  final bool discounted;
  final Duration? retry;
  final bool failed;
  final bool grantApplied;
  final DateTime? expires;
  final String? switchFrom;

  static CheckoutOffer _readOffer(dynamic item) {
    final currency = item['currency'] as String? ?? 'RUB';
    if (!const ['RUB', 'USD'].contains(currency)) throw CheckoutIssue.network;
    final period = item['period'] as String;
    final amount = item['amount'] as num;
    if (!const [
          'MONTHLY',
          'PERIOD_90_DAYS',
          'PERIOD_180_DAYS',
        ].contains(period) ||
        amount <= 0 ||
        !amount.isFinite ||
        (amount * 100).round() / 100 != amount) {
      throw CheckoutIssue.network;
    }
    return (period: period, amount: amount, currency: currency);
  }

  factory CheckoutSnapshot.parse(
    Map<String, dynamic> data, {
    CheckoutOffer? requested,
  }) {
    final phase = CheckoutPhase.values.firstWhere(
      (p) => p.name == data['state'],
      orElse: () => throw CheckoutIssue.network,
    );
    if (phase == CheckoutPhase.ready) {
      final offers = (data['plans'] as List).map(_readOffer).toList();
      if (offers.isEmpty ||
          offers.map((e) => (e.period, e.currency)).toSet().length !=
              offers.length) {
        throw CheckoutIssue.network;
      }
      return CheckoutSnapshot(
        phase,
        offers: offers,
        switchFrom: data["switchFrom"] as String?,
        failed: data['failed'] == true,
      );
    }
    if (phase == CheckoutPhase.creating) {
      final ms = data['retryAfterMs'] as int? ?? 10000;
      return CheckoutSnapshot(
        phase,
        retry: Duration(milliseconds: ms.clamp(1000, 60000) + 250),
      );
    }
    if (phase == CheckoutPhase.pending) {
      final offer = _readOffer(data);
      final raw = data['paymentUrl'] as String?;
      final uri = raw == null ? null : Uri.tryParse(raw);
      if (raw != null &&
          (uri == null ||
              uri.scheme != 'https' ||
              uri.userInfo.isNotEmpty ||
              uri.hasPort ||
              !(uri.host == 'lava.top' || uri.host.endsWith('.lava.top')))) {
        throw CheckoutIssue.network;
      }
      return CheckoutSnapshot(
        phase,
        offers: [offer],
        switchFrom: data['canSwitch'] == true
            ? data['reference'] as String?
            : null,
        url: uri,
        discounted: data['discounted'] == true,
        open:
            uri != null &&
            requested == offer &&
            (data['created'] == true || data['resume'] == true),
      );
    }
    return CheckoutSnapshot(
      phase,
      expires: DateTime.tryParse(data['expiresAt'] as String? ?? ''),
    );
  }
}

/// Bound to one app session. Changing the receipt address never changes the owner.
class MobileCheckout {
  static bool get enabled =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final int _revision = AuthService.instance.accountRevision;
  final UserProfile owner = AuthService.instance.currentUser!;
  bool get current =>
      AuthService.instance.hasServerSession &&
      AuthService.instance.accountRevision == _revision &&
      AuthService.instance.currentUser?.id == owner.id;

  Future<CheckoutSnapshot> _send({
    CheckoutOffer? offer,
    String? email,
    String? promoCode,
    String? attempt,
    CheckoutOffer? recovering,
    String? switchFrom,
  }) async {
    if (!enabled || !current) throw CheckoutIssue.account;
    final premium = PremiumService.instance;
    final entitlementRevision = premium.entitlementRevision;
    final headers = AuthService.instance.serverHeaders;
    const path = '/api/user/lava';
    final body = jsonEncode({
      'userId': owner.id,
      'store': PaymentStore.current!.id,
      'action': offer == null ? 'checkout' : 'create',
      'platform': defaultTargetPlatform == TargetPlatform.iOS
          ? 'ios'
          : 'android',
      'attempt': ?attempt,
      'cardCurrencies': true,
      'includeAccess': true,
      'switchFrom': ?switchFrom,
      if (offer != null) ...{
        'period': offer.period,
        'currency': offer.currency,
        'amount': offer.amount,
        'email': email,
        'promoCode': ?promoCode,
        'consent': true,
      },
    });
    final response = offer == null
        ? await NotifierApi.post(
            path,
            headers: headers,
            body: body,
            idempotent: true,
            stillWanted: () => current,
            attempts: const [Duration(seconds: 12), Duration(seconds: 12)],
            readDeadline: const Duration(seconds: 15),
          )
        : await NotifierApi.postOnce(
            path,
            headers: headers,
            body: body,
            timeout: const Duration(seconds: 40),
          );
    if (!current || response.statusCode == 401 || response.statusCode == 403) {
      throw CheckoutIssue.account;
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw switch (data['error']) {
        'price_changed' => CheckoutIssue.priceChanged,
        'invoice_rejected' => CheckoutIssue.rejected,
        'promo_rejected' => CheckoutIssue.promo,
        'invalid_consent' => CheckoutIssue.email,
        _ => CheckoutIssue.network,
      };
    }
    final snapshot = CheckoutSnapshot.parse(
      data,
      requested: offer ?? recovering,
    );
    final access = data['access'];
    // Only accept the authenticated account's exact, positive Lava grant.
    // A missing or conflicting snapshot still goes through /api/user/status.
    if (snapshot.phase == CheckoutPhase.paid &&
        snapshot.expires?.isAfter(DateTime.now()) == true &&
        access is Map<String, dynamic> &&
        access['userId'] == owner.id &&
        access['premiumSource'] == 'lava' &&
        access['isPremium'] == true &&
        access['premiumExpiresAt'] == data['expiresAt'] &&
        (!premium.isPremium ||
            premium.expiresAt?.isAfter(snapshot.expires!) == false)) {
      final applied = await premium.applyVerifiedGrant(
        access,
        accountId: owner.id,
        accountRevision: _revision,
        entitlementRevision: entitlementRevision,
      );
      if (!current) throw CheckoutIssue.account;
      if (applied) {
        return CheckoutSnapshot(
          CheckoutPhase.paid,
          expires: snapshot.expires,
          grantApplied: true,
        );
      }
    }
    return snapshot;
  }

  Future<CheckoutSnapshot> read({String? switchFrom}) =>
      _send(switchFrom: switchFrom);

  Future<CheckoutSnapshot> start(
    CheckoutOffer offer,
    String email, {
    String? promoCode,
    String? switchFrom,
  }) async {
    final rng = Random.secure();
    final attempt = List.generate(
      32,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    try {
      return await _send(
        offer: offer,
        email: email,
        promoCode: promoCode,
        attempt: attempt,
        switchFrom: switchFrom,
      );
    } catch (e) {
      if (e is CheckoutIssue && e != CheckoutIssue.network) rethrow;
      // If delivery was ambiguous, only read this attempt. Never repeat a debit.
      final recovered = await _send(attempt: attempt, recovering: offer);
      if (recovered.phase == CheckoutPhase.ready) throw CheckoutIssue.network;
      return recovered;
    }
  }
}
