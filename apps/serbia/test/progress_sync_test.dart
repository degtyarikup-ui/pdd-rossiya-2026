import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Cloud {
  int revision = 0;
  Map<String, dynamic> snapshot = {'epoch': 0, 'fields': {}};
  Future<Map<String, dynamic>> send(Map<String, dynamic> request) async {
    if (request['revision'] != revision) {
      return {'revision': revision, 'snapshot': snapshot};
    }
    if (request['snapshot'] != null) {
      snapshot = jsonDecode(jsonEncode(request['snapshot']));
      revision++;
    }
    return {'revision': revision};
  }

  Future<void> sync(SerbiaProgressStore store) async {
    do {
      await store.exchange('ana', send);
    } while (store.hasPendingChanges);
  }
}

void main() {
  var today = DateTime(2026, 12, 1, 13);
  Future<SerbiaProgressStore> phone(
    String id, [
    Map<String, Object> initial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    return SerbiaProgressStore(
      await SharedPreferences.getInstance(),
      writerId: id,
      now: () => today,
    );
  }

  Future<void> answer(SerbiaProgressStore store, bool correct) =>
      store.recordAnswer(
        'rs-7',
        correct: correct,
        selectedAnswers: [correct ? 0 : 1],
      );

  setUp(() => today = DateTime(2026, 12, 1, 13));
  test(
    'existing guest progress restores on a clean phone across every learning mode',
    () async {
      final cloud = _Cloud(), a = await phone('A'), b = await phone('B');
      await answer(a, false);
      await a.toggleFavorite('rs-7');
      await a.recordTicket(5, correctAnswers: 39, totalAnswered: 40);
      await a.recordGameScore('cards', score: 40, combo: 3);
      await a.recordExam(
        SerbiaExamResult(
          completedAt: today,
          passed: true,
          correctAnswers: 39,
          wrongAnswers: 1,
          sessionId: 'exam1',
        ),
      );
      await a.saveSession(
        SerbiaSession(questionIds: ['rs-7', 'rs-8'], index: 1, savedAt: today),
      );
      await a.saveSettings(
        const SerbiaSettings(themeMode: 'dark', remindersEnabled: true),
      );
      final feed = {
        'ids': ['rs-7'],
        'current': 'rs-7',
        'responses': {},
        'history': {
          'rs-7': [false, true, 12],
        },
      };
      await a.saveFeed(jsonEncode(feed), resetRevision: a.resetRevision);
      await a.selectAccount('ana');
      await cloud.sync(a);
      await b.selectAccount('ana');
      await cloud.sync(b);
      final state = await b.load();
      expect(state.mistakes, {'rs-7'});
      expect(state.favorites, {'rs-7'});
      expect(state.ticketProgress[5]?.correctAnswers, 39);
      expect(state.exams.single.sessionId, 'exam1');
      expect(state.games['cards']?.bestCombo, 3);
      expect(state.session?.index, 1);
      expect(state.settings.themeMode, 'dark');
      expect(state.settings.remindersEnabled, false);
      expect((await a.load()).settings.remindersEnabled, true);
      expect(jsonDecode(state.feedState!), feed);
      expect(state.streak.current, 1);
      expect(cloud.revision, 1);
    },
  );

  test(
    'concurrent offline work merges, removed favorites and cleared sessions stay removed',
    () async {
      final cloud = _Cloud(), a = await phone('A'), b = await phone('B');
      await a.selectAccount('ana');
      await b.selectAccount('ana');
      await a.toggleFavorite('rs-7');
      await a.saveSession(SerbiaSession(questionIds: ['rs-7']));
      await answer(a, false);
      await cloud.sync(a);
      await cloud.sync(b);
      today = today.add(const Duration(days: 1));
      await answer(a, false);
      await a.recordGameScore('cards', score: 90, combo: 2);
      today = today.add(const Duration(days: 1));
      await answer(b, true);
      await b.toggleFavorite('rs-7');
      await b.toggleFavorite('rs-8');
      await b.saveSession(null);
      await b.recordGameScore('cards', score: 75, combo: 5);
      await cloud.sync(b);
      await cloud.sync(a);
      await cloud.sync(b);
      for (final store in [a, b]) {
        final state = await store.load();
        expect(state.questions['rs-7']?.attemptsCount, 3);
        expect(state.questions['rs-7']?.wrongAttempts, 2);
        expect(state.mistakes, isEmpty);
        expect(state.favorites, {'rs-8'});
        expect(state.games['cards']?.bestScore, 90);
        expect(state.games['cards']?.bestCombo, 5);
        expect(state.streak.current, 3);
        expect(state.session, isNull);
        expect(store.hasPendingChanges, isFalse);
      }
      await a.resetProgress();
      await cloud.sync(a);
      await b.toggleFavorite('stale');
      await cloud.sync(b);
      expect((await b.load()).favorites, isEmpty);
      expect((await b.load()).questions, isEmpty);
    },
  );

  test(
    'lost acknowledgement, restart, edits during upload and account switches',
    () async {
      final cloud = _Cloud(), a = await phone('A');
      await a.selectAccount('ana');
      await answer(a, true);
      await a.exchange('ana', cloud.send);
      await expectLater(
        a.exchange('ana', (request) async {
          await cloud.send(request);
          throw TimeoutException('lost reply');
        }),
        throwsA(isA<TimeoutException>()),
      );
      final prefs = await SharedPreferences.getInstance();
      final restarted = await phone('A', {
        for (final key in prefs.getKeys()) key: prefs.get(key)!,
      });
      await restarted.selectAccount('ana');
      await cloud.sync(restarted);
      expect((await restarted.load()).questions['rs-7']?.attemptsCount, 1);
      await restarted.toggleFavorite('first');
      final gate = Completer<void>(), started = Completer<void>();
      final uploading = restarted.exchange('ana', (request) async {
        started.complete();
        await gate.future;
        return cloud.send(request);
      });
      await started.future;
      await restarted.toggleFavorite('second');
      gate.complete();
      await uploading;
      expect(restarted.hasPendingChanges, true);
      await cloud.sync(restarted);
      final stale = Completer<Map<String, dynamic>>(),
          reading = Completer<void>();
      final downloading = restarted.exchange('ana', (_) {
        reading.complete();
        return stale.future;
      });
      await reading.future;
      await restarted.selectAccount(null);
      expect((await restarted.load()).questions, isEmpty);
      await restarted.toggleFavorite('guest');
      await restarted.selectAccount('boris');
      stale.complete({'revision': cloud.revision, 'snapshot': cloud.snapshot});
      await downloading;
      expect((await restarted.load()).favorites, {'guest'});
      await restarted.selectAccount('ana');
      expect((await restarted.load()).favorites, {'first', 'second'});
      await restarted.eraseAccount('ana');
      await restarted.selectAccount('ana');
      expect((await restarted.load()).questions, isEmpty);
    },
  );
}
