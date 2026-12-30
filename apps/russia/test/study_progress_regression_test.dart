import 'package:pdd_app/data/models/study_readiness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/models/crossroads_priority_progress.dart';
import 'package:pdd_app/data/models/question_identity.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/result_share.dart';
import 'package:pdd_app/data/models/marathon_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('only full coverage reaches 100 percent', () {
    expect(
      [
        for (final correct in [798, 799, 800])
          studyReadinessPercent(correct, 800),
      ],
      [99, 99, 100],
    );
    expect(studyReadinessPercent(0, 0), 0);
  });
  for (final category in TicketCategory.values) {
    test(
      '${category.name}: 1/15 should not answer or favorite 9/15 after restart',
      () async {
        SharedPreferences.setMockInitialValues({});
        final before = ProgressDataSource();
        await before.init();
        for (final pair in QuestionIdentity.aliases[category]!.entries) {
          await before.saveAnswer(
            questionId: pair.value,
            isCorrect: false,
            selectedAnswerIndex: 0,
            category: category,
          );
          await before.toggleFavorite(pair.value, category);
          expect(await before.isQuestionAnswered(pair.key, category), false);
          expect(await before.isFavorite(pair.key, category), false);
        }
        final after = ProgressDataSource();
        await after.init();
        final data = after.exportProgressSnapshot();
        SharedPreferences.setMockInitialValues({});
        final destination = ProgressDataSource();
        await destination.init();
        await destination.importProgressSnapshot(data);
        await destination.importProgressSnapshot(data);
        for (final pair in QuestionIdentity.aliases[category]!.entries) {
          for (final source in [after, destination]) {
            expect(await source.isQuestionAnswered(pair.key, category), false);
            expect(await source.isFavorite(pair.key, category), false);
            expect(await source.isQuestionAnswered(pair.value, category), true);
            expect(await source.isFavorite(pair.value, category), true);
          }
        }
      },
    );
  }
  test(
    'drive: exported score should be restored on an empty second device',
    () async {
      SharedPreferences.setMockInitialValues({});
      final source = ProgressDataSource();
      await source.init();
      await source.saveDriveProgress(
        const CrossroadsPriorityProgress(bestScore: 1240),
      );
      final data = source.exportProgressSnapshot();
      expect(data['miniGames']['drive']['bestScore'], 1240);
      SharedPreferences.setMockInitialValues({});
      final destination = ProgressDataSource();
      await destination.init();
      await destination.importProgressSnapshot(data);
      expect(destination.getDriveProgress().bestScore, 1240);
    },
  );

  test('share card counts errors and skipped questions independently', () {
    final stats = studyShareStats(correct: 0, wrong: 2, total: 20);
    expect(stats.map((s) => s.value), ['0', '2', '18']);
    expect(stats.last.label, appL10n.statisticsUnanswered);
    expect(studyShareStats(correct: 19, wrong: 1, total: 20), hasLength(2));
  });

  test(
    'UTC activity and reset carry over to a second device without clearing game records',
    () async {
      SharedPreferences.setMockInitialValues({});
      final origin = ProgressDataSource();
      await origin.init();
      const category = TicketCategory.cd;
      await origin.saveAnswer(
        questionId: 'q',
        isCorrect: true,
        selectedAnswerIndex: 0,
        category: category,
      );
      await origin.saveExamResult(
        ticketNumber: 1,
        correctAnswers: 20,
        wrongAnswers: 0,
        passed: true,
        category: category,
      );
      await origin.toggleFavorite('q', category);
      expect(
        (await origin.getQuestionProgress('q', category))!['answeredAt'],
        endsWith('Z'),
      );
      expect(
        (await origin.getExamResults(category)).single['completedAt'],
        endsWith('Z'),
      );
      final old = origin.exportProgressSnapshot();
      await origin.resetAllProgress();
      final reset = origin.exportProgressSnapshot();
      SharedPreferences.setMockInitialValues({});
      final other = ProgressDataSource();
      await other.init();
      await other.importProgressSnapshot(old);
      await other.recordActivity();
      await other.saveDriveProgress(
        const CrossroadsPriorityProgress(bestScore: 1240),
      );
      await other.saveUnfinishedSession(
        title: 'test',
        questionIds: ['q', 'b'],
        index: 1,
        category: category,
        choices: {'q': 0},
      );
      for (final c in TicketCategory.values) {
        await other.saveMarathon(c, const MarathonProgress(answers: {'q': 0}));
      }
      expect(other.getAchievementStats().marathonBest, 1);
      expect((await other.loadStreak()).current, 1);
      await other.importProgressSnapshot(reset);
      await other.importProgressSnapshot(old);
      expect((await other.loadStreak()).current, 0);
      expect((await other.loadStreak()).longest, 0);
      expect(other.getAchievementStats().marathonBest, 0);
      expect(other.loadUnfinishedSession(category), isNull);
      expect(await other.getExamResults(category), isEmpty);
      expect(await other.getAllQuestionProgress(category), isEmpty);
      expect(await other.getFavoriteQuestionIds(category), isEmpty);
      expect(other.getDriveProgress().bestScore, 1240);
      for (final c in TicketCategory.values) {
        expect(other.loadMarathon(c), isNull);
      }
    },
  );
}
