import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'play_store.dart';
export 'play_store.dart' show SerbiaOffer;

enum BillingStatus {
  idle,
  loading,
  ready,
  unavailable,
  purchasing,
  pending,
  restored,
  empty,
  canceled,
  error,
}

typedef VerifySerbiaPurchase =
    Future<DateTime?> Function(String productId, String token);

Future<DateTime?> verifySerbiaPurchase(String productId, String token) async {
  final response = await http
      .post(
        Uri.https(
          'pdd-install-notifier.sergei-pdd.workers.dev',
          '/api/serbia/google-play/verify',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'productId': productId, 'purchaseToken': token}),
      )
      .timeout(const Duration(seconds: 30));
  if (response.statusCode == 400 || response.statusCode == 422) return null;
  if (response.statusCode != 200) throw StateError('Verification unavailable');
  final body = jsonDecode(response.body);
  if (body is! Map ||
      body['productId'] != productId ||
      body['active'] is! bool) {
    throw const FormatException('Invalid verification response');
  }
  if (body['active'] == false) return null;
  return DateTime.parse(body['expiresAt'] as String).toUtc();
}

class SerbiaBilling extends ChangeNotifier {
  SerbiaBilling({
    required SerbiaStore store,
    required SharedPreferences prefs,
    VerifySerbiaPurchase verify = verifySerbiaPurchase,
    DateTime Function()? now,
  }) : _store = store,
       _prefs = prefs,
       _verify = verify,
       _now = now ?? DateTime.now {
    try {
      final data =
          jsonDecode(prefs.getString(_cacheKey) ?? '{}')
              as Map<String, dynamic>;
      for (final entry in data.entries) {
        final expiry = DateTime.tryParse(entry.value as String)?.toUtc();
        if (expiry != null && expiry.isAfter(_now())) {
          _grants[entry.key] = expiry;
        }
      }
    } catch (_) {
      _grants.clear();
    }
    _scheduleExpiry();
  }

  SerbiaBilling.unavailable()
    : _store = null,
      _prefs = null,
      _verify = verifySerbiaPurchase,
      _now = DateTime.now,
      _status = BillingStatus.unavailable;

  static const _cacheKey = 'rs.googlePlay.verifiedExpiries.v1';
  static const _storeTimeout = Duration(seconds: 20);
  final SerbiaStore? _store;
  final SharedPreferences? _prefs;
  final VerifySerbiaPurchase _verify;
  final DateTime Function() _now;
  final _grants = <String, DateTime>{};
  final _unverified = <String>{};
  bool _ownershipUnknown = false;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Future<void> _tail = Future.value();
  Future<void>? _refreshing;
  Timer? _expiryTimer;
  Timer? _retry;
  Timer? _checkoutTimeout;
  String? _checkout;
  int _retrySeconds = 15;
  bool _disposed = false;
  List<SerbiaOffer> _offers = const [];
  BillingStatus _status = BillingStatus.idle;

  BillingStatus get status => _status;
  List<SerbiaOffer> get offers => _offers;
  bool get busy =>
      _checkout != null ||
      _status == BillingStatus.loading ||
      _status == BillingStatus.purchasing;
  DateTime? get expiresAt {
    DateTime? latest;
    for (final expiry in _grants.values) {
      if (expiry.isAfter(_now()) &&
          (latest == null || expiry.isAfter(latest))) {
        latest = expiry;
      }
    }
    return latest;
  }

  bool get isPremium => expiresAt != null;

  // Avoid a second charge through another product while ownership is uncertain.
  bool get awaitingVerification => _ownershipUnknown || _unverified.isNotEmpty;

  Future<void> start() {
    final store = _store;
    if (_disposed || store == null) return Future.value();
    _subscription ??= store.updates.listen(
      (purchases) {
        unawaited(
          _enqueue(() async {
            final outcome = await _process(purchases, inventory: false);
            if (outcome != null) _setStatus(outcome);
          }),
        );
      },
      onError: (Object _) {
        _finishCheckout();
        _setStatus(BillingStatus.error);
        _scheduleRetry();
      },
    );
    return refresh();
  }

  Future<void> _enqueue(Future<void> Function() task) {
    _tail = _tail.then((_) async {
      if (_disposed) return;
      try {
        await task();
      } catch (_) {
        _setStatus(BillingStatus.error);
        _scheduleRetry();
      }
    });
    return _tail;
  }

  Future<void> refresh() {
    if (_store == null || _disposed) return Future.value();
    return _refreshing ??= _enqueue(
      () => _sync(explicitRestore: false),
    ).whenComplete(() => _refreshing = null);
  }

  Future<void> restore() => _enqueue(() => _sync(explicitRestore: true));

