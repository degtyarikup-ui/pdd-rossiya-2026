import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/games/question_quiz.dart';
import 'package:pdd_serbia/games/serbia_games.dart';
import 'package:pdd_serbia/l10n/gen/serbia_strings.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:pdd_serbia/ui/theme.dart';
import 'package:pdd_ui/question_content_layout.dart';
import 'package:pdd_ui/study_answer_option.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;
  setUpAll(() async => catalog = await SerbiaCatalog.load());

  Future<SerbiaController> controller() async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    await store.saveSettings(
      const SerbiaSettings(hapticsEnabled: false, soundEnabled: false),
    );
    await store.recordGameScore('roadSigns', score: 100, combo: 7);
    return SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
  }

  Future<void> pumpGame(WidgetTester tester, Widget game) async {
    tester.view.physicalSize = const Size(412, 865);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: SerbiaStrings.localizationsDelegates,
        supportedLocales: SerbiaStrings.supportedLocales,
        locale: const Locale('sr'),
        theme: serbiaTheme(Brightness.light),
        darkTheme: serbiaTheme(Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(body: game),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('the complete question bank enters the deck once, intact', () {
    final deck = buildSerbiaQuestionQuizDeck(catalog, random: Random(5));
    expect(deck, hasLength(1747));
    expect(deck.map((q) => q.id).toSet(), hasLength(1747));
    expect(deck.where((q) => q.imageAsset != null), hasLength(745));
    expect(
      deck.map((q) => q.id).toList(),
      isNot(catalog.questions.map((q) => q.id).toList()),
    );
    for (final question in deck) {
      expect(question, same(catalog.questionById[question.id]));
    }
  });

  testWidgets('opens Brzi kviz from the games hub with real Serbian options', (
    tester,
  ) async {
    final app = await controller();
    addTearDown(app.dispose);
    await pumpGame(tester, SerbiaGames(controller: app));
    expect(find.text('Brzi kviz'), findsOneWidget);
    expect(find.text('1747 pitanja'), findsOneWidget);
    final entry = find.byKey(const ValueKey('games-questionQuiz'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(SerbiaQuestionQuiz), findsOneWidget);
    final prompt = tester.widget<QuestionContentLayout>(
      find.byType(QuestionContentLayout),
    );
    final question =
        catalog.questionById[(prompt.key as ValueKey<String>).value]!;
    expect(find.text(question.question), findsOneWidget);
    expect(
      tester
          .widgetList<StudyAnswerOption>(find.byType(StudyAnswerOption))
          .map((option) => option.text),
      orderedEquals(question.answers.map((answer) => answer.text)),
    );
    expect(prompt.image == null, question.imageAsset == null);
  });

  testWidgets(
    'pauses deadlines and writes only the quiz record after one answer',
    (tester) async {
      final app = await controller();
      addTearDown(app.dispose);
      final deck = buildSerbiaQuestionQuizDeck(catalog, random: Random(11));
      var time = DateTime.utc(2026, 12, 3, 10);
      await pumpGame(
        tester,
        SerbiaQuestionQuiz(
          controller: app,
          random: Random(11),
          now: () => time,
        ),
      );
      final first = deck.first;
      final rightIndex = first.correctIndexes.single;
      final wrongIndex = rightIndex == 0 ? 1 : 0;
      final right = find.text(first.answers[rightIndex].text);
      final wrong = find.text(first.answers[wrongIndex].text);
      await tester.ensureVisible(right);
      await tester.tap(right);
      await tester.tap(wrong, warnIfMissed: false);
      await tester.pump();
      await tester.tap(find.byTooltip('Pauziraj'));
      await tester.pumpAndSettle();
      expect(find.text('Igra je pauzirana'), findsOneWidget);
      expect(find.text(first.question), findsNothing);
      time = time.add(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.widgetWithText(FilledButton, 'Nastavi'));
      await tester.pump();
      expect(find.text('1:00'), findsOneWidget);
      expect(find.text(first.question), findsOneWidget);

      tester.view.physicalSize = const Size(844, 390);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpAndSettle();
      final activeGame = tester.element(find.byType(SerbiaQuestionQuiz));
      expect(Theme.of(activeGame).brightness, Brightness.dark);
      expect(
        find.byKey(const ValueKey('question-wide-layout')),
        findsOneWidget,
      );
      expect(find.text(first.question), findsOneWidget);
      expect(tester.takeException(), isNull);

      time = time.add(const Duration(milliseconds: 750));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text(deck[1].question), findsOneWidget);
      time = time.add(const Duration(minutes: 1));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('Vreme je isteklo.'), findsOneWidget);
      final state = await app.store.load();
      expect(state.games[serbiaQuestionQuizRecord]?.bestScore, 12);
      expect(state.games[serbiaQuestionQuizRecord]?.bestCombo, 1);
      expect(state.games['roadSigns']?.bestScore, 100);
      expect(state.questions, isEmpty);
      expect(state.exams, isEmpty);
    },
  );
}
