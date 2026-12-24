import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    NotifierRoute.reset();
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    NotifierRoute.reset();
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'app opens use the durable usage outbox without requiring an account',
    () async {
      final requests = <Map<String, dynamic>>[];
      final reporter = UsageReporter(
        endpoint: 'https://test',
        secret: 'test',
        client: MockClient((request) async {
          expect(request.headers.containsKey('authorization'), isFalse);
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response('{}', 200);
        }),
      );
      await reporter.record(UsageFeature.appOpen);
      await reporter.record(UsageFeature.tickets);
      expect(requests.first['events'].single['feature'], 'app_open');
      expect(requests.first['installId'], requests.last['installId']);
      expect(requests.last['events'].single['feature'], 'tickets');
    },
  );

  test(
    'usage fallback preserves the entire batch for server deduplication',
    () async {
      final requests = <http.Request>[];
      final reporter = UsageReporter(
        secret: 'test',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('{}', requests.length == 1 ? 503 : 200);
        }),
      );
      await reporter.record(UsageFeature.appOpen);
      expect(requests, hasLength(2));
      expect(requests.map((r) => r.url.host), [
        Uri.parse(BackendConfig.notifierFallbackUrl).host,
        Uri.parse(BackendConfig.notifierUrl).host,
      ]);
      expect(requests.map((r) => r.url.path), everyElement('/api/usage'));
      expect(requests.last.body, requests.first.body);
      final event = (jsonDecode(requests.first.body) as Map)['events'].single;
      expect(event['feature'], 'app_open');
      expect(event['id'], isNotEmpty);
      expect(event['ts'], isA<int>());
      final prefs = await SharedPreferences.getInstance();
      expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), isEmpty);
    },
  );

  test(
    'restored offline queue keeps the original day on a routing failure',
    () async {
      final event = {
        'id': '0123456789abcdef0123456789abcdef',
        'ts': DateTime.now()
            .subtract(const Duration(days: 7))
            .millisecondsSinceEpoch,
        'feature': 'app_open',
      };
      SharedPreferences.setMockInitialValues({
        UsageReporter.queueKey: jsonEncode([event]),
      });
      final requests = <http.Request>[];
      final reporter = UsageReporter(
        secret: 'test',
        client: MockClient((request) async {
          requests.add(request);
          if (requests.length == 1) throw http.ClientException('offline');
          return http.Response('{"ok":true}', 200);
        }),
      );
      await reporter.record(UsageFeature.appOpen);
      expect(requests, hasLength(2));
      expect(requests.first.body, requests.last.body);
      final events = (jsonDecode(requests.last.body) as Map)['events'] as List;
      expect(events, hasLength(2));
      expect(events.first, event);
      final prefs = await SharedPreferences.getInstance();
      expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), isEmpty);
    },
  );

  test(
    'offline events retry with original IDs and times; concurrent starts survive',
    () async {
      var online = false;
      var now = DateTime.now();
      final bodies = <Map<String, dynamic>>[];
      final reporter = UsageReporter(
        endpoint: 'https://test',
        secret: 'test',
        now: () => now,
        client: MockClient((r) async {
          expect(r.url.path, '/api/usage');
          expect(r.headers['x-install-secret'], 'test');
          bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
          return http.Response('{}', online ? 200 : 503);
        }),
      );
      await Future.wait([
        reporter.record(UsageFeature.tickets),
        reporter.record(UsageFeature.feed),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(prefs.getString(UsageReporter.queueKey)!);
      expect(saved, hasLength(2));
      expect(saved[0]['id'], bodies.first['events'][0]['id']);
      online = true;
      expect(bodies, hasLength(1));
      now = now.add(const Duration(seconds: 31));
      await reporter.flush();
      expect(bodies.last['events'], saved);
      expect(bodies.last['installId'], bodies.first['installId']);
      expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), isEmpty);
    },
  );

  test(
    '503 backoff retains new events and respects server Retry-After',
    () async {
      var now = DateTime.now();
      var calls = 0;
      final reporter = UsageReporter(
        endpoint: 'https://test',
        secret: 'test',
        now: () => now,
        client: MockClient((r) async {
          calls++;
          return calls == 1
              ? http.Response('{}', 503, headers: {'retry-after': '120'})
              : http.Response('{}', 200);
        }),
      );
      await reporter.record(UsageFeature.exam);
      for (var i = 0; i < 10; i++) {
        await reporter.record(UsageFeature.game);
      }
      now = now.add(const Duration(seconds: 31));
      await reporter.flush();
      expect(calls, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(
        jsonDecode(prefs.getString(UsageReporter.queueKey)!),
        hasLength(11),
      );
      now = now.add(const Duration(seconds: 90));
      await reporter.flush();
      expect(calls, 2);
      expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), isEmpty);
    },
  );

  test(
    'new instance sends offline outbox in bounded batches, without losing events',
    () async {
      final events = List.generate(
        120,
        (i) => {
          'id': i.toRadixString(16).padLeft(32, '0'),
          'ts': DateTime.now().millisecondsSinceEpoch,
          'feature': 'game',
        },
      );
      SharedPreferences.setMockInitialValues({
        UsageReporter.queueKey: jsonEncode(events),
      });
      final sizes = <int>[];
      final reporter = UsageReporter(
        endpoint: 'https://test',
        secret: 'test',
        client: MockClient((r) async {
          sizes.add((jsonDecode(r.body)['events'] as List).length);
          return http.Response('{}', 200);
        }),
      );
      await reporter.flush();
      expect(sizes, [50, 50, 20]);
      final prefs = await SharedPreferences.getInstance();
      expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), isEmpty);
    },
  );

  test('missing application secret sends no network request', () async {
    final reporter = UsageReporter(
      endpoint: 'https://test',
      secret: '',
      client: MockClient((r) async => throw StateError('must not send')),
    );
    await reporter.record(UsageFeature.exam);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UsageReporter.queueKey), isNull);
  });

  test('broken or future starts cannot block the next valid start', () async {
    var now = DateTime.now();
    final future = {
      'id': 'a' * 32,
      'feature': 'exam',
      'ts': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
    };
    SharedPreferences.setMockInitialValues({
      UsageReporter.queueKey: jsonEncode([
        future,
        null,
        {...future, 'feature': 'not_a_mode'},
        {...future, 'id': 'broken'},
      ]),
    });
    final sent = <Map>[];
    final reporter = UsageReporter(
      now: () => now,
      endpoint: 'https://test',
      secret: 'test',
      client: MockClient((request) async {
        sent.add(jsonDecode(request.body) as Map);
        return http.Response('{"ok":true}', 200);
      }),
    );
    await reporter.record(UsageFeature.tickets);
    expect(sent.single['events'].single['feature'], 'tickets');
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), [future]);
    now = now.add(const Duration(hours: 1));
    await reporter.flush();
    expect(sent.last['events'].single, future);
    expect(prefs.getInt('${UsageReporter.queueKey}_malformed'), 3);
    expect(jsonDecode(prefs.getString(UsageReporter.queueKey)!), isEmpty);
  });

  test('an unreadable outbox does not prevent saving a new start', () async {
    SharedPreferences.setMockInitialValues({UsageReporter.queueKey: '['});
    final reporter = UsageReporter(
      endpoint: 'https://test',
      secret: 'test',
      client: MockClient((request) async => http.Response('', 503)),
    );
    await reporter.record(UsageFeature.exam);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('${UsageReporter.queueKey}_malformed'), 1);
    final saved = jsonDecode(prefs.getString(UsageReporter.queueKey)!);
    expect(saved.single['feature'], 'exam');
  });

  for (final feature in ['parking', 'violator', 'drive']) {
    test(
      '$feature starts survive zero answers, snapshots and a lost response',
      () async {
        var online = false;
        var now = DateTime.now();
        final sent = <Map>[];
        final reporter = UsageReporter(
          endpoint: 'https://test',
          secret: 'test',
          now: () => now,
          client: MockClient((r) async {
            sent.add(jsonDecode(r.body) as Map);
            return http.Response('{}', online ? 200 : 503);
          }),
        );
        final start = {
          'event': 'usage_start',
          'feature': feature,
          'id': 'session-1:1',
          'ts': now.millisecondsSinceEpoch,
        };
        await reporter.recordGameEvent(start);
        await reporter.recordGameSummary({
          'usage_events': [start, start],
        });
        final prefs = await SharedPreferences.getInstance();
        expect(
          jsonDecode(prefs.getString(UsageReporter.queueKey)!),
          hasLength(1),
        );
        online = true;
        now = now.add(const Duration(seconds: 31));
        await reporter.flush();
        expect(sent.last['events'], sent.first['events']);
        final count = sent.length;
        await reporter.recordGameSummary({
          'usage_events': [start],
        });
        expect(
          sent,
          hasLength(count),
          reason: 'exit does not book the round twice',
        );

        final restarted = UsageReporter(
          endpoint: 'https://test',
          secret: 'test',
          now: () => now,
          client: MockClient((r) async {
            sent.add(jsonDecode(r.body) as Map);
            return http.Response('{}', 200);
          }),
        );
        await restarted.recordGameEvent(start);
        expect(
          sent.last['events'],
          sent.first['events'],
          reason: 'server dedup ID survives process restart',
        );
        await restarted.recordGameEvent({...start, 'id': 'session-1:2'});
        expect(
          sent.last['events'][0]['id'],
          isNot(sent.first['events'][0]['id']),
        );
      },
    );
  }

  test('malformed native events cannot block the usage outbox', () async {
    final sent = <Map>[];
    final now = DateTime.now();
    final reporter = UsageReporter(
      endpoint: 'https://test',
      secret: 'test',
      now: () => now,
      client: MockClient((r) async {
        sent.add(jsonDecode(r.body) as Map);
        return http.Response('{}', 200);
      }),
    );
    final start = {
      'event': 'usage_start',
      'feature': 'game',
      'id': 'session:1',
      'ts': now.millisecondsSinceEpoch,
    };
    for (final event in [
      {...start, 'event': 'run_finished'},
      {...start, 'feature': 'unknown'},
      {...start, 'id': '../invalid'},
      {...start, 'ts': 'now'},
      {
        ...start,
        'ts': now.subtract(const Duration(days: 90)).millisecondsSinceEpoch,
      },
      {
        ...start,
        'ts': now.add(const Duration(minutes: 6)).millisecondsSinceEpoch,
      },
    ]) {
      await reporter.recordGameEvent(event);
    }
    expect(sent, isEmpty);
    await reporter.recordGameEvent(start);
    expect(sent.single['events'][0]['feature'], 'game');
  });

  test(
    'unfinished training keeps its explicit mode for a resumed start',
    () async {
      final ds = ProgressDataSource();
      await ds.init();
      await ds.saveUnfinishedSession(
        title: 'Тема',
        questionIds: ['q1'],
        index: 0,
        category: TicketCategory.ab,
        usageFeature: 'topics',
      );
      expect(
        ds.loadUnfinishedSession(TicketCategory.ab)?['usageFeature'],
        'topics',
      );
    },
  );
}
