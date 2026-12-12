import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/install_reporter.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    NotifierRoute.reset();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    PackageInfo.setMockInitialValues(
      appName: 'Test',
      packageName: 'ru.pdd.pddApp',
      version: '2.1.4',
      buildNumber: '51',
      buildSignature: '',
      installerStore: 'com.apple.appstore',
    );
  });
  tearDown(() {
    NotifierRoute.reset();
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'fresh launch stays new after startup services write settings',
    () async {
      SharedPreferences.setMockInitialValues({});
      await InstallReporter.captureLaunchState();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('startup_setting', true);
      Map<String, dynamic>? payload;
      await http.runWithClient(
        () => InstallReporter.reportIfNeeded(),
        () => MockClient((request) async {
          payload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('{}', 200);
        }),
      );
      expect(payload?['kind'], 'new');
      expect(payload?['source'], 'App Store');
      expect(payload?['install_id'], isNotEmpty);
      expect(prefs.getBool('install_reported'), isTrue);
    },
  );

  test('existing progress without an old report sends update once', () async {
    SharedPreferences.setMockInitialValues({
      'progress': 'saved',
      'install_id': 'existing-id',
    });
    await InstallReporter.captureLaunchState();
    var requests = 0;
    await http.runWithClient(
      () async {
        await InstallReporter.reportIfNeeded();
        await InstallReporter.captureLaunchState();
        await InstallReporter.reportIfNeeded();
      },
      () => MockClient((request) async {
        requests++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['kind'], 'update');
        expect(body['install_id'], 'existing-id');
        return http.Response('{}', 200);
      }),
    );
    expect(requests, 1);
  });

  test(
    'an already reported installation does not report after app update',
    () async {
      SharedPreferences.setMockInitialValues({
        'install_reported': true,
        'install_id': 'old-id',
        'progress': 'saved',
      });
      await InstallReporter.captureLaunchState();
      await http.runWithClient(
        () => InstallReporter.reportIfNeeded(),
        () => MockClient((_) async {
          fail('an application update must not submit another installation');
        }),
      );
    },
  );

  test(
    'first report uses the fallback without changing its payload or ID',
    () async {
      SharedPreferences.setMockInitialValues({});
      await InstallReporter.captureLaunchState();
      final hosts = <String>[];
      final bodies = <String>[];
      await http.runWithClient(
        () async {
          await InstallReporter.reportIfNeeded();
          await InstallReporter.reportIfNeeded();
        },
        () => MockClient((request) async {
          hosts.add(request.url.host);
          bodies.add(request.body);
          if (hosts.length == 1) {
            throw http.ClientException(
              'primary route unreachable',
              request.url,
            );
          }
          return http.Response('{"ok":true}', 200);
        }),
      );
      expect(hosts, [
        Uri.parse(BackendConfig.notifierFallbackUrl).host,
        Uri.parse(BackendConfig.notifierUrl).host,
      ]);
      expect(hosts, hasLength(2));
      expect(bodies.last, bodies.first);
      expect((jsonDecode(bodies.first) as Map)['kind'], 'new');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('install_reported'), isTrue);
    },
  );

  test(
    'a fresh install stays new after offline restart and saved progress',
    () async {
      SharedPreferences.setMockInitialValues({});
      await InstallReporter.captureLaunchState();
      final bodies = <String>[];
      var online = false;
      final prefs = await SharedPreferences.getInstance();
      await http.runWithClient(
        () async {
          await InstallReporter.reportIfNeeded();
          expect(bodies, hasLength(2));
          expect(prefs.getBool('install_reported'), isNull);
          await prefs.setBool('progress', true);
          await InstallReporter.captureLaunchState();
          expect(InstallReporter.isExistingInstallation, isTrue);
          online = true;
          await InstallReporter.reportIfNeeded();
        },
        () => MockClient((request) async {
          bodies.add(request.body);
          return http.Response('{}', online ? 200 : 503);
        }),
      );
      expect(bodies, hasLength(3));
      expect(bodies.toSet(), hasLength(1));
      expect((jsonDecode(bodies.last) as Map)['kind'], 'new');
      expect(prefs.containsKey('install_pending_new_v1'), isFalse);
      expect(prefs.getBool('install_reported'), isTrue);
    },
  );
}
