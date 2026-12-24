import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/sound_effects_service.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/exam/exam_screen.dart';
import 'package:pdd_israel/presentation/screens/training/training_screen.dart';
import 'package:pdd_israel/presentation/widgets/question_answer_card.dart';
import 'package:pdd_israel/presentation/widgets/question_number_chip.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final questions = List.generate(
    CountryConfig.current.examRules.mainCount,
    (i) => <String, dynamic>{
      'id': 'test_$i',
      'question': 'Q $i',
      'answers': [
        for (var j = 0; j < 4; j++) {'text': 'A $j', 'correct': j == 1},
      ],
    },
  );

  Future<void> open(WidgetTester tester, Widget screen) async {
    SharedPreferences.setMockInitialValues({});
    final source = ProgressDataSource();
    await source.init();
    final sound = SoundEffectsService.instance;
    final previous = sound.isEnabled;
    addTearDown(() => sound.setEnabled(previous));
    await source.saveAppSettings(
      (await source.loadAppSettings()).copyWith(soundEffectsEnabled: false),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [progressDataSourceProvider.overrideWithValue(source)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('he'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final cards = find.byType(QuestionAnswerCard);
  Iterable<AnswerMark> marks(WidgetTester tester) =>
      tester.widgetList<QuestionAnswerCard>(cards).map((card) => card.mark);

  for (final choice in [0, 1]) {
    testWidgets('exam selection $choice never reveals the solution', (
      tester,
    ) async {
      await open(tester, ExamScreen(allQuestions: questions));
      await tester.tap(cards.at(choice));
      await tester.pump();
      final expected = [
        for (var i = 0; i < 4; i++)
          i == choice ? AnswerMark.selected : AnswerMark.muted,
      ];
      expect(marks(tester), expected);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(QuestionNumberChip).first);
      await tester.pumpAndSettle();
      expect(marks(tester), expected);
      for (final icon in [Icons.check_rounded, Icons.close_rounded]) {
        expect(
          find.descendant(of: cards, matching: find.byIcon(icon)),
          findsNothing,
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('practice distinguishes the mistake and the correct answer', (
    tester,
  ) async {
    await open(tester, TrainingScreen(questions: questions, title: 'Test'));
    await tester.tap(cards.first);
    await tester.pumpAndSettle();
    expect(marks(tester), [
      AnswerMark.incorrect,
      AnswerMark.correct,
      AnswerMark.muted,
      AnswerMark.muted,
    ]);
    expect(
      find.descendant(
        of: cards.first,
        matching: find.byIcon(Icons.close_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: cards.at(1),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });
}
