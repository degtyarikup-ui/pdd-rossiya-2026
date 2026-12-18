import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/notifier_api.dart';

typedef LavaPlan = ({
  bool renewing,
  String reference,
  DateTime expiresAt,
  num amount,
  String currency,
  String period,
});

enum LavaOrigin { web, android, ios }

/// The account check is not a credential. The browser still has to sign in.
class LavaSubscription {
  static Future<bool> available() async {
    try {
      final response = await NotifierApi.get('/api/lava/available');
      return response.statusCode == 200 &&
          jsonDecode(response.body)['available'] == true;
    } catch (_) {
      return false;
    }
  }

  static Uri checkout(String id, {required LavaOrigin origin}) {
    final rng = Random.secure();
    final salt = List.generate(
      16,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final match = sha256.convert(utf8.encode('$salt:$id'));
    return Uri.parse(CountryConfig.current.webUrl).replace(
      path: '/lava/',
      fragment: "from=${origin.name}&match=$salt.$match",
    );
  }

  static Future<LavaPlan?> manage({String? cancel}) async {
    final auth = AuthService.instance;
    final user = auth.currentUser;
    final revision = auth.accountRevision;
    if (!auth.hasServerSession || user == null) throw StateError('session');
    final response = await NotifierApi.post(
      '/api/user/lava',
      idempotent: cancel == null,
      headers: auth.serverHeaders,
      body: jsonEncode({
        'userId': user.id,
        'action': cancel == null ? 'status' : 'cancel',
        'reference': ?cancel,
      }),
    );
    if (response.statusCode != 200 ||
        revision != auth.accountRevision ||
        user.id != auth.currentUser?.id) {
      throw StateError('subscription unavailable');
    }
    final data = jsonDecode(response.body);
    if (cancel == null && data['state'] == 'none') return null;
    final expiry = DateTime.tryParse(data['expiresAt'] as String? ?? '');
    final amount = data['amount'];
    if (data['state'] != 'paid' ||
        expiry == null ||
        !const ['RUB', 'USD'].contains(data['currency'] ?? 'RUB') ||
        amount is! num ||
        !amount.isFinite ||
        amount <= 0 ||
        !const {
          'MONTHLY',
          'PERIOD_90_DAYS',
          'PERIOD_180_DAYS',
        }.contains(data['period']) ||
        data['reference'] is! String ||
        (data['reference'] as String).isEmpty ||
        (cancel != null &&
            (data['renewing'] != false || data['reference'] != cancel))) {
      throw StateError('unconfirmed');
    }
    return (
      expiresAt: expiry.toLocal(),
      amount: amount,
      currency: data['currency'] as String? ?? 'RUB',
      period: data['period'] as String,
      renewing: data['renewing'] as bool,
      reference: data['reference'] as String,
    );
  }
}
