import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:pdd_israel/data/models/achievement.dart';
import 'package:pdd_israel/data/models/marathon_progress.dart';
import 'package:pdd_israel/data/models/progress_snapshot.dart';
import 'package:pdd_israel/data/services/achievement_award_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/progress_sync_service.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/presentation/screens/statistics/study_statistics.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final auth = AuthService.instance;
  void login(String id) => auth.setSessionForTesting(
    user: UserProfile(
      id: id,
      name: 'Test',
      email: '',
      provider: AuthProviderType.google,
      createdAt: DateTime.now(),
    ),
    token: 'fixture-$id',
    expiresAt: DateTime.now().add(const Duration(days: 1)),
  );
  tearDown(() => auth.setSessionForTesting());

  test(
    'six Israeli categories retain separate daily counts across devices',
    () async {
      SharedPreferences.setMockInitialValues({});
      final first = ProgressDataSource();
      await first.init();
      for (final category in TicketCategory.values) {
        for (var attempt = 0; attempt <= category.index; attempt++) {
          await first.saveAnswer(
            category: category,
            questionId: category.name,
            isCorrect: true,
            selectedAnswerIndex: 0,
          );
        }
      }
      login('google_a');
      await first.claimGuestAnswers('google_a');
      final cloud = first.exportProgressSnapshot();
      SharedPreferences.setMockInitialValues({});
      final other = ProgressDataSource();
      await other.init();
      await other.importProgressSnapshot(cloud);
      await other.importProgressSnapshot(cloud);
      for (final category in TicketCategory.values) {
        expect((await other.getAllQuestionProgress(category)).keys, [
          category.name,
        ]);
        expect(
          other.dailyAnswerCounts(category).values.reduce((a, b) => a + b),
          category.index + 1,
        );
      }
      login('google_b');
      await other.claimGuestAnswers('google_b');
      for (final category in TicketCategory.values) {
        expect(await other.getAllQuestionProgress(category), isEmpty);
        expect(other.dailyAnswerCounts(category), isEmpty);
      }
    },
  );

  test(
    'build 12 acknowledgement without daily counters resolves ambiguous migration',
    () async {
      final legacy = {
        'question_progress_ab': jsonEncode({
          'old': {'isCorrect': false},
        }),
      };
      SharedPreferences.setMockInitialValues(legacy);
      final data = ProgressDataSource();
      await data.init();
      final snapshot = data.exportProgressSnapshot()..remove('dailyAnswers');
      Object? canonical(Object? value) {
        if (value is Map) {
          final keys = value.keys.cast<String>().toList()..sort();
          return {for (final key in keys) key: canonical(value[key])};
        }
        return value is List ? value.map(canonical).toList() : value;
      }

      final hash = sha256
          .convert(utf8.encode(jsonEncode(canonical(snapshot))))
          .toString();
      SharedPreferences.setMockInitialValues({
        ...legacy,
        'auth_user_profile': jsonEncode({'id': 'google_b'}),
        'progress_sync_outbox_v1:google_a': jsonEncode({
          'version': 1,
          'revision': 2,
          'acknowledgedRevision': 2,
          'acknowledgedHash': hash,
        }),
      });
      final migrated = ProgressDataSource();
      await migrated.init();
      login('google_b');
      expect(await migrated.getAllQuestionProgress(TicketCategory.b), isEmpty);
      login('google_a');
      expect((await migrated.getAllQuestionProgress(TicketCategory.b)).keys, [
        'old',
      ]);
      expect(migrated.dailyAnswerCounts(TicketCategory.b), isEmpty);
    },
  );

  test(
    'legacy progress stays with its owner, new guest answers go to the first login only',
    () async {
      const bCategory = TicketCategory.b;
      SharedPreferences.setMockInitialValues({
        'auth_user_profile': jsonEncode({'id': 'google_a'}),
        'question_progress_ab': jsonEncode({
          'old': {'isCorrect': false},
        }),
        'favorites_ab': jsonEncode(['old']),
        'streak_longest': 8,
      });
      final data = ProgressDataSource();
      await data.init();
      expect(await data.getAllQuestionProgress(bCategory), isEmpty);
      await data.saveAnswer(
        category: bCategory,
        questionId: 'guest',
        isCorrect: true,
        selectedAnswerIndex: 0,
      );
      login('google_b');
      await data.claimGuestAnswers('google_b');
      expect((await data.getAllQuestionProgress(bCategory)).keys, ['guest']);
      expect(await data.getFavoriteQuestionIds(bCategory), isEmpty);
      auth.setSessionForTesting();
      expect(await data.getAllQuestionProgress(bCategory), isEmpty);
      login('google_a');
      await data.claimGuestAnswers('google_a');
      expect((await data.getAllQuestionProgress(bCategory)).keys, ['old']);
      expect(await data.getFavoriteQuestionIds(bCategory), ['old']);
      expect((await data.loadStreak()).longest, 8);
      await data.resetAllProgress();
      login('google_b');
      final restart = ProgressDataSource();
      await restart.init();
      expect((await restart.getAllQuestionProgress(bCategory)).keys, ['guest']);
    },
  );

  test(
    'conflicting legacy owner hints never broadcast the shared store',
    () async {
      final old = jsonEncode({
        'old': {'isCorrect': false},
      });
      SharedPreferences.setMockInitialValues({
        'progress_sync_outbox_v1:google_a': '{}',
        'progress_sync_outbox_v1:google_b': '{}',
        'question_progress_ab': old,
      });
      final data = ProgressDataSource();
      await data.init();
      for (final id in ['google_a', 'google_b']) {
        login(id);
        await data.claimGuestAnswers(id);
        expect(await data.getAllQuestionProgress(TicketCategory.b), isEmpty);
      }
      expect(
        (await SharedPreferences.getInstance()).getString(
          'question_progress_ab',
        ),
        old,
      );
    },
  );
  test(
    'guest joins both question banks, streak, records and local lessons once',
    () async {
      const bCategory = TicketCategory.b, c1Category = TicketCategory.c1;
      SharedPreferences.setMockInitialValues({});
      final data = ProgressDataSource();
      await data.init();
      login('google_a');
      await data.saveAnswer(
        questionId: 'repeat',
        category: bCategory,
        isCorrect: false,
        selectedAnswerIndex: 1,
      );
      await data.toggleFavorite('previous', bCategory);
      await data.recordSignViewed('1.1');
      await data.recordActivity();
      auth.setSessionForTesting();
      await data.saveAnswer(
        questionId: 'repeat',
        category: bCategory,
        isCorrect: true,
        selectedAnswerIndex: 0,
      );
      await data.saveAnswer(
        questionId: 'other',
        category: c1Category,
        isCorrect: false,
        selectedAnswerIndex: 1,
      );
      await data.saveTicketProgress(
        ticketNumber: 2,
        correctAnswers: 1,
        totalAnswered: 2,
        category: c1Category,
      );
      await data.toggleFavorite('other', c1Category);
      await data.saveExamResult(
        ticketNumber: 2,
        correctAnswers: 25,
        wrongAnswers: 5,
        passed: false,
        category: c1Category,
      );
      await data.saveMarathon(
        c1Category,
        const MarathonProgress(answers: {'other': 1}),
      );
      await data.saveUnfinishedSession(
        title: 'test',
        questionIds: ['other'],
        index: 0,
        category: c1Category,
      );
      await data.recordSignViewed('1.2');
      final awards = AchievementAwardService(scope: 'c1', load: () async => []);
      await awards.acknowledge(AchievementId.streak, 1);
      login('google_a');
      await data.claimGuestAnswers('google_a');
      await data.claimGuestAnswers('google_a');
      final record = await data.getQuestionProgress('repeat', bCategory);
      expect(record?['isCorrect'], true);
      expect(record?['attemptsCount'], 2);
      expect(record?['wrongAttempts'], 1);
      expect(data.dailyAnswerCounts(bCategory).values.single, 2);
      expect(data.dailyAnswerCounts(c1Category).values.single, 1);
      expect(await data.getTicketCorrectAnswers(2, c1Category), 1);
      expect(await data.isFavorite('previous', bCategory), true);
      expect(await data.isFavorite('other', c1Category), true);
      expect(await data.getExamResults(c1Category), hasLength(1));
      expect(data.loadMarathon(c1Category)?.answers, {'other': 1});
      expect(data.loadUnfinishedSession(c1Category)?['title'], 'test');
      expect(data.getAchievementStats().signsViewed, {'1.1', '1.2'});
      expect(
        (await AchievementAwardService(
          scope: 'c1',
          load: () async => [],
        ).receipts())['streak'],
        1,
      );
      login('google_b');
      await data.claimGuestAnswers('google_b');
      expect(await data.getAllQuestionProgress(c1Category), isEmpty);
      expect(await data.getExamResults(c1Category), isEmpty);
      expect(await data.getTicketCorrectAnswers(2, c1Category), isNull);
      expect(data.loadUnfinishedSession(c1Category), isNull);
      expect(data.loadMarathon(c1Category), isNull);
      expect(data.getAchievementStats().signsViewed, isEmpty);
      expect((await data.loadStreak()).current, 0);
      expect(
        await AchievementAwardService(
          scope: 'c1',
          load: () async => [],
        ).receipts(),
        isEmpty,
      );
    },
  );

  test(
    'an activity started as a guest joins yesterday’s streak even in the same frame',
    () async {
      SharedPreferences.setMockInitialValues({});
      final data = ProgressDataSource();
      await data.init();
      login('google_a');
      final now = DateTime.now();
      await data.recordActivity(
        date: DateTime(now.year, now.month, now.day - 1),
      );
      auth.setSessionForTesting();
      final activity = data.recordActivity(date: now);
      login('google_a');
      await data.claimGuestAnswers('google_a');
      await activity;
      expect((await data.loadStreak()).current, 2);
      expect(
        (await data.loadStreak(now: now.add(const Duration(days: 4)))).longest,
        2,
      );
      auth.setSessionForTesting();
      expect((await data.loadStreak()).longest, 0);
    },
  );

  test(
    'Two separate mock accounts on one install with a real sign-out',
    () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      PackageInfo.setMockInitialValues(
        appName: 'Test',
        packageName: 'example.test',
        version: '1',
        buildNumber: '1',
        buildSignature: '',
      );

      final cloud = <String, dynamic>{};
      final requests = <String, List<dynamic>>{};
      final data = ProgressDataSource();
      await data.init();
      final sync = ProgressSyncService.forTesting(auth: auth);
      const bCategory = TicketCategory.b;

      final prefs = await SharedPreferences.getInstance();
      Future<void> wait(String id, int count) async {
        for (int i = 0; i < 500; i++) {
          final queue = jsonDecode(
            prefs.getString('progress_sync_outbox_v1:$id') ?? '{}',
          );
          if ((requests[id]?.length ?? 0) >= count &&
              queue['revision'] != null &&
              queue['revision'] == queue['acknowledgedRevision']) {
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        fail('No acknowledged upload for $id');
      }

      final c = ProviderContainer(
        overrides: [progressDataSourceProvider.overrideWithValue(data)],
      );
      await c.read(appSettingsProvider.notifier).ready;
      final ticket = (await c.read(ticketsProvider.future)).first;
      final qs = ticket['questions'] as List;
      expect(qs.length, 30);
      Future<void> answer(int n, bool correct) => data.saveAnswer(
        category: bCategory,
        questionId: qs[n].id,
        isCorrect: correct,
        selectedAnswerIndex: correct ? 0 : 1,
      );
      Future<void> check(
        String step,
        int count,
        int correct,
        int wrong,
        int today,
      ) async {
        await c.pump();
        final s = await c.read(studyStatisticsProvider.future);
        final mistakes = await c.read(wrongQuestionIdsProvider.future);
        final stats = await c.read(statsProvider.future);
        final t = s.tickets.first;
        final coverage = s.topics
            .where((topic) => topic.answered > 0)
            .map((topic) => [topic.name, topic.answered])
            .toList();
        final days = data
            .dailyAnswerCounts(bCategory)
            .values
            .fold<int>(0, (a, b) => a + b);
        expect(
          await data.getTicketCorrectAnswers(1, bCategory),
          step.startsWith('A') ? 1 : isNull,
          reason: step,
        );
        expect(t.results.whereType<bool>().length, count);
        expect(t.correct, correct);
        expect(coverage, count == 0 ? isEmpty : isNotEmpty, reason: step);
        expect(mistakes.length, wrong);
        expect(stats['wrongQuestions'], wrong);
        expect(days, today);
      }

      await http.runWithClient(
        () async {
          login('google_a');
          sync.init(data);
          await answer(0, true);
          await answer(1, false);
          await data.saveTicketProgress(
            ticketNumber: 1,
            correctAnswers: 1,
            totalAnswered: 2,
            category: bCategory,
          );
          await sync.syncWithServer();
          await wait('google_a', 1);
          await check('A', 2, 1, 1, 2);
          await auth.signOut();
          expect(auth.currentUser, isNull);
          await check('after logout', 0, 0, 0, 0);
          expect(cloud.containsKey('google_b'), isFalse);
          login('google_b');
          await wait('google_b', 1);
          await check('B fresh', 0, 0, 0, 0);
          final sent = requests['google_b']!.first;
          expect(sent['questionProgressB'], isEmpty);
          expect(sent['ticketProgressB'], isEmpty);
          expect(cloud['google_b']['questionProgressB'], isEmpty);
          await answer(1, true);
          await answer(2, true);
          await sync.syncWithServer();
          await wait('google_b', 2);
          await check('B answered independently', 2, 2, 0, 2);
          await auth.signOut();
          login('google_a');
          await wait('google_a', 2);
          await check('A again', 2, 1, 1, 2);
          expect(
            cloud['google_a']['questionProgressB'][qs[1].id]['isCorrect'],
            isFalse,
          );
        },
        () => MockClient((request) async {
          if (request.url.path != '/api/user/progress/sync') {
            return http.Response('{"ok":true}', 200);
          }
          final b = jsonDecode(request.body);
          final String user = b['userId'];
          final incoming = b['progress'];
          (requests[user] ??= []).add(incoming);
          cloud[user] = mergeProgressSnapshots(
            cloud[user] ?? <String, dynamic>{},
            incoming,
          );
          return http.Response(
            jsonEncode({'ok': true, 'progress': cloud[user]}),
            200,
          );
        }),
      );
      sync.dispose();
      c.dispose();

      // Recreate the old single-store installation with the exact saved
      // snapshot of A and both real acknowledgement hashes. Recover offline.
      auth.setSessionForTesting();
      const oldPrefix = 'profile:user:google_a:';
      final upgraded = <String, Object>{
        for (final key in prefs.getKeys())
          if (key.startsWith(oldPrefix))
            key.substring(oldPrefix.length): prefs.get(key)!
          else if (key.startsWith('progress_sync_outbox_v1:') ||
              key.startsWith('daily_answers_'))
            key: prefs.get(key)!,
      };
      SharedPreferences.setMockInitialValues(upgraded);
      final migrated = ProgressDataSource();
      await migrated.init();
      login('google_b');
      expect(await migrated.getAllQuestionProgress(bCategory), isEmpty);
      login('google_a');
      expect(await migrated.getAllQuestionProgress(bCategory), hasLength(2));
      expect(await migrated.getTicketCorrectAnswers(1, bCategory), 1);
    },
  );
}