  Future<void> _sync({required bool explicitRestore}) async {
    final store = _store;
    if (store == null) return;
    if (_checkout == null &&
        (explicitRestore || _status == BillingStatus.idle)) {
      _setStatus(BillingStatus.loading);
    }
    if (!await store.available().timeout(_storeTimeout)) {
      _offers = const [];
      if (_checkout == null) _setStatus(BillingStatus.unavailable);
      if (awaitingVerification) _scheduleRetry();
      return;
    }
    // A catalog failure must not stop existing customers restoring access.
    try {
      _offers = await store.loadOffers().timeout(_storeTimeout);
    } catch (_) {
      _offers = const [];
    }
    late final List<PurchaseDetails> purchases;
    try {
      purchases = await store.owned().timeout(_storeTimeout);
      _ownershipUnknown = false;
    } catch (_) {
      _ownershipUnknown = true;
      rethrow;
    }
    final outcome = await _process(purchases, inventory: true);
    if (_checkout != null) {
      _setStatus(BillingStatus.purchasing);
    } else if (outcome == BillingStatus.error ||
        outcome == BillingStatus.pending) {
      _setStatus(outcome!);
    } else if (explicitRestore) {
      _setStatus(isPremium ? BillingStatus.restored : BillingStatus.empty);
    } else {
      _setStatus(
        _offers.isEmpty ? BillingStatus.unavailable : BillingStatus.ready,
      );
    }
  }

  Future<void> buy(SerbiaOffer offer) async {
    final store = _store;
    if (store == null ||
        _disposed ||
        busy ||
        awaitingVerification ||
        status == BillingStatus.pending ||
        isPremium) {
      return;
    }
    if (!_offers.contains(offer)) {
      _setStatus(BillingStatus.error);
      return;
    }
    _checkout = offer.productId;
    _setStatus(BillingStatus.purchasing);
    try {
      if (!await store.launch(offer).timeout(_storeTimeout)) {
        throw StateError('Checkout unavailable');
      }
      if (!_disposed && _checkout == offer.productId) {
        _checkoutTimeout = Timer(const Duration(minutes: 2), () {
          _finishCheckout();
          unawaited(restore());
        });
      }
    } catch (_) {
      if (_checkout == offer.productId) {
        _finishCheckout();
        _setStatus(BillingStatus.error);
      }
    }
  }

  Future<BillingStatus?> _process(
    List<PurchaseDetails> purchases, {
    required bool inventory,
  }) async {
    final owned = <String>{};
    bool failed = false,
        pending = false,
        canceled = false,
        completed = false,
        rejected = false;
    for (final purchase in purchases) {
      if (_disposed) return null;
      final productId = purchase.productID;
      // Play can return an empty product on error or cancellation of the sheet.
      final current =
          _checkout != null && (productId.isEmpty || productId == _checkout);
      if (!serbiaProductIds.contains(productId) &&
          !(current && productId.isEmpty)) {
        continue;
      }
      if (current) _finishCheckout();
      final token = purchase.verificationData.serverVerificationData;
      final key = sha256
          .convert(utf8.encode(jsonEncode([productId, token])))
          .toString();
      switch (purchase.status) {
        case PurchaseStatus.canceled:
          canceled = true;
        case PurchaseStatus.error:
          failed = true;
        case PurchaseStatus.pending:
          pending = true;
        case PurchaseStatus.restored:
        case PurchaseStatus.purchased:
          if (token.isEmpty || !serbiaProductIds.contains(productId)) {
            failed = true;
            continue;
          }
          owned.add(key);
          _unverified.add(key);
          try {
            // The verification endpoint acknowledges active purchases in Google Play.
            final expires = await _verify(productId, token);
            if (_disposed) return null;
            _unverified.remove(key);
            if (expires != null && expires.isAfter(_now())) {
              _grants[key] = expires.toUtc();
              completed = true;
            } else {
              _grants.remove(key);
              rejected = true;
            }
          } catch (_) {
            failed = true;
          }
      }
    }
    if (_disposed) return null;
    // A successful ownership query is scoped to the current Play account.
    if (inventory) {
      _grants.removeWhere((key, _) => !owned.contains(key));
      _unverified.removeWhere((key) => !owned.contains(key));
    }
    _grants.removeWhere((_, expiry) => !expiry.isAfter(_now()));
    await _prefs?.setString(
      _cacheKey,
      jsonEncode(
        _grants.map((key, expiry) => MapEntry(key, expiry.toIso8601String())),
      ),
    );
    _scheduleExpiry();
    if (failed) {
      _scheduleRetry();
      return BillingStatus.error;
    }
    if (inventory) {
      _retry?.cancel();
      _retry = null;
      _retrySeconds = 15;
    }
    if (pending) return BillingStatus.pending;
    if (completed) return BillingStatus.restored;
    if (canceled) return BillingStatus.canceled;
    if (rejected && !inventory) return BillingStatus.error;
    return null;
  }

  void _scheduleRetry() {
    if (_disposed || _retry?.isActive == true) return;
    _retry = Timer(Duration(seconds: _retrySeconds), () {
      _retry = null;
      unawaited(refresh());
    });
    _retrySeconds = (_retrySeconds * 2).clamp(15, 300);
  }

  void _scheduleExpiry() {
    _expiryTimer?.cancel();
    final expiry = expiresAt;
    if (_disposed || expiry == null) return;
    _expiryTimer = Timer(expiry.difference(_now()), () {
      if (_disposed) return;
      notifyListeners();
      unawaited(refresh());
    });
  }

  void _setStatus(BillingStatus value) {
    if (_disposed) return;
    _status = value;
    notifyListeners();
  }

  void _finishCheckout() {
    _checkout = null;
    _checkoutTimeout?.cancel();
    _checkoutTimeout = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _finishCheckout();
    _retry?.cancel();
    _expiryTimer?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
