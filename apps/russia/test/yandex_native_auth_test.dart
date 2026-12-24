import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/yandex_native_auth.dart';
import 'package:pdd_app/presentation/widgets/yandex_auth_sheet.dart'
    show parseYandexCallback;

void main() {
  test(
    'Android callback only accepts a matching success and reports bounded codes',
    () {
      const state = 'expected';
      const valid = 'state=expected&access_token=token';
      expect(parseYandexCallback(valid, state).token, 'token');
      expect(parseYandexCallback(valid, 'other').token, isNull);
      expect(
        parseYandexCallback('state=expected', state).failure,
        'invalid_response',
      );
      expect(parseYandexCallback('error=access_denied', state), (
        token: null,
        failure: null,
      ));
      expect(parseYandexCallback('error=access_denied&state=expected', state), (
        token: null,
        failure: null,
      ));
      for (final old in ['error=access_denied', 'access_token=old']) {
        expect(parseYandexCallback('$old&state=previous', state), (
          token: null,
          failure: 'stale_state',
        ));
      }
      for (final entry in {
        'invalid_client': 'provider_rejected:configuration',
        'temporarily_unavailable': 'provider_rejected:temporary',
        'private-data': 'provider_rejected',
      }.entries) {
        final rejected = parseYandexCallback(
          '$valid&error=${entry.key}&error_description=private',
          state,
        );
        expect(rejected.token, isNull);
        expect(rejected.failure, entry.value);
      }
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pdd/yandex_auth');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'returns native credentials once and sends no credential arguments',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'signIn' ? 'test-token' : null;
      });
      expect(await YandexNativeAuth.signIn(), 'test-token');
      await YandexNativeAuth.signOut();
      expect(calls.map((call) => call.method), ['signIn', 'signOut']);
      expect(calls.every((call) => call.arguments == null), isTrue);
    },
  );

  test('native cancellation returns null, empty credentials fail', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    expect(await YandexNativeAuth.signIn(), isNull);
    messenger.setMockMethodCallHandler(channel, (_) async => '');
    await expectLater(
      YandexNativeAuth.signIn(),
      throwsA(
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'missing_credential',
        ),
      ),
    );
  });

  test(
    'native SDK failures propagate instead of falling back to WebView',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'sign_in_failed'),
      );
      await expectLater(
        YandexNativeAuth.signIn(),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            'sign_in_failed',
          ),
        ),
      );
    },
  );
}
