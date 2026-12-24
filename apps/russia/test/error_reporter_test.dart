import 'package:flutter/foundation.dart';
import 'package:pdd_app/data/services/diagnostic_context.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotifierRoute.reset();
  });

  test('store actions keep their phase separate from startup diagnostics', () {
    for (final phase in ['background', 'paywall', 'purchase', 'store_action']) {
      expect(DiagnosticContext.sanitize({'phase': phase}), {'phase': phase});
    }
    expect(DiagnosticContext.sanitize({'phase': 'private'}), isEmpty);
  });

  test('an unlisted plugin code keeps a fingerprint, never the raw value', () {
    final context = ErrorReporter.contextFor(
      error: PlatformException(
        code: 'AndroidAudioError',
        message: 'TOP_SECRET',
      ),
      context: {'stage': 'unhandled'},
    );
    expect(context['stage'], 'unhandled');
    expect(context['sdkCodeHash'], matches(RegExp(r'^[a-f0-9]{16}$')));
    expect(
      DiagnosticContext.sanitize(context)['sdkCodeHash'],
      context['sdkCodeHash'],
    );
    expect(context.toString(), isNot(contains('AndroidAudioError')));
    expect(context.toString(), isNot(contains('TOP_SECRET')));
    // The same plugin code always gives the same fingerprint; another differs.
    expect(
      ErrorReporter.contextFor(
        error: PlatformException(code: 'AndroidAudioError'),
      )['sdkCodeHash'],
      context['sdkCodeHash'],
    );
    expect(
      ErrorReporter.contextFor(
        error: PlatformException(code: 'DarwinAudioError'),
      )['sdkCodeHash'],
      isNot(context['sdkCodeHash']),
    );
    // Listed codes already say what failed; a caller's own fingerprint wins.
    expect(
      ErrorReporter.contextFor(error: PlatformException(code: 'network_error')),
      isEmpty,
    );
    expect(
      ErrorReporter.contextFor(
        error: PlatformException(code: 'x'),
        context: {'sdkCodeHash': 'a' * 16},
      )['sdkCodeHash'],
      'a' * 16,
    );
    expect(ErrorReporter.contextFor(error: StateError('x')), isEmpty);
  });

  test('image diagnostics distinguish their subsystem without raw text', () {
    final image = DiagnosticContext.frameworkStage('image resource service');
    expect(image, 'framework_image');
    expect(DiagnosticContext.sanitize({'stage': image}), {'stage': image});
    expect(DiagnosticContext.frameworkStage('widgets library'), 'framework');
    expect(
      DiagnosticContext.frameworkStage('https://private.test/SECRET'),
      'framework',
    );
    expect(DiagnosticContext.frameworkStage(null), 'framework');
  });

  test(
    'dev filters new and queued auth/catalog failures, keeps other errors',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        ErrorReporter.queueKey: jsonEncode([
          for (final (index, operation) in [
            'auth.provider',
            'startup.auth',
            'iap.products',
            'iap.verify',
          ].indexed)
            {
              'id': index.toRadixString(16).padLeft(32, '0'),
              'ts': now,
              'category': operation == 'auth.provider' ? 'auth' : 'app',
              'operation': operation,
              'code': 'timeout',
            },
        ]),
      });
      final operations = <String>[];
      final reporter = ErrorReporter(
        suppressTestAuthAndProducts: true,
        endpoint: 'https://test',
        secret: 'test',
        metadata: () async => {},
        headers: () => {},
        userId: () => null,
        client: MockClient((request) async {
          for (final event in jsonDecode(request.body)['events']) {
            operations.add(event['operation'] as String);
          }
          return http.Response('{"ok":true}', 200);
        }),
      );
      await reporter.flush();
      await reporter.record(
        ErrorCategory.auth,
        'auth.provider',
        code: 'timeout',
      );
      await reporter.record(ErrorCategory.app, 'startup.auth', code: 'timeout');
      await reporter.record(
        ErrorCategory.purchase,
        'iap.products',
        code: 'products_not_found',
      );
      await reporter.record(
        ErrorCategory.app,
        'flutter.framework',
        code: 'exception',
      );
      expect(operations, ['iap.verify', 'flutter.framework']);
      expect(
        jsonDecode(
          (await SharedPreferences.getInstance()).getString(
            ErrorReporter.queueKey,
          )!,
        ),
        isEmpty,
      );
    },
  );

  test(
    'offline errors retry original IDs after restart and omit raw secrets',
    () async {
      var online = false;
      final requests = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        expect(request.url.path, '/api/diagnostics');
        expect(request.headers['x-install-secret'], 'test');
        requests.add(jsonDecode(request.body) as Map<String, dynamic>);
        expect(request.body, isNot(contains('TOP_SECRET')));
        return online
            ? http.Response('{"ok":true}', 200)
            : http.Response('{"error":"unavailable"}', 503);
      });
      ErrorReporter create() => ErrorReporter(
        endpoint: 'https://test',
        secret: 'test',
        client: client,
        metadata: () async => {
          'version': '2.2.0+50',
          'device': 'Phone',
          'credential': 'TOP_SECRET',
        },
        headers: () => {},
        userId: () => 'google_test',
      );
      final reporter = create();
      await reporter.record(
        ErrorCategory.auth,
        'auth.provider',
        code: ErrorReporter.codeFor(http.ClientException('TOP_SECRET')),
      );
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(prefs.getString(ErrorReporter.queueKey)!);
      expect(saved, hasLength(1));
      expect(saved[0]['code'], 'network');
      online = true;
      await create().flush();
      expect(requests.last['events'][0]['id'], saved[0]['id']);
      expect(requests.last['events'][0]['ts'], saved[0]['ts']);
      expect(jsonDecode(prefs.getString(ErrorReporter.queueKey)!), isEmpty);
    },
  );

  test(
    'gateway rejection leaves diagnostics queued without changing route',
    () async {
      NotifierRoute.reset();
      final hosts = BackendConfig.notifierHosts;
      final seen = <String>[];
      final reporter = ErrorReporter(
        secret: 'test',
        client: MockClient((request) async {
          seen.add(request.url.origin);
          if (seen.length == 1) throw http.ClientException('blocked');
          return http.Response('', 504);
        }),
        metadata: () async => {},
        headers: () => {},
        userId: () => null,
      );
      await reporter.record(
        ErrorCategory.auth,
        'auth.session',
        code: 'timeout:3x',
      );
      expect(seen, hosts);
      expect(NotifierRoute.preferredIndex(hosts), 0);
      final prefs = await SharedPreferences.getInstance();
      expect(
        jsonDecode(prefs.getString(ErrorReporter.queueKey)!),
        hasLength(1),
      );
    },
  );

  test(
    'отчёт уходит через запасной адрес, если основной не отвечает',
    () async {
      final hosts = BackendConfig.notifierHosts;
      final seen = <String>[];
      final client = MockClient((request) async {
        seen.add(request.url.origin);
        if (request.url.origin == hosts.first) {
          throw http.ClientException('no route');
        }
        return http.Response('{"ok":true}', 200);
      });
      NotifierRoute.reset();
      final reporter = ErrorReporter(
        endpoint: BackendConfig.notifierUrl,
        secret: 'test',
        client: client,
        metadata: () async => {},
        headers: () => {},
        userId: () => null,
      );
      await reporter.record(
        ErrorCategory.auth,
        'auth.provider',
        code: 'timeout:3x',
      );
      final prefs = await SharedPreferences.getInstance();
      expect(jsonDecode(prefs.getString(ErrorReporter.queueKey)!), isEmpty);
      expect(seen, [hosts.first, hosts.last]);
    },
  );

  group('diagnostics acknowledgement', () {
    final hosts = BackendConfig.notifierHosts;
    late List<http.Request> sent;
    setUp(() => sent = []);

    ErrorReporter reporter(List<http.Response> replies) => ErrorReporter(
      secret: 'test',
      client: MockClient((request) async {
        sent.add(request);
        return replies.removeAt(0);
      }),
      metadata: () async => {'device': 'Устройство'},
      headers: () => {},
      userId: () => null,
    );

    Future<List<dynamic>> queued() async {
      final prefs = await SharedPreferences.getInstance();
      return jsonDecode(prefs.getString(ErrorReporter.queueKey)!) as List;
    }

    for (final failure in {
      for (final status in [502, 504, 522, 526])
        'HTTP $status': http.Response('', status),
      'HTML': http.Response('<html>login</html>', 200),
      'missing ok': http.Response('{}', 200),
      'negative ok': http.Response('{"ok":false}', 200),
      'string ok': http.Response('{"ok":"true"}', 200),
      'invalid UTF-8': http.Response.bytes([255], 200),
      'oversized receipt': http.Response('{"ok":true}${' ' * 4096}', 200),
    }.entries) {
      test('replays the exact batch once after ${failure.key}', () async {
        final outbox = reporter([
          failure.value,
          http.Response('{"ok":true}', 200),
        ]);
        await outbox.record(
          ErrorCategory.app,
          'startup.inbox',
          code: 'timeout',
        );
        expect(sent.map((r) => r.url.origin), [hosts.first, hosts.last]);
        expect(sent.first.bodyBytes, sent.last.bodyBytes);
        expect(sent.every((r) => !r.followRedirects), isTrue);
        expect(await queued(), isEmpty);
        expect(NotifierRoute.preferredIndex(hosts), 1);
      });
    }

    test(
      'unconfirmed batches survive restart with their original IDs',
      () async {
        NotifierRoute.remember(hosts.last);
        await reporter([
          http.Response('{"ok":false}', 200),
          http.Response('invalid', 200),
        ]).record(ErrorCategory.purchase, 'premium.verify', code: 'timeout');
        expect(sent.map((r) => r.url.origin), [hosts.last, hosts.first]);
        expect(NotifierRoute.preferredIndex(hosts), 1);
        final id = jsonDecode(sent.first.body)['events'][0]['id'];
        expect((await queued()).single['id'], id);
        await reporter([http.Response('{"ok":true}', 200)]).flush();
        expect(sent, hasLength(3));
        expect(jsonDecode(sent.last.body)['events'][0]['id'], id);
        expect(await queued(), isEmpty);
      },
    );

    test('a broken stream cannot override a cooldown', () async {
      var calls = 0;
      final outbox = ErrorReporter(
        secret: 'test',
        metadata: () async => {},
        headers: () => {},
        userId: () => null,
        client: MockClient.streaming((request, stream) async {
          calls++;
          return http.StreamedResponse(
            Stream<List<int>>.error(http.ClientException('broken')),
            200,
            headers: {'Retry-After': '5'},
          );
        }),
      );
      await outbox.record(ErrorCategory.app, 'startup.inbox', code: 'timeout');
      expect(calls, 1);
      expect(await queued(), hasLength(1));
    });

    for (final failure in {
      for (final status in [302, 400, 401, 403, 413, 429, 500, 503])
        'HTTP $status': http.Response('', status),
      'gateway cooldown': http.Response('', 502, headers: {'Retry-After': '1'}),
      'HTML cooldown': http.Response(
        'invalid',
        200,
        headers: {'retry-after': 'Fri, 01 Jan 2027 12:00:00 GMT'},
      ),
    }.entries) {
      test('keeps the batch and stops after ${failure.key}', () async {
        await reporter([
          failure.value,
        ]).record(ErrorCategory.app, 'startup.inbox', code: 'timeout');
        expect(sent, hasLength(1));
        expect(await queued(), hasLength(1));
      });
    }
  });

  test(
    'same error is locally throttled; a different operation remains visible',
    () async {
      var sent = 0;
      final reporter = ErrorReporter(
        endpoint: 'https://test',
        secret: 'test',
        metadata: () async => {},
        headers: () => {},
        userId: () => null,
        client: MockClient((_) async {
          sent++;
          return http.Response('{"ok":true}', 200);
        }),
      );
      await reporter.record(
        ErrorCategory.purchase,
        'iap.buy',
        code: 'store_unavailable',
      );
      await reporter.record(
        ErrorCategory.purchase,
        'iap.buy',
        code: 'store_unavailable',
      );
      await reporter.record(
        ErrorCategory.purchase,
        'iap.verify',
        code: 'network',
      );
      expect(sent, 2);
    },
  );

  test('a broken row cannot block a purchase or erase a later event', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final receipt = {
      'id': 'a' * 32,
      'ts': now,
      'category': 'purchase',
      'operation': 'premium.verify',
      'code': 'unknown',
    };
    final later = {
      ...receipt,
      'ts': now + const Duration(hours: 1).inMilliseconds,
      'id': 'b' * 32,
    };
    SharedPreferences.setMockInitialValues({
      ErrorReporter.queueKey: jsonEncode([
        'corrupt',
        {...receipt, 'id': 'malformed'},
        later,
        receipt,
      ]),
    });
    final sent = <Map>[];
    final reporter = ErrorReporter(
      endpoint: 'https://test',
      secret: 'test',
      metadata: () async => {},
      headers: () => {},
      client: MockClient((request) async {
        sent.add(jsonDecode(request.body) as Map);
        return http.Response('{"ok":true}', 200);
      }),
    );
    await reporter.flush();
    await reporter.flush();
    final accepted = sent.single['events'].single;
    expect(accepted['id'], receipt['id']);
    expect(accepted['code'], 'unclassified');
    expect(accepted['operation'], 'premium.verify');
    final prefs = await SharedPreferences.getInstance();
    final pending = jsonDecode(prefs.getString(ErrorReporter.queueKey)!);
    expect(pending.single['id'], later['id']);
    expect(pending.single['ts'], later['ts']);
    expect(prefs.getInt('${ErrorReporter.queueKey}_malformed'), 2);
  });

  test(
    'outbox is bounded, skips expired events and works when metadata fails',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        ErrorReporter.queueKey: jsonEncode(
          List.generate(
            65,
            (i) => {
              'id': i.toRadixString(16).padLeft(32, '0'),
              'ts': i == 0 ? 0 : now,
              'category': 'app',
              'operation': 'flutter.framework',
              'code': 'exception',
            },
          ),
        ),
      });
      final batches = <int>[];
      final reporter = ErrorReporter(
        endpoint: 'https://test',
        secret: 'test',
        metadata: () async => throw StateError('plugin unavailable'),
        headers: () => {},
        userId: () => null,
        client: MockClient((request) async {
          batches.add((jsonDecode(request.body)['events'] as List).length);
          return http.Response('{"ok":true}', 200);
        }),
      );
      await reporter.flush();
      expect(batches, [10, 10, 10, 10, 10]);
    },
  );

  test(
    'diagnostics fail closed without a key; classification excludes messages',
    () async {
      final reporter = ErrorReporter(
        endpoint: 'https://test',
        secret: '',
        client: MockClient((_) async => throw StateError('must not send')),
      );
      await reporter.record(
        ErrorCategory.app,
        'startup.progress',
        code: 'exception',
      );
      expect(
        (await SharedPreferences.getInstance()).getString(
          ErrorReporter.queueKey,
        ),
        isNull,
      );
      expect(ErrorReporter.codeFor(TimeoutException('TOP_SECRET')), 'timeout');
      // Transport failures keep their kind but never the message.
      expect(
        ErrorReporter.codeFor(const HandshakeException('TOP_SECRET')),
        'network:tls',
      );
      expect(
        ErrorReporter.codeFor(const SocketException('TOP_SECRET')),
        'network:socket',
      );
      expect(
        ErrorReporter.codeFor(
          PlatformException(code: 'TOP_SECRET', message: 'TOP_SECRET'),
        ),
        'sdk_error',
      );
      expect(
        ErrorReporter.codeFor(StateError('TOP_SECRET')),
        'exception_StateError',
      );
      expect(
        ErrorReporter.codeFor(
          const SignInWithAppleAuthorizationException(
            code: AuthorizationErrorCode.unknown,
            message: 'TOP_SECRET',
          ),
        ),
        'apple_unknown',
      );
    },
  );

  test('коды StoreKit проходят в отчёт, остальное и чужие тексты — нет', () {
    expect(
      ErrorReporter.sdkCode('storekit_getproductrequest_platform_exception'),
      'storekit_getproductrequest_platform_exception',
    );
    expect(
      ErrorReporter.sdkCode('storekit2_failed_to_fetch_product'),
      'storekit2_failed_to_fetch_product',
    );
    expect(ErrorReporter.sdkCode('storekit_error'), 'storekit_error');
    // Общие коды канала плагина покупок — иначе не видно, что не ответило.
    expect(ErrorReporter.sdkCode('channel-error'), 'channel-error');
    expect(ErrorReporter.sdkCode('null-error'), 'null-error');
    expect(ErrorReporter.sdkCode('user@example.com'), 'sdk_error');
    expect(ErrorReporter.sdkCode('storekit_Account user@x.com'), 'sdk_error');
    expect(ErrorReporter.sdkCode(null), 'sdk_error');
  });

  test('Google Web only keeps fixed, non-sensitive diagnostic codes', () {
    for (final code in [
      'google_popup_failed_to_open',
      'google_popup_unknown',
      'google_sdk_unavailable',
      'google_oauth_failed',
      'google_oauth_invalid_response',
    ]) {
      final error = PlatformException(code: code, message: 'private-message');
      expect(ErrorReporter.codeFor(error), code);
      expect(ErrorReporter.contextFor(error: error), isEmpty);
    }
    expect(ErrorReporter.sdkCode('google_popup_private'), 'sdk_error');
  });

  test('Google sign-in keeps the ApiException number but never its text', () {
    expect(
      ErrorReporter.codeFor(
        PlatformException(
          code: 'sign_in_failed',
          message:
              'com.google.android.gms.common.api.ApiException: 10: account user@example.com',
        ),
      ),
      'sign_in_failed:10',
    );
    expect(
      ErrorReporter.codeFor(
        PlatformException(code: 'sign_in_failed', message: 'boom'),
      ),
      'sign_in_failed',
    );
    expect(
      ErrorReporter.codeFor(
        PlatformException(
          code: 'sign_in_canceled',
          message: 'ApiException: 12501',
        ),
      ),
      'sdk_error',
    );
  });
  test(
    'context preserves safe stages and app frames, strips raw diagnostic data',
    () {
      final frames = DiagnosticContext.frames(
        StackTrace.fromString(
          '#0 callback (package:pdd_app/screens/home.dart:12:8)\n'
          '#1 secret (https://host.test/user?token=TOP_SECRET)\n'
          '#2 native (/Users/private/user.dart:12:8)',
        ),
      );
      expect(frames, ['package:pdd_app/screens/home.dart:12:8']);
      final context = DiagnosticContext.sanitize({
        'phase': 'paywall',
        'stage': 'query',
        'attempt': 3,
        'requestedCount': 27,
        'returnedCount': 0,
        'missingIds': ['ru.pdd.pddapp.sub.week', 'user@example.com'],
        'sdkCodeHash': '0123456789abcdef',
        'message': 'TOP_SECRET',
        'frames': [...frames, 'https://host.test/TOP_SECRET'],
      });
      expect(context['phase'], 'paywall');
      expect(context['frames'], frames);
      expect(context['missingIds'], ['ru.pdd.pddapp.sub.week']);
      expect(jsonEncode(context), isNot(contains('TOP_SECRET')));
      expect(jsonEncode(context), isNot(contains('user@example.com')));
    },
  );

  test(
    'foreground failure is not suppressed by background prefetch and offline metadata keeps original version',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      var version = '2.2.4+65';
      var online = false;
      final sent = <Map>[];
      final reporter = ErrorReporter(
        endpoint: 'https://test',
        secret: 'test',
        metadata: () async => {
          'version': version,
          'os': 'iOS 26.5',
          'device': 'iPhone',
        },
        headers: () => {},
        userId: () => null,
        client: MockClient((request) async {
          sent.add(jsonDecode(request.body));
          return online
              ? http.Response('{"ok":true}', 200)
              : http.Response('{"error":"unavailable"}', 503);
        }),
      );
      await reporter.record(
        ErrorCategory.purchase,
        'iap.products',
        code: 'sdk_error',
        context: {'phase': 'background', 'stage': 'query'},
      );
      version = '2.2.5+66';
      await reporter.record(
        ErrorCategory.purchase,
        'iap.products',
        code: 'sdk_error',
        context: {'phase': 'paywall', 'stage': 'query'},
      );
      online = true;
      await reporter.flush();
      final events = sent.last['events'] as List;
      expect(events, hasLength(2));
      expect(events[0]['context']['phase'], 'background');
      expect(events[0]['appVersion'], '2.2.4+65');
      expect(events[1]['appVersion'], '2.2.5+66');
      expect(events[0]['os'], 'iOS 26.5');
      expect(events[0]['store'], 'appStore');
    },
  );
  test('rich outbox batches stay below the server byte limit', () async {
    final longName = 'a' * 100;
    final context = DiagnosticContext.sanitize({
      'phase': 'paywall',
      'stage': 'query',
      'attempt': 3,
      'requestedCount': 27,
      'missingIds': DiagnosticContext.productIds.toList(),
      'frames': List.generate(
        6,
        (i) => 'package:pdd_app/services/$longName$i.dart:12345:123',
      ),
    });
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      ErrorReporter.queueKey: jsonEncode(
        List.generate(
          10,
          (i) => {
            'id': i.toRadixString(16).padLeft(32, '0'),
            'ts': now,
            'category': 'app',
            'operation': 'flutter.framework',
            'code': 'exception_StateError',
            'context': context,
          },
        ),
      ),
    });
    var requests = 0, events = 0;
    final reporter = ErrorReporter(
      endpoint: 'https://test',
      secret: 'test',
      metadata: () async => {'device': 'Ж' * 100, 'version': '2.2.4+65'},
      headers: () => {},
      userId: () => null,
      client: MockClient((request) async {
        requests++;
        expect(utf8.encode(request.body).length, lessThanOrEqualTo(14000));
        events += (jsonDecode(request.body)['events'] as List).length;
        return http.Response('{"ok":true}', 200);
      }),
    );
    await reporter.flush();
    expect(events, 10);
    expect(requests, greaterThan(1));
  });

  test(
    'DiagnosticContext.frames falls back to package:flutter frames only when no package:pdd_app frame exists',
    () {
      final frameworkOnly = DiagnosticContext.frames(
        StackTrace.fromString(
          '#0 Element.rebuild (package:flutter/src/widgets/framework.dart:5123:12)\n'
          '#1 secret (https://host.test/user?token=TOP_SECRET)\n'
          '#2 native (/Users/private/user.dart:12:8)',
        ),
      );
      expect(frameworkOnly, [
        'package:flutter/src/widgets/framework.dart:5123:12',
      ]);
      expect(DiagnosticContext.sanitize({'frames': frameworkOnly}), {
        'frames': ['package:flutter/src/widgets/framework.dart:5123:12'],
      });

      final mixed = DiagnosticContext.frames(
        StackTrace.fromString(
          '#0 Element.rebuild (package:flutter/src/widgets/framework.dart:5123:12)\n'
          '#1 HomeScreen.build (package:pdd_app/screens/home.dart:12:8)',
        ),
      );
      expect(mixed, ['package:pdd_app/screens/home.dart:12:8']);
    },
  );

  test(
    'ErrorReporter.sdkCode preserves timeout, network and play_* codes while blocking unsafe strings',
    () {
      expect(ErrorReporter.sdkCode('timeout'), 'timeout');
      expect(ErrorReporter.sdkCode('network'), 'network');
      expect(ErrorReporter.sdkCode('play_error'), 'play_error');
      expect(ErrorReporter.sdkCode('play_user_canceled'), 'play_user_canceled');
      expect(ErrorReporter.sdkCode('play_Account user@x.com'), 'sdk_error');
    },
  );
}
