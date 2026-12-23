import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/data/models/question_answer_source.dart';
import 'package:pdd_israel/data/models/streak.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProgressDataSource data;
  late DateTime today;
  const bCategory = TicketCategory.b;
  const c1Category = TicketCategory.c1;

  Future<void> answer({
    String id = 'same-question',
    TicketCategory category = bCategory,
    QuestionAnswerSource source = QuestionAnswerSource.training,
    bool correct = true,
    DateTime? at,
  }) => data.saveAnswer(
    questionId: id,
    category: category,
    isCorrect: correct,
    selectedAnswerIndex: correct ? 1 : 0,
    source: source,
    answeredAt: at,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    data = ProgressDataSource();
    await data.init();
    today = Streak.day(DateTime.now());
  });

  test(
    'counts every accepted attempt across modes, including rapid repeats',
    () async {
      final writes = [
        for (var n = 0; n < 20; n++) answer(correct: n.isEven),
        answer(source: QuestionAnswerSource.exam),
        answer(category: c1Category),
      ];
      expect(data.dailyAnswerCounts(bCategory), {today: 21});
      expect(data.dailyAnswerCounts(c1Category), {today: 1});
      await Future.wait(writes);
      await data.recordActivity();
      await (await SharedPreferences.getInstance()).reload();
      final restored = ProgressDataSource();
      await restored.init();
      expect(restored.dailyAnswerCounts(bCategory), {today: 21});
      expect(restored.dailyAnswerCounts(c1Category), {today: 1});
    },
  );

  test(
    'exam uses the local day of the answer, skipping duplicate and late logs',
    () async {
      final first = Streak.shiftDay(today, -3);
      final answerTime = DateTime(
        first.year,
        first.month,
        first.day,
        0,
        5,
      ).toUtc();
      Future<void> timedAnswer(DateTime at) =>
          answer(source: QuestionAnswerSource.exam, at: at);
      await timedAnswer(answerTime);
      await timedAnswer(answerTime);
      await timedAnswer(answerTime.add(const Duration(minutes: 1)));
      await answer();
      await timedAnswer(answerTime);
      final counts = data.dailyAnswerCounts(bCategory);
      expect(counts.keys, [
        first,
        Streak.shiftDay(today, -2),
        Streak.shiftDay(today, -1),
        today,
      ]);
      expect(counts.values, [2, 0, 0, 1]);
      expect(counts[Streak.shiftDay(today, -4)], isNull);
      await data.resetAllProgress();
      await timedAnswer(answerTime);
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
    },
  );

  test(
    'retains at most 30 local dates and rejects corrupted entries',
    () async {
      const key = 'daily_answers_v1:b:';
      final prefs = await SharedPreferences.getInstance();
      String date(int offset) =>
          Streak.shiftDay(today, offset).toIso8601String().split('T').first;
      Map<String, Object> value(int offset, Object count) => {
        'firstAt': Streak.shiftDay(today, offset).millisecondsSinceEpoch,
        'count': count,
      };
      await prefs.setString(
        key,
        jsonEncode({
          date(-30): value(-30, 100),
          date(-29): value(-29, 2),
          date(-6): value(-6, -1),
          date(-4): value(-4, '5'),
          'not-a-date': 42,
          date(1): value(1, 500),
        }),
      );
      await answer();
      final counts = data.dailyAnswerCounts(bCategory);
      expect(counts.length, 30);
      expect(counts.keys.first, Streak.shiftDay(today, -29));
      expect(counts.values.first, 2);
      expect(counts.values.last, 1);
      expect(counts.values.reduce((a, b) => a + b), 3);
      expect(
        (jsonDecode(prefs.getString(key)!) as Map).length,
        lessThanOrEqualTo(30),
      );
      await prefs.setString(key, 'invalid');
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
      await answer();
      expect(data.dailyAnswerCounts(bCategory), {today: 1});
    },
  );

  test(
    'a delayed remote reset keeps later local days and same-day work',
    () async {
      final oldDay = Streak.shiftDay(today, -3);
      final newerDay = Streak.shiftDay(today, -1);
      await answer(at: oldDay);
      await answer(at: newerDay.add(const Duration(hours: 6)));
      await answer();
      await data.importProgressSnapshot({
        'resetAt': newerDay.millisecondsSinceEpoch,
      });
      expect(data.dailyAnswerCounts(bCategory), {newerDay: 1, today: 1});
    },
  );

  test(
    'activity and imported answer snapshots do not fabricate a daily history',
    () async {
      await data.recordActivity();
      await data.importProgressSnapshot({
        'questionProgressB': {
          'old': {
            'answeredAt': today.toIso8601String(),
            'attemptsCount': 23,
            'isCorrect': true,
          },
        },
      });
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
      await answer();
      await answer(category: c1Category);
      final snapshot = data.exportProgressSnapshot();
      expect(snapshot['dailyAnswers']['b'], isNotEmpty);
      expect(snapshot['dailyAnswers']['c1'], isNotEmpty);
      await data.importProgressSnapshot(snapshot);
      expect(data.dailyAnswerCounts(bCategory), {today: 1});
      final remoteReset = DateTime.now().millisecondsSinceEpoch + 1000;
      await data.importProgressSnapshot({'resetAt': remoteReset});
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
      expect(data.dailyAnswerCounts(c1Category), isEmpty);
      await answer();
      await data.importProgressSnapshot({'resetAt': remoteReset});
      expect(data.dailyAnswerCounts(bCategory), {today: 1});
    },
  );

  test(
    'the provider follows account, category, refresh and reset without leaking guest data',
    () async {
      final container = ProviderContainer(
        overrides: [progressDataSourceProvider.overrideWithValue(data)],
      );
      addTearDown(container.dispose);
      addTearDown(container.pump);
      final auth = AuthService.instance;
      addTearDown(() => auth.setSessionForTesting());
      void signIn(String id) => auth.setSessionForTesting(
        user: UserProfile(
          id: id,
          name: 'Test',
          email: '',
          provider: AuthProviderType.google,
          createdAt: today,
        ),
      );

      final settings = container.read(appSettingsProvider.notifier);
      await settings.ready;
      final counts = container.listen(dailyAnswerCountsProvider, (_, _) {});
      addTearDown(counts.close);
      expect(counts.read(), isEmpty);
      await answer();
      container.read(appDataRefreshProvider.notifier).state++;
      expect(counts.read(), {today: 1});
      signIn('google_a');
      expect(counts.read(), isEmpty);
      await answer();
      await answer();
      await answer(category: c1Category);
      await settings.setTicketCategory(c1Category);
      expect(counts.read(), {today: 1});
      await settings.setTicketCategory(bCategory);
      expect(counts.read(), {today: 2});
      signIn('google_b');
      expect(counts.read(), isEmpty);
      await answer();
      final reset = data.resetAllProgress();
      signIn('google_a');
      await reset;
      await container.pump();
      expect(counts.read(), {today: 2});
      signIn('google_b');
      expect(counts.read(), isEmpty);
      auth.setSessionForTesting();
      expect(counts.read(), {today: 1});
      await data.resetAllProgress();
      await container.pump();
      expect(counts.read(), isEmpty);
    },
  );
  test(
    'reinstall, offline edits on a second phone and retries converge',
    () async {
      await answer();
      await answer(correct: false);
      await answer(category: c1Category);
      final phone = data.exportProgressSnapshot();
      await answer();
      final offlinePhone = data.exportProgressSnapshot();

      SharedPreferences.setMockInitialValues({});
      data = ProgressDataSource();
      await data.init();
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
      await data.importProgressSnapshot(phone);
      await data.importProgressSnapshot(phone);
      expect(data.dailyAnswerCounts(bCategory), {today: 2});
      expect(data.dailyAnswerCounts(c1Category), {today: 1});
      await answer();
      await answer(correct: false);
      final tablet = data.exportProgressSnapshot();
      await data.importProgressSnapshot(offlinePhone);
      await data.importProgressSnapshot(tablet);
      await data.importProgressSnapshot(phone);
      expect(data.dailyAnswerCounts(bCategory), {today: 5});
      expect(data.dailyAnswerCounts(c1Category), {today: 1});
      final combined = data.exportProgressSnapshot();
      await data.resetAllProgress();
      await answer();
      await data.importProgressSnapshot(combined);
      expect(data.dailyAnswerCounts(bCategory), {today: 1});
      expect(data.dailyAnswerCounts(c1Category), isEmpty);
    },
  );

  test(
    'existing account days migrate once and stay separate from other accounts and guest',
    () async {
      final auth = AuthService.instance;
      addTearDown(() => auth.setSessionForTesting());
      void login(String id) => auth.setSessionForTesting(
        user: UserProfile(
          id: id,
          name: 'User',
          email: '',
          provider: AuthProviderType.google,
          createdAt: today,
        ),
      );
      final yesterday = Streak.shiftDay(today, -1);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'daily_answers_v1:b:google_a',
        jsonEncode({
          yesterday.toIso8601String().split('T').first: {
            'count': 7,
            'firstAt': yesterday.millisecondsSinceEpoch,
          },
        }),
      );
      login('google_a');
      final old = data.exportProgressSnapshot();
      expect(jsonEncode(old['dailyAnswers']), isNot(contains('google_a')));
      await answer();
      await data.importProgressSnapshot(old);
      await data.importProgressSnapshot(old);
      expect(data.dailyAnswerCounts(bCategory), {yesterday: 7, today: 1});
      final cloud = data.exportProgressSnapshot();
      login('google_b');
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
      await data.resetAllProgress();
      expect(data.exportProgressSnapshot()['dailyAnswers']['b'], isEmpty);
      login('google_a');
      await data.importProgressSnapshot(cloud);
      expect(data.dailyAnswerCounts(bCategory), {yesterday: 7, today: 1});
      auth.setSessionForTesting();
      expect(data.dailyAnswerCounts(bCategory), isEmpty);
    },
  );
}
