import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/notifier_api.dart';

void main() {
  setUp(NotifierRoute.reset);

  testWidgets(
    'a failed TLS handshake leaves time for store verification on the other route',
    (tester) async {
      final calls = <http.Request>[];
      final verified = Completer<http.Response>();
      final check = http.runWithClient(
        () => NotifierApi.post(
          '/api/user/purchase',
          idempotent: true,
          body: 'same-receipt',
          attempts: NotifierApi.storeVerificationAttempts,
        ),
        () => MockClient((request) async {
          calls.add(request);
          if (calls.length == 1) throw const HandshakeException('TLS');
          return verified.future;
        }),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 27));
      verified.complete(http.Response('confirmed', 200));
      await tester.pump();
      expect((await check).body, 'confirmed');
      expect(calls.map((r) => r.url.origin), BackendConfig.notifierHosts);
      expect(calls.map((r) => r.body), ['same-receipt', 'same-receipt']);
      expect(NotifierRoute.preferredIndex(BackendConfig.notifierHosts), 1);
    },
  );

  testWidgets(
    'TLS failure on fallback does not lose the first receipt confirmation',
    (tester) async {
      final primary = Completer<http.Response>();
      var calls = 0;
      final check = http.runWithClient(
        () => NotifierApi.post(
          '/api/user/purchase',
          idempotent: true,
          attempts: NotifierApi.storeVerificationAttempts,
        ),
        () => MockClient((_) async {
          if (++calls == 1) return primary.future;
          throw const HandshakeException('TLS');
        }),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 40));
      expect(calls, 2);
      await tester.pump(const Duration(seconds: 4));
      primary.complete(http.Response('confirmed', 200));
      await tester.pump();
      expect((await check).body, 'confirmed');
      expect(NotifierRoute.preferredIndex(BackendConfig.notifierHosts), 0);
    },
  );

  test(
    'an account change stops receipt failover with stale credentials',
    () async {
      var active = true;
      var calls = 0;
      await expectLater(
        http.runWithClient(
          () => NotifierApi.post(
            '/api/user/purchase',
            idempotent: true,
            stillWanted: () => active,
            attempts: NotifierApi.storeVerificationAttempts,
          ),
          () => MockClient((_) async {
            calls++;
            active = false;
            throw const HandshakeException('TLS');
          }),
        ),
        throwsA(isA<HandshakeException>()),
      );
      expect(calls, 1);
    },
  );

  testWidgets(
    'two stalled routes share one minute and ignore confirmations after expiry',
    (tester) async {
      final replies = <Completer<http.Response>>[];
      final check = http.runWithClient(
        () => NotifierApi.post(
          '/api/user/purchase',
          idempotent: true,
          attempts: NotifierApi.storeVerificationAttempts,
        ),
        () => MockClient((_) {
          final reply = Completer<http.Response>();
          replies.add(reply);
          return reply.future;
        }),
      );
      var timedOut = false;
      final result = expectLater(
        check,
        throwsA(isA<TimeoutException>()),
      ).then((_) => timedOut = true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 59));
      expect(replies, hasLength(2));
      expect(timedOut, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(timedOut, isTrue);
      await result;
      replies.last.complete(http.Response('too late', 200));
      replies.first.complete(http.Response('too late', 200));
      await tester.pump();
      expect(NotifierRoute.preferredIndex(BackendConfig.notifierHosts), 0);
    },
  );

  test(
    'late receipt confirmation finishes the pending fallback check',
    () async {
      final primary = Completer<http.Response>();
      final fallback = Completer<http.Response>();
      final fallbackStarted = Completer<void>();
      final bodies = <String>[];
      await http.runWithClient(
        () async {
          final result = NotifierApi.post(
            '/api/user/purchase',
            idempotent: true,
            body: 'same-receipt',
            attempts: [
              const Duration(milliseconds: 10),
              const Duration(seconds: 1),
            ],
          );
          await fallbackStarted.future;
          primary.complete(http.Response('verified', 200));
          try {
            expect((await result).body, 'verified');
            expect(bodies, ['same-receipt', 'same-receipt']);
          } finally {
            fallback.complete(http.Response('retry later', 503));
          }
        },
        () => MockClient((request) {
          bodies.add(request.body);
          if (bodies.length == 1) return primary.future;
          fallbackStarted.complete();
          return fallback.future;
        }),
      );
    },
  );
  test(
    'idempotent status and payment check recover via fallback; creation does not replay',
    () async {
      final requests = <http.Request>[];
      await http.runWithClient(
        () async {
          expect((await NotifierApi.get('/api/user/status')).statusCode, 200);
          expect(
            requests.map((r) => r.url.host),
            BackendConfig.notifierHosts.map((h) => Uri.parse(h).host),
          );
          requests.clear();
          await NotifierApi.post(
            '/api/user/pay-intent',
            idempotent: false,
            body: 'order',
          );
          expect(requests, hasLength(1));
          expect(
            requests.single.url.host,
            Uri.parse(BackendConfig.notifierHosts.last).host,
          );
          NotifierRoute.reset();
          requests.clear();
          await NotifierApi.post(
            '/api/user/pay-check',
            idempotent: true,
            body: 'same-order',
          );
          expect(requests, hasLength(2));
          expect(requests.every((r) => r.body == 'same-order'), isTrue);
        },
        () => MockClient((request) async {
          requests.add(request);
          if (request.url.host == Uri.parse(BackendConfig.notifierUrl).host) {
            throw http.ClientException('blocked');
          }
          return http.Response('{}', 200);
        }),
      );
    },
  );
  test(
    'a one-shot request moves to the other address only when the first was never reached',
    () async {
      final primary = Uri.parse(BackendConfig.notifierUrl).host;
      for (final (error, expectedHosts) in <(Object, int)>[
        (const SocketException('Failed host lookup: \'blocked\''), 2),
        (const HandshakeException('Connection terminated during handshake'), 2),
        (
          const SocketException(
            'Connection refused',
            osError: OSError('Connection refused', 111),
          ),
          2,
        ),
        // The server may already have acted: never send the operation twice.
        (TimeoutException('no answer'), 1),
        (
          const SocketException(
            'Connection reset by peer',
            osError: OSError('Connection reset by peer', 104),
          ),
          1,
        ),
        (const HttpException('Connection closed before full header'), 1),
      ]) {
        NotifierRoute.reset();
        final hosts = <String>[];
        Future<http.Response> send() => http.runWithClient(
          () => NotifierApi.post(
            '/api/user/pay-intent',
            idempotent: false,
            body: 'order',
          ),
          () => MockClient((request) async {
            hosts.add(request.url.host);
            if (request.url.host == primary) throw error;
            return http.Response('{}', 200);
          }),
        );
        if (expectedHosts == 2) {
          expect((await send()).statusCode, 200, reason: '$error');
          expect(hosts, [
            primary,
            Uri.parse(BackendConfig.notifierHosts.last).host,
          ]);
          // The address that worked is used first from now on.
          expect(
            NotifierApi.uri('/x').host,
            Uri.parse(BackendConfig.notifierHosts.last).host,
          );
        } else {
          await expectLater(send(), throwsA(same(error)), reason: '$error');
          expect(hosts, [primary]);
        }
      }
    },
  );

  test(
    'one-shot fallback rejects an unhealthy route without another POST',
    () async {
      final hosts = BackendConfig.notifierHosts;
      final tried = <String>[];
      final response = await http.runWithClient(
        () => NotifierApi.postOnce('/api/user/pay-intent', body: 'order'),
        () => MockClient((request) async {
          tried.add(request.url.origin);
          if (tried.length == 1) throw const HandshakeException('never sent');
          return http.Response('', 502);
        }),
      );
      expect(response.statusCode, 502);
      expect(tried, hosts);
      expect(NotifierRoute.preferredIndex(hosts), 0);
    },
  );

  test('unknown creation outcome sends exactly one request', () async {
    var calls = 0;
    await http.runWithClient(
      () async {
        await expectLater(
          NotifierApi.post(
            '/api/user/pay-intent',
            idempotent: false,
            body: 'one',
          ),
          throwsA(isA<http.ClientException>()),
        );
        expect(calls, 1);
      },
      () => MockClient((_) async {
        calls++;
        throw http.ClientException('unknown outcome');
      }),
    );
  });
}
