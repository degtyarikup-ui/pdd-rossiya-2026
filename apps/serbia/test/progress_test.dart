import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final firstDay = DateTime(2026, 12, 1, 10);

  Future<SerbiaProgressStore> makeStore({
    Map<String, Object> oldPreferences = const {},
    DateTime Function()? now,
  }) async {
    SharedPreferences.setMockInitialValues(oldPreferences);
    return SerbiaProgressStore(
      await SharedPreferences.getInstance(),
      now: now ?? () => firstDay,
    );
  }

  test(
    'profile week restores activity from a legacy streak without a day list',
    () async {
      final store = await makeStore(
        oldPreferences: {
          'streak_current': 3,
          'streak_longest': 5,
          'streak_last_active': '2026-12-01',
        },
      );
      final streak = (await store.load()).streak;
      expect(streak.hasActivityOn(DateTime(2026, 11, 28)), isFalse);
      expect(streak.hasActivityOn(DateTime(2026, 11, 29)), isTrue);
      expect(streak.hasActivityOn(firstDay), isTrue);
      expect(streak.hasActivityOn(DateTime(2026, 12, 2)), isFalse);
    },
  );

  test(
    'migrates a legacy installation without changing its existing keys',
    () async {
      final legacyQuestion = jsonEncode({
        'rs-101': {
          'isCorrect': false,
          'selectedAnswerIndex': 1,
          'answeredAt': firstDay.toIso8601String(),
          'attemptsCount': 3,
          'correctAttempts': 1,
          'wrongAttempts': 2,
        },
      });
      final store = await makeStore(
        oldPreferences: {
          'question_progress_ab': legacyQuestion,
          'question_progress_cd': jsonEncode({
            'rs-999': {'isCorrect': true},
          }),
          'ticket_progress_ab': jsonEncode({
            '4': {'correctAnswers': 5, 'totalAnswered': 7},
          }),
          'favorites_ab': jsonEncode(['rs-101']),
          'exam_results_ab': jsonEncode([
            jsonEncode({
              'ticketNumber': 0,
              'correctAnswers': 34,
              'wrongAnswers': 7,
              'passed': true,
              'completedAt': firstDay.toIso8601String(),
            }),
          ]),
          'app_settings': jsonEncode({
            'hapticsEnabled': false,
            'confirmAnswerEnabled': true,
            'voiceEnabled': true,
            'ticketCategory': 'ab',
          }),
          'streak_current': 3,
          'streak_longest': 5,
          'streak_last_active': '2026-12-01',
          'streak_start_date': '2026-11-29',
          'streak_active_days': ['2026-11-29', '2026-11-30', '2026-12-01'],
          'unfinished_session': jsonEncode({
            'category': 'ab',
            'kind': 'exam',
            'questionIds': ['rs-101', 'rs-102', 'rs-103'],
            'answers': [1, null, 0],
            'index': 1,
            'remainingSeconds': 692,
            'totalSeconds': 2700,
            'savedAt': firstDay.millisecondsSinceEpoch,
          }),
          'install_id': 'old-id',
          'install_reported': true,
          'review_prompt_requested': true,
        },
      );

      final progress = await store.load();
      expect(progress.questions.keys, ['rs-101']);
      final answer = progress.questions['rs-101']!;
      expect(answer.isCorrect, false);
      expect(answer.selectedAnswers, [1]);
      expect(answer.answeredAt, firstDay);
      expect(answer.attemptsCount, 3);
      expect(answer.correctAttempts, 1);
      expect(answer.wrongAttempts, 2);
      expect(progress.mistakes, {'rs-101'});
      expect(progress.favorites, {'rs-101'});
      expect(progress.ticketProgress[4]?.correctAnswers, 5);
      expect(progress.ticketProgress[4]?.totalAnswered, 7);
      final result = progress.exams.single;
      expect(result.completedAt, firstDay);
      expect(result.passed, true);
      expect(result.earnedPoints, isNull);
      expect(result.maxPoints, isNull);
      expect(progress.settings.voiceEnabled, true);
      expect(progress.settings.hapticsEnabled, false);
      expect(progress.settings.confirmAnswerEnabled, true);
      expect(progress.streak.current, 3);
      expect(progress.streak.longest, 5);
      expect(progress.streak.startDate, DateTime(2026, 11, 29));
      expect(progress.streak.activeDays, hasLength(3));
      final session = progress.session!;
      expect(session.kind, 'exam');
      expect(session.questionIds, ['rs-101', 'rs-102', 'rs-103']);
      expect(session.answers, [
        [1],
        null,
        [0],
      ]);
      expect(session.index, 1);
      expect(session.remainingSeconds, 692);
      expect(session.totalSeconds, 2700);
      expect(session.savedAt, firstDay);
      expect(session.deadline, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('question_progress_ab'), legacyQuestion);
      expect(prefs.getString('install_id'), 'old-id');
      expect(prefs.getBool('install_reported'), true);
      expect(prefs.getBool('review_prompt_requested'), true);
      expect((await store.load()).exams, hasLength(1));
      expect((await store.load()).questions['rs-101']?.attemptsCount, 3);
    },
  );

  test(
    'imports older suffixed-less keys and leaves corrupted fields isolated',
    () async {
      final store = await makeStore(
        oldPreferences: {
          'question_progress': jsonEncode({
            'rs-1': {'selectedAnswerIndex': 2, 'isCorrect': true},
            'broken': 'not a progress record',
          }),
          'question_progress_ab': 'not JSON',
          'favorites': jsonEncode(['rs-1', 67]),
          'app_settings': 7,
          'unfinished_session': jsonEncode({
            'category': 'cd',
            'questionIds': ['not-serbia'],
          }),
        },
      );
      final progress = await store.load();
      expect(progress.questions.keys, ['rs-1']);
      expect(progress.questions['rs-1']?.correctAttempts, 1);
      expect(progress.favorites, {'rs-1'});
      expect(progress.session, isNull);
      expect(progress.settings.themeMode, 'system');
    },
  );

  test('persists complete answer and session changes in order', () async {
    final store = await makeStore();
    final training = SerbiaSession(
      questionIds: ['rs-1'],
      index: 0,
      answers: [
        [0, 2],
      ],
      numericAnswers: ['80'],
      savedAt: firstDay,
      startedAt: firstDay,
    );
    await Future.wait([
      store.recordAnswer('rs-1', correct: false, selectedAnswers: [0]),
      store.recordAnswer(
        'rs-1',
        correct: true,
        selectedAnswers: [2, 0, 2],
        numericAnswer: '80',
        session: training,
      ),
      store.toggleFavorite('rs-1'),
    ]);
    final progress = await store.load();
    final answer = progress.questions['rs-1']!;
    expect(answer.attemptsCount, 2);
    expect(answer.correctAttempts, 1);
    expect(answer.wrongAttempts, 1);
    expect(answer.selectedAnswers, [0, 2]);
    expect(answer.numericAnswer, '80');
    expect(progress.mistakes, isEmpty);
    expect(progress.favorites, {'rs-1'});
    expect(progress.session?.answers, [
      [0, 2],
    ]);
    expect(progress.session?.numericAnswers, ['80']);
    expect(progress.streak.current, 1);
    await store.recordTicket(
      1,
      correctAnswers: 1,
      totalAnswered: 1,
      clearSession: true,
    );
    final afterTicket = await store.load();
    expect(afterTicket.session, isNull);
    expect(afterTicket.ticketProgress[1]?.correctAnswers, 1);
  });

  test(
    'completes an exam only once and safely ignores a duplicate retry',
    () async {
      final store = await makeStore();
      final deadline = firstDay.add(const Duration(minutes: 45));
      final exam = SerbiaSession(
        kind: 'exam',
        questionIds: ['rs-1', 'rs-2'],
        startedAt: firstDay,
        deadline: deadline,
        numericAnswers: ['80', null],
        answers: [
          null,
          [1, 2],
        ],
      );
      await store.saveSession(exam);
      final before = (await store.load()).session!;
      expect(before.deadline, deadline);
      expect(before.startedAt, firstDay);
      expect(before.numericAnswers, ['80', null]);
      expect(before.answers, [
        null,
        [1, 2],
      ]);

      final result = SerbiaExamResult(
        completedAt: firstDay.add(const Duration(minutes: 12)),
        passed: false,
        correctAnswers: 1,
        wrongAnswers: 1,
        earnedPoints: 2,
        maxPoints: 3,
        sessionId: 'exam-1',
      );
      final answers = {
        'rs-1': SerbiaCompletedAnswer(
          correct: true,
          selectedAnswers: const [],
          numericAnswer: '80',
        ),
        'rs-2': SerbiaCompletedAnswer(correct: false, selectedAnswers: [1, 2]),
      };
      await Future.wait([
        store.completeExam(result, answers),
        store.completeExam(result, answers),
      ]);
      final progress = await store.load();
      expect(progress.exams.single.earnedPoints, 2);
      expect(progress.exams.single.maxPoints, 3);
      expect(progress.exams.single.sessionId, 'exam-1');
      expect(progress.questions['rs-1']?.attemptsCount, 1);
      expect(progress.questions['rs-2']?.attemptsCount, 1);
      expect(progress.mistakes, {'rs-2'});
      expect(progress.session, isNull);
    },
  );

  test('reset keeps settings and does not reimport older progress', () async {
    final store = await makeStore(
      oldPreferences: {
        'favorites_ab': jsonEncode(['rs-1']),
      },
    );
    final prefs = await SharedPreferences.getInstance();
    await store.saveSettings(
      const SerbiaSettings().copyWith(
        soundEnabled: false,
        remindersEnabled: true,
        themeMode: 'dark',
      ),
    );
    await store.resetProgress();
    final nextLaunch = SerbiaProgressStore(prefs, now: () => firstDay);
    final progress = await nextLaunch.load();
    expect(progress.favorites, isEmpty);
    expect(progress.settings.soundEnabled, false);
    expect(progress.settings.remindersEnabled, true);
    expect(progress.settings.themeMode, 'dark');
    expect(prefs.getString('favorites_ab'), jsonEncode(['rs-1']));
  });

  test(
    'increments by calendar day and keeps record when current streak expires',
    () async {
      var today = firstDay;
      final store = await makeStore(now: () => today);
      Future<void> answer() =>
          store.recordAnswer('rs-1', correct: true, selectedAnswers: [0]);
      await answer();
      await answer();
      today = DateTime(2026, 12, 2, 9);
      await answer();
      expect((await store.load()).streak.current, 2);
      today = DateTime(2026, 12, 4, 9);
      expect((await store.load()).streak.current, 0);
      await answer();
      final streak = (await store.load()).streak;
      expect(streak.current, 1);
      expect(streak.longest, 2);
      expect(streak.activeDays, hasLength(3));
    },
  );
}
