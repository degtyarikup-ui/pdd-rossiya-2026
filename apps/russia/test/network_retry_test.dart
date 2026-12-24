import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const short = [
    Duration(milliseconds: 50),
    Duration(milliseconds: 50),
    Duration(milliseconds: 50),
  ];
  const hosts = ['https://main', 'https://backup'];

  setUp(NotifierRoute.reset);

  testWidgets(
    'a fast proxy failure leaves the unused budget for the last GET',
    (tester) async {
      final tried = <String>[];
      final result = readWithFallback(
        (host) async {
          tried.add(host);
          if (host == hosts.first) return http.Response('', 502);
          await Future<void>.delayed(const Duration(milliseconds: 2200));
          return http.Response('ok', 200);
        },
        hosts: hosts,
        timeout: const Duration(seconds: 3),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2300));
      expect((await result).body, 'ok');
      expect(tried, hosts);
    },
  );

  test(
    'TLS handshake and socket errors retry another host with normal TLS',
    () async {
      for (final failure in [
        const HandshakeException('transport interrupted'),
        const SocketException('connection reset'),
        const HttpException('connection closed'),
      ]) {
        NotifierRoute.reset();
        final tried = <String>[];
        final result = await sendWithRetry(
          (host) async {
            tried.add(host);
            if (tried.length == 1) throw failure;
            return http.Response('ok', 200);
          },
          hosts: hosts,
          attempts: short,
          pause: Duration.zero,
        );
        expect(result.statusCode, 200);
        expect(tried, hosts);
        expect(isRetryableNetworkError(failure), isTrue);
      }
    },
  );

  test(
    'local filesystem and programming failures do not retry as network',
    () async {
      for (final failure in [
        const FileSystemException('local storage'),
        StateError('bug'),
      ]) {
        var calls = 0;
        await expectLater(
          sendWithRetry(
            (_) async {
              calls++;
              throw failure;
            },
            hosts: hosts,
            attempts: short,
            pause: Duration.zero,
          ),
          throwsA(same(failure)),
        );
        expect(calls, 1);
        expect(isRetryableNetworkError(failure), isFalse);
      }
    },
  );

  Future<http.Response> run(
    Future<http.Response> Function(String host) send, {
    List<String> hostList = hosts,
    RetryStats? stats,
    bool Function()? stillWanted,
    Set<int> retryStatusCodes = const {},
    Duration pause = Duration.zero,
    bool acceptLateSuccess = false,
  }) => sendWithRetry(
    send,
    hosts: hostList,
    attempts: short,
    pause: pause,
    stats: stats,
    stillWanted: stillWanted,
    retryStatusCodes: retryStatusCodes,
    acceptLateSuccess: acceptLateSuccess,
  );

  test('повисший основной адрес — запрос проходит через запасной', () async {
    final tried = <String>[];
    final stats = RetryStats();
    final response = await run((host) {
      tried.add(host);
      if (host == 'https://main') return Completer<http.Response>().future;
      return Future.value(http.Response('ok', 200));
    }, stats: stats);
    expect(response.statusCode, 200);
    expect(tried, ['https://main', 'https://backup']);
    expect(stats.attempts, 2);
    expect(stats.host, 'https://backup');
    expect(stats.neededRecovery, isTrue);
    expect(stats.switchedRoute, isTrue);
  });

  test('recovery compares the actual first and winning routes', () async {
    for (final failures in [1, 2]) {
      NotifierRoute.remember(hosts.last);
      final stats = RetryStats();
      var calls = 0;
      await run((host) async {
        if (++calls <= failures) throw const SocketException('offline');
        return http.Response('ok', 200);
      }, stats: stats);
      expect(stats.firstHost, hosts.last);
      expect(stats.neededRecovery, isTrue);
      expect(stats.switchedRoute, failures == 1);
    }
  });

  test(
    'a late successful response survives while the fallback is pending',
    () async {
      final first = Completer<http.Response>();
      final stats = RetryStats();
      var calls = 0;
      final response = await run(
        (host) {
          calls++;
          if (calls == 1) return first.future;
          if (calls == 2) {
            first.complete(http.Response('verified session', 200));
          }
          return Completer<http.Response>().future;
        },
        stats: stats,
        acceptLateSuccess: true,
      );
      expect(response.body, 'verified session');
      expect(calls, 2);
      expect(stats.host, hosts.first);
      expect(stats.attempts, 2);
    },
  );

  test('late response recovery is disabled for other callers', () async {
    final first = Completer<http.Response>();
    var calls = 0;
    await expectLater(
      run((_) {
        calls++;
        if (calls == 1) return first.future;
        if (calls == 2) first.complete(http.Response('old success', 200));
        return Completer<http.Response>().future;
      }),
      throwsA(isA<TimeoutException>()),
    );
    expect(calls, 3);
  });

  test('only a late HTTP 200 can recover the pending exchange', () async {
    final first = Completer<http.Response>();
    var calls = 0;
    await expectLater(
      run((_) {
        calls++;
        if (calls == 1) return first.future;
        if (calls == 2) first.complete(http.Response('not a session', 201));
        return Completer<http.Response>().future;
      }, acceptLateSuccess: true),
      throwsA(isA<TimeoutException>()),
    );
    expect(calls, 3);
  });

  for (final status in [401, 403, 503]) {
    test(
      'late $status rejection or cooldown wins before another success',
      () async {
        final first = Completer<http.Response>();
        final second = Completer<http.Response>();
        final stats = RetryStats();
        var calls = 0;
        final response = await run(
          (_) {
            calls++;
            if (calls == 1) return first.future;
            first.complete(
              http.Response(
                'stop',
                status,
                headers: status == 503 ? {'retry-after': '30'} : {},
              ),
            );
            return second.future;
          },
          stats: stats,
          retryStatusCodes: {503},
          acceptLateSuccess: true,
        );
        expect(response.statusCode, status);
        expect(calls, 2);
        final acceptedHost = stats.host;
        final preferredRoute = NotifierRoute.preferredIndex(hosts);
        second.complete(http.Response('too late success', 200));
        await Future<void>.delayed(Duration.zero);
        expect(stats.host, acceptedHost);
        expect(NotifierRoute.preferredIndex(hosts), preferredRoute);
      },
    );
  }

  test(
    'account cancellation cannot accept a late successful response',
    () async {
      final first = Completer<http.Response>();
      final stats = RetryStats();
      var wanted = true, calls = 0;
      await expectLater(
        run(
          (_) {
            calls++;
            if (calls == 1) return first.future;
            wanted = false;
            first.complete(http.Response('cancelled account', 200));
            return Completer<http.Response>().future;
          },
          stats: stats,
          stillWanted: () => wanted,
          acceptLateSuccess: true,
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(calls, 2);
      expect(stats.host, isNull);
    },
  );

  test(
    'late recovery keeps the original deadline and ignores results after it',
    () async {
      final pending = <Completer<http.Response>>[];
      final stats = RetryStats();
      await expectLater(
        run(
          (_) {
            final response = Completer<http.Response>();
            pending.add(response);
            return response.future;
          },
          stats: stats,
          acceptLateSuccess: true,
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(pending, hasLength(3));
      expect(stats.attempts, 3);
      for (final response in pending) {
        response.complete(http.Response('after deadline', 200));
      }
      await Future<void>.delayed(Duration.zero);
      expect(stats.host, isNull);
      expect(NotifierRoute.preferredIndex(hosts), 0);
    },
  );

  test('адрес, который сработал, пробуется первым в следующий раз', () async {
    const pair = ['https://dead', 'https://alive'];
    await run((host) async {
      if (host == 'https://dead') throw http.ClientException('no route');
      return http.Response('ok', 200);
    }, hostList: pair);
    final tried = <String>[];
    await run((host) async {
      tried.add(host);
      return http.Response('ok', 200);
    }, hostList: pair);
    expect(tried, ['https://alive']);
  });

  test('a failed fallback never replaces a working preferred route', () async {
    for (final status in [401, 429, 502, 503, 504, 522]) {
      NotifierRoute.remember(hosts.last);
      final tried = <String>[];
      final stats = RetryStats();
      final response = await run((host) async {
        tried.add(host);
        if (host == hosts.last) throw http.ClientException('offline');
        return http.Response('failed', status);
      }, stats: stats);
      expect(response.statusCode, status);
      expect(tried, hosts.reversed);
      expect(stats.host, isNull);
      expect(NotifierRoute.preferredIndex(hosts), 1);
    }
  });

  test(
    'optional reads do not retry permission failures or cooldowns',
    () async {
      for (final status in [401, 403, 429, 502]) {
        final tried = <String>[];
        final response = await readWithFallback(
          (host) async {
            tried.add(host);
            return http.Response('', status, headers: {'retry-after': '60'});
          },
          hosts: hosts,
          timeout: const Duration(seconds: 6),
        );
        expect(response.statusCode, status);
        expect(tried, [hosts.first]);
      }
    },
  );

  test('сетевая ошибка повторяется', () async {
    var calls = 0;
    final response = await run((host) async {
      calls++;
      if (calls < 3) throw http.ClientException('connection reset');
      return http.Response('ok', 200);
    });
    expect(response.statusCode, 200);
    expect(calls, 3);
  });

  test('ответ сервера не повторяется, даже ошибка', () async {
    var calls = 0;
    final stats = RetryStats();
    final response = await run((host) async {
      calls++;
      return http.Response('no', 401);
    }, stats: stats);
    expect(response.statusCode, 401);
    expect(calls, 1);
    expect(stats.neededRecovery, isFalse);
  });

  test(
    'temporary statuses retry only with explicit idempotent opt-in',
    () async {
      var calls = 0;
      final original = await run((host) async {
        calls++;
        return http.Response('unavailable', 503);
      });
      expect(original.statusCode, 503);
      expect(calls, 1);
      calls = 0;
      final tried = <String>[];
      final stats = RetryStats();
      final recovered = await run(
        (host) async {
          tried.add(host);
          calls++;
          return http.Response('reply', calls == 1 ? 503 : 200);
        },
        retryStatusCodes: {503},
        stats: stats,
      );
      expect(recovered.statusCode, 200);
      expect(tried, hosts);
      expect(stats.attempts, 2);
      expect(stats.neededRecovery, isTrue);
      expect(NotifierRoute.preferredIndex(hosts), 1);
    },
  );

  test(
    'credential rejection never retries with transient statuses enabled',
    () async {
      var calls = 0;
      final response = await run((_) async {
        calls++;
        return http.Response('invalid credentials', 401);
      }, retryStatusCodes: {500, 502, 503, 504});
      expect(response.statusCode, 401);
      expect(calls, 1);
    },
  );

  test(
    'long Retry-After is returned without an early retry or unbounded wait',
    () async {
      for (final value in ['30', 'Thu, 22 Oct 2026 15:00:00 GMT']) {
        var calls = 0;
        final response = await run(
          (_) async {
            calls++;
            return http.Response('busy', 503, headers: {'retry-after': value});
          },
          retryStatusCodes: {503},
          acceptLateSuccess: true,
        );
        expect(response.statusCode, 503);
        expect(calls, 1);
      }
    },
  );

  test(
    'retry exhaustion returns the last service response and does not prefer a failed route',
    () async {
      var calls = 0;
      final stats = RetryStats();
      final response = await run(
        (_) async {
          calls++;
          return http.Response('busy', 503);
        },
        retryStatusCodes: {503},
        stats: stats,
      );
      expect(response.statusCode, 503);
      expect(calls, short.length);
      expect(stats.attempts, short.length);
      expect(stats.host, isNull);
      expect(NotifierRoute.preferredIndex(hosts), 0);
    },
  );

  test('short Retry-After is honored before retrying a safe request', () async {
    var calls = 0;
    final elapsed = Stopwatch()..start();
    final response = await run(
      (_) async {
        calls++;
        return calls == 1
            ? http.Response('busy', 503, headers: {'retry-after': '1'})
            : http.Response('ok', 200);
      },
      retryStatusCodes: {503},
      acceptLateSuccess: true,
    );
    expect(response.statusCode, 200);
    expect(calls, 2);
    expect(elapsed.elapsed, greaterThanOrEqualTo(const Duration(seconds: 1)));
  });

  test('account changing during backoff prevents the next request', () async {
    var wanted = true, calls = 0;
    await expectLater(
      run(
        (_) async {
          calls++;
          Timer(const Duration(milliseconds: 2), () => wanted = false);
          throw http.ClientException('reset');
        },
        stillWanted: () => wanted,
        pause: const Duration(milliseconds: 10),
      ),
      throwsA(isA<http.ClientException>()),
    );
    expect(calls, 1);
  });

  test('все попытки исчерпаны — таймаут, число попыток известно', () async {
    var calls = 0;
    final stats = RetryStats();
    await expectLater(
      run((host) {
        calls++;
        return Completer<http.Response>().future;
      }, stats: stats),
      throwsA(isA<TimeoutException>()),
    );
    expect(calls, 3);
    expect(stats.attempts, 3);
    expect(stats.host, isNull);
  });

  test('сменился аккаунт — повтор не делается', () async {
    var calls = 0;
    await expectLater(
      run((host) {
        calls++;
        return Completer<http.Response>().future;
      }, stillWanted: () => false),
      throwsA(isA<TimeoutException>()),
    );
    expect(calls, 1);
  });

  test('один адрес — повторы идут на него же', () async {
    final tried = <String>[];
    await expectLater(
      run((host) {
        tried.add(host);
        return Completer<http.Response>().future;
      }, hostList: ['https://main']),
      throwsA(isA<TimeoutException>()),
    );
    expect(tried, ['https://main', 'https://main', 'https://main']);
  });

  test('запасной адрес подключён только к боевому воркеру', () {
    final configured = BackendConfig.notifierHosts;
    expect(configured, [
      'https://api.pdd-drive.app',
      'https://pdd-install-notifier.sergei-pdd.workers.dev',
    ]);
    expect(BackendConfig.telemetryHosts, configured);
    expect(BackendConfig.questionVideoUrl, configured.first);
    expect(BackendConfig.notifierUrl, configured.last);
    expect(configured.toSet().length, configured.length);
  });

  test('the address that worked is used first after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    NotifierRoute.remember(hosts.last);
    // Saving is fire-and-forget; let it reach the mocked preferences.
    await Future<void>.delayed(Duration.zero);
    NotifierRoute.reset();
    expect(NotifierRoute.preferredIndex(hosts), 0);
    await NotifierRoute.restore();
    expect(NotifierRoute.preferredIndex(hosts), 1);
    // A route chosen in this launch beats the saved one.
    NotifierRoute.reset();
    NotifierRoute.remember(hosts.first);
    await NotifierRoute.restore();
    expect(NotifierRoute.preferredIndex(hosts), 0);
  });

  test('a saved address expires after a week', () async {
    final old = DateTime.now()
        .subtract(const Duration(days: 8))
        .millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'notifier_route_v1': '{"host":"${hosts.last}","at":$old}',
    });
    await NotifierRoute.restore();
    expect(NotifierRoute.preferredIndex(hosts), 0);
  });
}
