import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/data/services/game_score_outbox.dart';
import 'package:pdd_app/presentation/screens/game/godot_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late String owner;
  late List<String> sent;
  late List<int> confirmed;
  late Future<http.Response> Function(Map<String, dynamic>) api;

  GameScoreOutbox open(String user) {
    final q = GameScoreOutbox(
      userId: user,
      current: () => owner == user,
      clock: () => now,
      send: (body) {
        sent.add('$user/${body['runId']}/${body['score'] ?? body['runScore']}');
        return api(body);
      },
      confirmed: (body) async => confirmed.add(body['rank'] as int),
    );
    addTearDown(q.close);
    return q;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime.utc(2026, 12, 30, 10);
    owner = 'a';
    sent = [];
    confirmed = [];
    api = (_) async => http.Response('{"ok":true,"rank":7}', 200);
  });

  test(
    'two full rounds survive 429, restart, login switch and retry once',
    () async {
      final box = open('a');
      const first = {'runId': 'start-1', 'score': 1500};
      const second = {'runId': 'start-2', 'score': 1500};
      final ok = api;
      api = (row) async => sent.length == 2
          ? http.Response('{}', 429, headers: {'retry-after': '38'})
          : ok(row);
      await Future.wait([box.submit(first), box.submit(second)]);
      expect(sent, ['a/start-1/1500', 'a/start-2/1500']);
      expect(confirmed, [7]);
      expect(box.delivery.value, GameScoreDelivery.pending);
      box.close();
      owner = 'b';
      now = now.add(const Duration(seconds: 37));
      await open('b').flush();
      owner = 'a';
      final fresh = open('a');
      await fresh.flush();
      expect(sent, hasLength(2));
      now = now.add(const Duration(seconds: 1));
      await fresh.flush();
      await fresh.flush();
      expect(sent, ['a/start-1/1500', 'a/start-2/1500', 'a/start-2/1500']);
      expect(confirmed, [7, 7]);
      expect(fresh.delivery.value, GameScoreDelivery.confirmed);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    },
  );

  test(
    'a later cumulative score survives a delayed response for the same ID',
    () async {
      final box = open('a');
      final wait = Completer<http.Response>(), started = Completer<void>();
      final ok = api;
      api = (row) async {
        if (sent.length == 1) {
          started.complete();
          return wait.future;
        }
        return ok(row);
      };
      final first = box.submit({'runId': 'session', 'runScore': 40});
      await started.future;
      final next = box.submit({'runId': 'session', 'runScore': 82});
      await Future<void>.delayed(Duration.zero);
      wait.complete(http.Response('{"ok":true,"rank":23}', 200));
      await Future.wait([first, next]);
      expect(sent, ['a/session/40', 'a/session/82']);
      expect(confirmed, [23, 7]);
    },
  );

  test(
    'unregistered results are visible and never registered retroactively',
    () async {
      final box = open('a');
      api = (_) async => http.Response('{"ok":true,"ranked":false}', 200);
      await box.submit({'runId': 'offline', 'score': 40});
      await box.flush();
      expect(sent, hasLength(1));
      expect(box.delivery.value, GameScoreDelivery.unranked);
      expect(confirmed, isEmpty);
    },
  );

  test('connection failure expires without sending a day-old result', () async {
    final box = open('a');
    api = (_) async => throw http.ClientException('offline');
    await box.submit({'runId': 'expired', 'score': 42});
    now = now.add(const Duration(hours: 25));
    await box.flush();
    expect(sent, hasLength(1));
    expect(box.delivery.value, GameScoreDelivery.unranked);
    expect(confirmed, isEmpty);
  });

  test('old city runs continue on the new registration with only new points', () {
    final before =
        '${now.subtract(const Duration(hours: 25)).microsecondsSinceEpoch}-abcd';
    final current = '${now.microsecondsSinceEpoch}-efef';
    final fresh = cityRankingWindow(
      previousId: before,
      previousScore: 120,
      previousBase: 0,
      sessionId: current,
      freshRunIndex: 0,
      now: now,
    );
    expect(fresh, (runId: '$current-0', base: 120, renewed: true));
    final again = cityRankingWindow(
      previousId: fresh.runId,
      previousScore: 170,
      previousBase: fresh.base,
      sessionId: 'later',
      freshRunIndex: 0,
      now: now.add(const Duration(hours: 1)),
    );
    expect(again, (runId: '$current-0', base: 120, renewed: false));
    expect(210 - again.base, 90);
  });
}
