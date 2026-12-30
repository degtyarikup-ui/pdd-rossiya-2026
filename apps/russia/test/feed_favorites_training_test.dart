import 'package:pdd_app/data/services/usage_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/repositories/feed_repository.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/data/sources/questions_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/favorites/favorites_screen.dart';
import 'package:pdd_app/presentation/screens/training/training_screen.dart';
import 'package:pdd_app/presentation/widgets/continue_session_card.dart';
import 'package:pdd_app/presentation/widgets/question_next_bottom_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/achievement_awards.dart';

class _Bank extends QuestionsDataSource {
  @override
  Future<List<Question>> loadTickets(
    TicketCategory category, [
    String? lang,
  ]) async => [
    for (int n = 1; n <= 2; n++)
      Question(
        id: 'q$n',
        question: 'Test $n',
        ticketNumber: 1,
        questionNumber: n,
        answers: const [
          Answer(text: 'Yes', isCorrect: true),
          Answer(text: 'No', isCorrect: false),
        ],
      ),
  ];

  @override
  Future<List<Map<String, dynamic>>> loadSignsFeedManifest([
    String? lang,
  ]) async => [
    {
      'id': 'sign_1_1_catalog2026',
      'number': '1.1',
      'image': '03b0085e9ae96b6c86050ae0f2cb9031.svg',
      'answers': ['A', 'B'],
      'correctAnswerIndex': 0,
    },
  ];
}

class _SilentTts extends Fake implements TtsService {
  @override
  ValueNotifier<NarrationStatus> get status =>
      ValueNotifier(NarrationStatus.idle);
  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bank = _Bank();
  late ProgressDataSource data;
  setUp(() async {
    updateAppLocale(const Locale('ru'));
    SharedPreferences.setMockInitialValues({});
    data = ProgressDataSource();
    await data.init();
  });
  Widget wrap(Widget page) => ProviderScope(
    key: UniqueKey(),
    overrides: [
      noAchievementAwards,
      progressDataSourceProvider.overrideWithValue(data),
      questionsDataSourceProvider.overrideWithValue(bank),
      ttsServiceProvider.overrideWithValue(_SilentTts()),
    ],
    child: MaterialApp(
      locale: const Locale('ru'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: page,
    ),
  );
  test(
    'feed: previously displayed question #1 must not renumber question #2',
    () async {
      for (final (lang, expected) in [
        ('ru', 'Билет 1 · Вопрос 2'),
        ('en', 'Ticket 1 · Question 2'),
        ('kk', '1-билет · 2-сұрақ'),
      ]) {
        final items = await FeedRepository(bank, data).generateFeedItems(
          category: TicketCategory.ab,
          excludeQuestionIds: {'q1'},
          lang: lang,
        );
        final q2 = items.singleWhere((item) => item.rawQuestionId == 'q2');
        expect(q2.badgeText, expected);
      }
    },
  );

  testWidgets(
    'feed: sign added to favorites should be available for practice',
    (tester) async {
      final items = await FeedRepository(
        bank,
        data,
      ).generateFeedItems(category: TicketCategory.ab);
      final id = items
          .singleWhere((item) => item.signNumber != null)
          .rawQuestionId!;
      await data.toggleFavorite(id, TicketCategory.ab);
      expect(await data.isFavorite(id, TicketCategory.ab), true);
      await tester.pumpWidget(wrap(const FavoritesScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text(appL10n.practiceAllFavorites));
      await tester.pumpAndSettle();
      final started = tester.widget<TrainingScreen>(
        find.byType(TrainingScreen),
      );
      expect(started.questions.map((q) => q['id']), [id]);
      await tester.tap(find.byType(QuestionFavoriteButton));
      await tester.pumpAndSettle();
      expect(await data.isFavorite(id, TicketCategory.ab), false);
      await tester.tap(find.text('B').hitTestable());
      await tester.pumpAndSettle();
      expect(await data.getAllQuestionProgress(TicketCategory.ab), isEmpty);
    },
  );

  testWidgets('unknown favorites do not open an empty training screen', (
    tester,
  ) async {
    await data.toggleFavorite('sign_missing', TicketCategory.ab);
    await tester.pumpWidget(wrap(const FavoritesScreen()));
    await tester.pumpAndSettle();
    expect(find.text(appL10n.practiceAllFavorites), findsNothing);
  });

  testWidgets(
    'training: continuing 2/2 should retain the previous choice and allow finish',
    (tester) async {
      final bankData = await bank.loadTickets(TicketCategory.ab);
      await tester.pumpWidget(
        wrap(
          TrainingScreen(
            questions: bankData.map((q) => q.toMap()).toList(),
            title: 'Билет 1',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text(appL10n.nextQuestion));
      await tester.pumpAndSettle();
      final scope = ProviderScope.containerOf(
        tester.element(find.byType(TrainingScreen)),
        listen: false,
      );
      scope.invalidate(unfinishedSessionProvider);
      final saved = await scope.read(unfinishedSessionProvider.future);
      expect(saved!['index'], 1);
      await tester.pumpWidget(
        wrap(Scaffold(body: ContinueSessionCard(session: saved))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(appL10n.continueSession));
      await tester.pumpAndSettle();
      expect(find.text('Test 2'), findsOneWidget);
      await tester.tap(find.text('Yes').hitTestable());
      await tester.pumpAndSettle();
      expect(
        await data.getAllQuestionProgress(TicketCategory.ab),
        hasLength(2),
      );
      expect(
        (await data.getQuestionProgress(
          'q1',
          TicketCategory.ab,
        ))!['attemptsCount'],
        1,
      );
      expect(data.exportProgressSnapshot()['ticketProgressAb'], isEmpty);
      expect(find.text(appL10n.finishButton), findsOneWidget);
    },
  );
  testWidgets('Complete a whole ticket and inspect the exported snapshot', (
    tester,
  ) async {
    final sample = [
      for (var n = 1; n <= 20; n++)
        Question(
          id: 't$n',
          question: 'Check $n',
          ticketNumber: 1,
          questionNumber: n,
          answers: const [
            Answer(text: 'Yes', isCorrect: true),
            Answer(text: 'No', isCorrect: false),
          ],
        ),
    ];
    await tester.pumpWidget(
      wrap(
        TrainingScreen(
          questions: sample.map((q) => q.toMap()).toList(),
          title: 'Билет 1',
          usageFeature: UsageFeature.tickets,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var n = 1; n <= 20; n++) {
      expect(find.text('Check $n').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Yes').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .text(n == 20 ? appL10n.finishButton : appL10n.nextQuestion)
            .hitTestable(),
      );
      await tester.pumpAndSettle();
    }
    final s = data.exportProgressSnapshot();
    expect(s['questionProgressAb'], hasLength(20));
    final ticket = s['ticketProgressAb']['1'];
    expect(ticket['totalAnswered'], 20);
    expect(ticket['correctAnswers'], 20);
    expect(DateTime.parse(ticket['answeredAt'] as String).isUtc, true);
    expect(s['ticketProgressCd'], isEmpty);
  });
}
