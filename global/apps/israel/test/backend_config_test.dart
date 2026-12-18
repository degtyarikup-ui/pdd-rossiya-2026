import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/backend_config.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/notifier_api.dart';

void main() {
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
