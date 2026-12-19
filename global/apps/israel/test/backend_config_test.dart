import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/backend_config.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/notifier_api.dart';
import 'package:pdd_israel/data/services/web_oauth_state.dart';

void main() {
  test('Only supported identities can be restored from a saved profile', () {
    expect(AuthProviderType.values.map((p) => p.name), [
      'google',
      'apple',
      'telegram',
      'review',
    ]);
    UserProfile restore(String provider) => UserProfile.fromMap({
      'id': '${provider}_123',
      'name': 'Test',
      'email': '',
      'provider': provider,
    });
    for (final provider in AuthProviderType.values) {
      expect(restore(provider.name).provider, provider);
    }
    expect(() => restore('removed'), throwsFormatException);
  });

  test('Only an Apple redirect can resume a browser login', () {
    final now = DateTime.now();
    final state = newWebOAuthState();
    Map<String, String> resume(String provider) => validateWebOAuthReturn(
      {'provider': provider, 'state': state},
      {
        'provider': provider,
        'startedAt': now.millisecondsSinceEpoch,
        'state': state,
        'nonce': 'saved',
      },
      now,
    );
    expect(resume('apple')['expected_nonce'], 'saved');
    expect(resume('removed')['error'], 'invalid_state');
    expect(resume('telegram')['error'], 'invalid_state');
  });

  test('Israel uses a single API origin even on retry and cold launch', () {
    const origin = 'https://pdd-israel-api.sergei-pdd.workers.dev';
    expect(CountryConfig.current.code, 'il');
    expect(CountryConfig.current.androidPackageName, BackendConfig.appId);
    expect(BackendConfig.notifierHosts, [origin]);
    expect(BackendConfig.telemetryHosts, [origin]);
    expect(NotifierApi.uri('/api/user/progress').origin, origin);
    final headers = AuthService.instance.serverHeaders;
    expect(headers['x-pdd-app'], 'online.pdddrive.israel');
    expect(headers.containsKey('authorization'), isFalse);
  });
}
