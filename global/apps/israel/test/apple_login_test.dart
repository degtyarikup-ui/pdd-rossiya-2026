import 'dart:convert';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/error_reporter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('il/apple_sign_in');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AuthService auth;
  final saved = <Map<String, dynamic>>[];

  setUp(() {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
    saved.clear();
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    auth = AuthService.forTesting(
      writeSession: (data) async => saved.add(data),
      errorReporter: ErrorReporter(
        endpoint: '',
        suppressTestAuthAndProducts: true,
      ),
    );
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
      auth.dispose();
    });
  });

  test(
    'Apple sign-in waits for the app and cannot present after cancellation',
    () async {
      var opened = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        opened++;
        throw PlatformException(code: 'canceled');
      });
      final binding = TestWidgetsFlutterBinding.instance;
      addTearDown(
        () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
      );
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final cancelled = auth.signInWithApple();
      await Future<void>.delayed(Duration.zero);
      expect(opened, 0);
      auth.cancelSignIn();
      await Future<void>.delayed(Duration.zero);
      expect(await cancelled, isFalse);
      final next = auth.signInWithApple();
      await Future<void>.delayed(Duration.zero);
      expect(opened, 0);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(await next, isFalse);
      expect(opened, 1);
      expect(saved, isEmpty);
    },
  );

  for (final e in {
    'canceled': AuthFailure.cancelled,
    'apple_unknown': AuthFailure.appleProvider,
    'apple_no_window': AuthFailure.appleProvider,
    'apple_ak_-1234': AuthFailure.appleProvider,
    'network_error': AuthFailure.network,
  }.entries) {
    test('iOS ${e.key} releases login without creating a session', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'signIn');
        throw PlatformException(code: e.key, message: 'private');
      });
      expect(await auth.signInWithApple(), isFalse);
      expect(auth.lastFailure, e.value);
      expect(auth.isSigningIn, isFalse);
      expect(saved, isEmpty);
      expect(auth.hasServerSession, isFalse);
    });
  }

  test('untrusted Apple information is never used as a diagnostic code', () {
    expect(ErrorReporter.sdkCode('apple_ak_-1234'), 'apple_ak_-1234');
    expect(ErrorReporter.sdkCode('apple_as_123456789'), 'sdk_error');
    expect(ErrorReporter.sdkCode('apple_unexpected_name'), 'sdk_error');
  });

  test(
    'an incomplete credential does not reach the session endpoint',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => {'userIdentifier': 'sample'},
      );
      expect(await auth.signInWithApple(), isFalse);
      expect(auth.lastFailure, AuthFailure.appleProvider);
      expect(saved, isEmpty);
    },
  );

  for (final matches in [true, false]) {
    test(
      'only the server session for the chosen Apple account is saved (match=$matches)',
      () async {
        messenger.setMockMethodCallHandler(
          channel,
          (call) async => {
            'userIdentifier': 'sample',
            'identityToken': 'sample-credential',
            'email': 'sample@example.invalid',
          },
        );
        var sessions = 0;
        final success = await http.runWithClient(
          auth.signInWithApple,
          () => MockClient((request) async {
            if (request.url.path != '/api/auth/session') {
              return http.Response('{}', 200);
            }
            sessions++;
            final body = jsonDecode(request.body);
            expect(body['provider'], 'apple');
            expect(body['credential'], 'sample-credential');
            return http.Response(
              jsonEncode({
                'user': {
                  'id': matches ? 'apple_sample' : 'apple_other',
                  'name': 'Sample',
                  'email': '',
                  'provider': 'apple',
                },
                'token': 'session-from-server',
                'expiresAt': DateTime.now()
                    .toUtc()
                    .add(const Duration(hours: 1))
                    .toIso8601String(),
              }),
              200,
            );
          }),
        );
        expect(sessions, 1);
        expect(success, matches);
        expect(auth.hasServerSession, matches);
        if (matches) {
          expect(saved.single['token'], 'session-from-server');
          expect(saved.single['userId'], 'apple_sample');
        } else {
          expect(saved, isEmpty);
        }
      },
    );
  }
}
