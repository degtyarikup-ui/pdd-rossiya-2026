import 'package:pdd_app/data/services/remote_notifications_service.dart';
import 'package:pdd_app/data/services/onboarding_service.dart';
import 'package:pdd_app/presentation/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/navigation/route_observer.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/data/sources/questions_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/home/home_screen.dart';
import 'package:pdd_app/presentation/screens/statistics/statistics_screen.dart';
import 'package:pdd_app/presentation/widgets/continue_session_card.dart';
import 'package:pdd_app/presentation/widgets/progress_panel_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Bank extends QuestionsDataSource {
  @override
  Future<List<Question>> loadTickets(
    TicketCategory category, [
    String? lang,
  ]) async => List.generate(
    20,
    (i) => Question(
      id: 'q$i',
      question: 'Question $i',
      ticketNumber: 1,
      questionNumber: i + 1,
      answers: const [
        Answer(text: 'Yes', isCorrect: true),
        Answer(text: 'No', isCorrect: false),
      ],
    ),
  );
}

void main() {
  Future<ProgressDataSource> openHome(WidgetTester tester) async {
    await initAppDateFormatting();
    SharedPreferences.setMockInitialValues({
      'notification_prompt_shown': true,
      'app_settings': '{"languageCode":"ru"}',
      'question_progress_ab': '{"q0":{"isCorrect":false,"source":"training"}}',
    });
    final source = ProgressDataSource();
    await source.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          questionsDataSourceProvider.overrideWithValue(_Bank()),
          progressDataSourceProvider.overrideWithValue(source),
          currentUserProvider.overrideWithValue(null),
          isAuthenticatedProvider.overrideWithValue(false),
          topicsProvider.overrideWith((_) async => []),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          navigatorObservers: [appRouteObserver],
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return source;
  }

  testWidgets('a settings notice waits for a guarded route to finish', (
    tester,
  ) async {
    await openHome(tester);
    final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const PopScope(
          canPop: false,
          child: Scaffold(body: Text('guarded exam')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    RemoteNotificationsService.instance.runTap(
      const NoticeTap(NoticeAction.settings),
    );
    await tester.pumpAndSettle();
    expect(find.text('guarded exam'), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    final pace = find.text(appL10n.onboardingSetupPaceOnlyTitle);
    await tester.ensureVisible(pace);
    await tester.tap(pace);
    await tester.pumpAndSettle();
    await tester.tap(find.text(appL10n.onboardingPaceMinutes(30)));
    await tester.pumpAndSettle();
    expect(OnboardingService.instance.dailyGoalMinutes, 30);
    await OnboardingService.instance.init();
    expect(OnboardingService.instance.dailyGoalMinutes, 30);
    OnboardingService.instance.resetForTest();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'return from statistics refreshes progress, mistakes and resume',
    (tester) async {
      final source = await openHome(tester);
      expect(find.text(appL10n.statisticsCorrectOf(0, 20)), findsOneWidget);
      expect(find.widgetWithText(Badge, '1'), findsOneWidget);
      expect(find.byType(ContinueSessionCard), findsNothing);

      await tester.tap(find.byType(ProgressPanelCard));
      await tester.pumpAndSettle();
      expect(find.byType(StatisticsScreen), findsOneWidget);
      expect(find.text(appL10n.studyStatistics), findsOneWidget);

      // The route observer must reload saved state without manual invalidation.
      await source.saveAnswer(
        questionId: 'q0',
        isCorrect: true,
        selectedAnswerIndex: 0,
        category: TicketCategory.ab,
      );
      await source.saveUnfinishedSession(
        title: appL10n.ticketNumber(1),
        usageFeature: 'tickets',
        questionIds: List.generate(20, (i) => 'q$i'),
        index: 1,
        category: TicketCategory.ab,
      );
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text(appL10n.statisticsCorrectOf(1, 20)), findsOneWidget);
      expect(find.widgetWithText(Badge, '1'), findsNothing);
      expect(find.byType(ContinueSessionCard), findsOneWidget);
      expect(
        find.text(
          appL10n.continueSessionSubtitle(appL10n.ticketNumber(1), 2, 20),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
