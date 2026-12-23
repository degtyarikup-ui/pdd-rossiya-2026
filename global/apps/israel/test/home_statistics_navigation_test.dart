import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/navigation/route_observer.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/models/question.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/data/sources/questions_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/home/home_screen.dart';
import 'package:pdd_israel/presentation/screens/statistics/statistics_screen.dart';
import 'package:pdd_israel/presentation/widgets/continue_session_card.dart';
import 'package:pdd_israel/presentation/widgets/progress_panel_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Bank extends QuestionsDataSource {
  @override
  Future<List<Question>> loadTickets(
    TicketCategory category, [
    String? lang,
  ]) async => List.generate(
    30,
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
  testWidgets(
    'return from statistics refreshes progress, mistakes and resume',
    (tester) async {
      await initAppDateFormatting();
      updateAppLocale(const Locale('ru'));
      SharedPreferences.setMockInitialValues({
        'notification_prompt_shown': true,
        'app_settings': '{"languageCode":"ru"}',
        'question_progress_ab':
            '{"q0":{"isCorrect":false,"source":"training"}}',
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
      expect(find.text(appL10n.statisticsCorrectOf(0, 30)), findsOneWidget);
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
        category: TicketCategory.b,
      );
      await source.saveUnfinishedSession(
        title: appL10n.ticketNumber(1),
        usageFeature: 'tickets',
        questionIds: List.generate(30, (i) => 'q$i'),
        index: 1,
        category: TicketCategory.b,
      );
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text(appL10n.statisticsCorrectOf(1, 30)), findsOneWidget);
      expect(find.widgetWithText(Badge, '1'), findsNothing);
      expect(find.byType(ContinueSessionCard), findsOneWidget);
      expect(
        find.text(
          appL10n.continueSessionSubtitle(appL10n.ticketNumber(1), 2, 30),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
