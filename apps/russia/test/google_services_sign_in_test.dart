import 'dart:convert';
import 'dart:ui' show AppLifecycleState;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phones without Google Play services (Huawei and others) cannot run the
/// Google sign-in screen: it returned no result and a bare sign_in_failed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Flutter unit tests use the method-channel platform implementation.
  const google = MethodChannel('plugins.flutter.io/google_sign_in');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final original = AuthService.googleServicesStatus;
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    AuthService.googleServicesStatus = original;
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(google, null);
  });

  ErrorReporter reporter(List<Map<String, dynamic>> events) => ErrorReporter(
    endpoint: 'https://diagnostics.invalid',
    secret: 'test',
    metadata: () async => {},
    headers: () => {},
    userId: () => null,
    client: MockClient((request) async {
      events.addAll(
        (jsonDecode(request.body)['events'] as List)
            .cast<Map<String, dynamic>>(),
      );
      return http.Response('{"ok":true}', 200);
    }),
  );

  test('missing services stop before Google opens and explain why', () async {
    final events = <Map<String, dynamic>>[];
    var googleOpened = false;
    messenger.setMockMethodCallHandler(google, (_) async {
      googleOpened = true;
      return null;
    });
    final reports = reporter(events);
    final auth = AuthService.forTesting(
      writeSession: (_) async {},
      errorReporter: reports,
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AuthService.googleServicesStatus = () async => 1;
    expect(await auth.signInWithGoogle(), isFalse);
    debugDefaultTargetPlatformOverride = null;
    await reports.flush();
    expect(googleOpened, isFalse);
    expect(auth.lastFailure, AuthFailure.googleServices);
    expect(events.single['code'], 'gms_unavailable:1');
    expect(events.single['provider'], 'google');
  });

  testWidgets('Android only opens Google in the foreground on a live tap', (
    tester,
  ) async {
    final auth = AuthService.forTesting(writeSession: (_) async {});
    addTearDown(auth.dispose);
    final lifecycle = tester.binding.handleAppLifecycleStateChanged;
    final calls = <String>[];
    AuthService.googleServicesStatus = () async {
      lifecycle(AppLifecycleState.inactive);
      return 0;
    };
    messenger.setMockMethodCallHandler(google, (call) async {
      if (call.method == 'init') return null;
      calls.add(call.method);
      throw PlatformException(code: 'sign_in_canceled');
    });
    lifecycle(AppLifecycleState.resumed);
    final first = auth.signInWithGoogle();
    await tester.pump();
    expect(calls, isEmpty);
    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    expect(await first, isFalse);
    expect(calls, ['signIn']);
    expect(auth.lastFailure, AuthFailure.cancelled);

    final cancelled = auth.signInWithGoogle();
    await tester.pump();
    auth.cancelSignIn(auth.activeSignInId);
    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    expect(await cancelled, isFalse);

    final expired = auth.signInWithGoogle();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(await expired, isFalse);
    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, ['signIn']);
    expect(auth.isSigningIn, isFalse);
    expect(auth.canRetrySignIn, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('an empty Google result checks services without another picker', (
    tester,
  ) async {
    final events = <Map<String, dynamic>>[];
    final reports = reporter(events);
    final auth = AuthService.forTesting(
      writeSession: (_) async => fail('no Google account was selected'),
      errorReporter: reports,
    );
    addTearDown(auth.dispose);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var checks = 0, windows = 0;
    AuthService.googleServicesStatus = () async => ++checks == 2 ? 2 : 0;
    messenger.setMockMethodCallHandler(google, (call) async {
      if (call.method == 'init') return null;
      expect(call.method, 'signIn');
      windows++;
      throw PlatformException(
        code: 'sign_in_failed',
        message: windows == 3 ? 'ApiException: 10: private' : 'Signin failed',
      );
    });
    expect(await auth.signInWithGoogle(), isFalse);
    expect(windows, 1);
    expect(checks, 2);
    expect(auth.lastFailure, AuthFailure.googleServices);
    expect(auth.isSigningIn, isFalse);
    expect(auth.canRetrySignIn, isFalse);

    // If services are available, keep the provider error. A numbered
    // ApiException needs no second check and retains its safe numeric code.
    expect(await auth.signInWithGoogle(), isFalse);
    expect(auth.lastFailure, AuthFailure.provider);
    expect(windows, 2);
    expect(checks, 4);
    expect(await auth.signInWithGoogle(), isFalse);
    expect(windows, 3);
    expect(checks, 5);
    expect(auth.currentUser, isNull);
    await reports.flush();
    expect(events.map((e) => e['code']), [
      'gms_unavailable:2',
      'sign_in_failed',
      'sign_in_failed:10',
    ]);
    expect(events.map((e) => e['operation']).toSet(), {'auth.provider'});
    expect(jsonEncode(events), isNot(contains('private')));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
