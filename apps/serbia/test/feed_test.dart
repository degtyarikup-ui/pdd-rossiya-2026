import 'dart:convert';
import 'dart:math';
import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/feed.dart';
import 'package:pdd_serbia/l10n/gen/serbia_strings.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:pdd_serbia/ui/feed.dart';
import 'package:pdd_serbia/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;
  setUpAll(() async => catalog = await SerbiaCatalog.load());

  Future<SerbiaController> controllerWithStoredOrder() async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    await store.saveFeed(
      jsonEncode({
        'ids': catalog.questions
            .take(3)
            .map((question) => question.id)
            .toList(),
      }),
      resetRevision: store.resetRevision,
    );
    return SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
  }

  test(
    'retains the current card and separates active responses from practice priorities',
    () {
      final questions = catalog.questions.take(4).toList();
      final deck = SerbiaFeedDeck.restore(
        questions: questions,
        training: {},
        random: Random(4),
      );
      final missed = deck.current;
      final wrongIndex = missed.answers.indexWhere((answer) => !answer.correct);
      expect(
        deck.record(
          SerbiaAnswerSelection(indexes: [wrongIndex]),
          at: DateTime.utc(2026),
        ),
        isTrue,
      );
      expect(deck.record(null, at: DateTime.utc(2026)), isFalse);

      deck.index = 1;
      final second = deck.current;
      final restored = SerbiaFeedDeck.restore(
        questions: questions,
        training: {},
        random: Random(9),
        stored: deck.encode(),
      );
      expect(restored.current.id, second.id);
      expect(restored.responseFor(missed.id)?.selection?.indexes, {wrongIndex});
      restored.reshuffle({}, Random(3));
      expect(
        restored.cards.map((question) => question.id).toSet(),
        hasLength(4),
      );
      expect(restored.current.id, missed.id);
      expect(restored.responseFor(missed.id), isNull);
    },
  );

  testWidgets(
    'reads one card, answers inline, saves a favorite and pages vertically',
    (tester) async {
      final controller = await controllerWithStoredOrder();
      addTearDown(controller.dispose);
      _phoneSize(tester);
      final sem = tester.ensureSemantics();
      await tester.pumpWidget(_app(controller, accessible: true));
      await tester.pumpAndSettle();

      final first = catalog.questions.first;
      expect(find.bySemanticsLabel(first.question), findsOneWidget);
      expect(find.byTooltip('Pauziraj tajmer'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Uvećaj sliku'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byTooltip('Zatvori'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sačuvaj pitanje'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ukloni iz omiljenog'), findsOneWidget);

      final correctText = first.answers[first.correctIndexes.single].text;
      final accessibleChoice = find.bySemanticsLabel(correctText);
      expect(
        tester
            .getSemantics(accessibleChoice)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      final choice = find.text(correctText);
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      expect(find.text('Tačno'), findsOneWidget);
      expect(find.bySemanticsLabel('Tačno'), findsOneWidget);
      await tester.pump(const Duration(seconds: 20));
      expect(find.text(first.question), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(0, -580));
      await tester.pumpAndSettle();
      final second = catalog.questions[1];
      expect(find.text(second.question), findsOneWidget);
      final state = await controller.store.load();
      expect(state.favorites, contains(first.id));
      expect(state.questions, isEmpty);
      expect(state.streak.current, 0);
      final savedFeed = jsonDecode(state.feedState!) as Map<String, dynamic>;
      expect(savedFeed['current'], second.id);
      expect(savedFeed['responses'], contains(first.id));
      sem.dispose();
    },
  );

  test(
    'the allowance counts distinct cards and renews on the next local date',
    () async {
      var now = DateTime(2026, 12, 3, 23, 55);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SerbiaProgressStore(prefs, now: () => now);
      for (var index = 0; index < SerbiaProgressStore.freeFeedCards; index++) {
        expect(store.canViewFeedCard('q$index'), isTrue);
        await store.markFeedCardViewed('q$index');
        await store.markFeedCardViewed('q$index');
      }
      await store.resetProgress();
      final reopened = SerbiaProgressStore(prefs, now: () => now);
      expect(reopened.canViewFeedCard('q0'), isTrue);
      expect(reopened.canViewFeedCard('q5'), isFalse);
      now = DateTime(2026, 12, 4);
      expect(reopened.canViewFeedCard('q5'), isTrue);
    },
  );

  testWidgets(
    'the sixth free card opens Premium without revealing or answering the question',
    (tester) async {
      final controller = await controllerWithStoredOrder();
      addTearDown(controller.dispose);
      for (var index = 0; index < 4; index++) {
        await controller.store.markFeedCardViewed('earlier$index');
      }
      _phoneSize(tester);
      await tester.pumpWidget(_app(controller, accessible: true));
      await tester.pumpAndSettle();
      expect(find.text(catalog.questions.first.question), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(0, -580));
      await tester.pumpAndSettle();
      expect(find.text(catalog.questions[1].question), findsNothing);
      final open = find.text('Pogledaj Premium').hitTestable();
      expect(open, findsOneWidget);
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Izaberi pretplatu'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(0, 580));
      await tester.pumpAndSettle();
      expect(find.text(catalog.questions.first.question), findsOneWidget);
    },
  );

  testWidgets('fits large text on a compact phone and constrains wide cards', (
    tester,
  ) async {
    final controller = await controllerWithStoredOrder();
    addTearDown(controller.dispose);
    _phoneSize(tester);
    tester.view.physicalSize = const Size(320, 540);
    await tester.pumpWidget(_app(controller, accessible: true, textScale: 1.8));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1050, 620);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(PageView)).width, 480);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stops countdown on an inactive tab and resets the open feed', (
    tester,
  ) async {
    final controller = await controllerWithStoredOrder();
    addTearDown(controller.dispose);
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    _phoneSize(tester);
    await tester.pumpWidget(_app(controller, active: active));
    await tester.pump(const Duration(milliseconds: 100));

    active.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Vreme je isteklo.'), findsNothing);

    active.value = true;
    await tester.pump();
    await tester.pump(const Duration(seconds: 17));
    await tester.pump();
    expect(find.text('Vreme je isteklo.'), findsOneWidget);
    final previouslyStored = (await controller.store.load()).feedState!;
    final previousRevision = controller.store.resetRevision;

    await controller.store.resetProgress();
    await controller.refresh();
    await controller.store.saveFeed(
      previouslyStored,
      resetRevision: previousRevision,
    );
    await tester.pump();
    expect(find.text('Vreme je isteklo.'), findsNothing);
    expect((await controller.store.load()).feedState, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Widget _app(
  SerbiaController controller, {
  bool accessible = false,
  ValueNotifier<bool>? active,
  double textScale = 1,
}) {
  return MaterialApp(
    locale: const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
    supportedLocales: const [
      Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
    ],
    localizationsDelegates: SerbiaStrings.localizationsDelegates,
    theme: serbiaTheme(Brightness.light),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          accessibleNavigation: accessible,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: active == null
              ? SerbiaFeed(controller: controller)
              : ValueListenableBuilder(
                  valueListenable: active,
                  builder: (_, isActive, _) =>
                      SerbiaFeed(controller: controller, active: isActive),
                ),
        ),
      ),
    ),
  );
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 865);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
