import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgAssetLoader, vg;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/games/engine.dart';
import 'package:pdd_serbia/games/round.dart';
import 'package:pdd_serbia/games/serbia_games.dart';
import 'package:pdd_serbia/games/swipe_card_view.dart';
import 'package:pdd_serbia/l10n/gen/serbia_strings.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:pdd_serbia/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;
  setUpAll(() async => catalog = await SerbiaCatalog.load());

  test(
    'each Serbian sign group produces balanced cards with distinct targets',
    () {
      for (final (seed, group) in catalog.signs.keys.indexed) {
        final cards = SerbiaGamesEngine(
          catalog.signs,
          random: Random(seed),
        ).buildDeck(SerbiaGameMode.signCards, group: group, count: 20);
        final numbers = catalog.signs[group]!
            .map((sign) => sign.number)
            .toSet();
        expect(cards.map((card) => card.target.number).toSet(), hasLength(20));
        expect(cards.where((card) => card.correctIndex == 1), hasLength(10));
        for (final card in cards) {
          expect(numbers, contains(card.target.number));
          expect(card.promptTitle == card.target.title, card.correctIndex == 1);
        }
      }
    },
  );

  test('quiz options avoid Serbian title collisions and shared images', () {
    final engine = SerbiaGamesEngine(catalog.signs, random: Random(26));
    final quiz = engine.buildDeck(SerbiaGameMode.roadSigns, count: 101);
    expect(quiz, hasLength(101));
    expect(quiz.map((question) => question.correctIndex).toSet(), {0, 1, 2, 3});
    for (final question in quiz) {
      expect(question.options[question.correctIndex], same(question.target));
      expect(
        question.options.map((sign) => sign.title.toLowerCase()).toSet(),
        hasLength(4),
      );
      expect(question.options.map((sign) => sign.number).toSet(), hasLength(4));
      expect(
        question.options.map((sign) => sign.imageAsset).toSet(),
        hasLength(4),
      );
    }
    final next = engine.buildDeck(
      SerbiaGameMode.roadSigns,
      previousSignNumber: quiz.last.target.number,
    );
    expect(next.first.target.number, isNot(quiz.last.target.number));
  });

  test('a narrow group borrows distractors from other groups safely', () {
    final sample = catalog.signs.values.first.take(4).toList();
    final groups = {
      'selected': [sample.first],
      'other': sample.skip(1).toList(),
    };
    final engine = SerbiaGamesEngine(groups, random: Random(12));
    final question = engine
        .buildDeck(SerbiaGameMode.roadSigns, group: 'selected')
        .single;
    expect(question.target, same(sample.first));
    expect(question.options.toSet(), sample.toSet());
    expect(
      engine.buildDeck(SerbiaGameMode.roadSigns, group: 'missing'),
      isEmpty,
    );
    final insufficient = SerbiaGamesEngine({'only': sample.take(2).toList()});
    expect(insufficient.buildDeck(SerbiaGameMode.roadSigns), isEmpty);
  });

  test(
    'generic and qualified titles cannot become each other’s distractor',
    () {
      final signs = catalog.signs.values.expand((group) => group);
      const overlapping = {'I-8', 'I-9', 'I-10'};
      final groups = {
        'road surface': signs
            .where((sign) => overlapping.contains(sign.number))
            .toList(),
        'other': signs.take(4).toList(),
      };
      final engine = SerbiaGamesEngine(groups, random: Random(4));
      final cards = engine.buildDeck(
        SerbiaGameMode.signCards,
        group: 'road surface',
      );
      final generic = cards.singleWhere((card) => card.target.number == 'I-8');
      const broadTitle = 'Neravan kolovoz';
      if (generic.correctIndex == 0) {
        expect(generic.promptTitle, isNot(startsWith(broadTitle)));
      }
      for (final card in cards.where((card) => card.correctIndex == 0)) {
        expect(card.promptTitle, isNot(broadTitle));
      }
      final quiz = engine.buildDeck(
        SerbiaGameMode.roadSigns,
        group: 'road surface',
      );
      final genericQuiz = quiz.singleWhere(
        (question) => question.target.number == 'I-8',
      );
      expect(
        genericQuiz.options.where((sign) => overlapping.contains(sign.number)),
        [genericQuiz.target],
      );
      for (final question in quiz.where(
        (question) => question.target.number != 'I-8',
      )) {
        expect(
          question.options.map((sign) => sign.number),
          isNot(contains('I-8')),
        );
      }
    },
  );

  test(
    'every sign renders distinct artwork in the Flutter game pipeline',
    () async {
      final signs = catalog.signs.values.expand((group) => group).toList();
      expect(signs, hasLength(101));
      final signatures = <String, String>{};
      for (final sign in signs) {
        expect(
          sign.imageAsset.split('/').last,
          anyOf('${sign.number}.png', '${sign.number}.svg'),
        );
        final signature = await _renderSign(sign);
        expect(
          signatures[signature],
          isNull,
          reason: 'Rendered ${sign.number} duplicates ${signatures[signature]}',
        );
        signatures[signature] = sign.number;
      }
    },
  );

  test('catalogue meanings stay distinct throughout repeated rounds', () {
    final signs = {
      for (final sign in catalog.signs.values.expand((group) => group))
        sign.number: sign,
    };
    const related = [
      ('I-13', 'I-13.1'),
      ('I-14', 'III-6'),
      ('II-34', 'II-35'),
      ('III-30', 'III-31'),
    ];
    final engine = SerbiaGamesEngine(catalog.signs, random: Random(48));
    for (var round = 0; round < 8; round++) {
      final cards = engine.buildDeck(SerbiaGameMode.signCards, count: 101);
      final quiz = engine.buildDeck(SerbiaGameMode.roadSigns, count: 101);
      for (final (first, second) in related) {
        for (final card in cards.where((card) => card.correctIndex == 0)) {
          if (card.target.number == first) {
            expect(card.promptTitle, isNot(signs[second]!.title));
          }
          if (card.target.number == second) {
            expect(card.promptTitle, isNot(signs[first]!.title));
          }
        }
        for (final question in quiz) {
          final options = question.options.map((sign) => sign.number).toSet();
          expect(options.containsAll([first, second]), isFalse);
        }
      }
    }
  });

  test('preserves Russia’s scoring and ends after the fifth error', () {
    final score = SerbiaGameScore();
    expect(
      [for (var index = 0; index < 6; index++) score.record(true)],
      [12, 13, 14, 15, 16, 16],
    );
    expect(score.bestCombo, 6);
    expect(score.record(false), 0);
    expect(score.combo, 0);
    expect(score.record(true), 12);
    for (var index = 0; index < 4; index++) {
      score.record(false);
    }
    expect(score.lives, 0);
    expect(score.record(true), 0);
    expect(score.answered, 12);
    expect(score.correct, 7);
    expect(score.score, 98);
  });

  Future<SerbiaController> controller() async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    await store.saveSettings(
      const SerbiaSettings(hapticsEnabled: false, soundEnabled: false),
    );
    return SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
  }

  Widget app(Widget child, {double textScale = 1}) => MaterialApp(
    locale: const Locale('sr'),
    localizationsDelegates: const [
      SerbiaStrings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: const [Locale('sr')],
    theme: serbiaTheme(Brightness.light),
    builder: (context, body) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: true,
        textScaler: TextScaler.linear(textScale),
      ),
      child: body!,
    ),
    home: child,
  );

  testWidgets('a real swipe scores and timer expiry persists a record', (
    tester,
  ) async {
    final appController = await controller();
    final first = SerbiaGamesEngine(
      catalog.signs,
      random: Random(100),
    ).buildDeck(SerbiaGameMode.signCards).first;
    var date = DateTime(2026, 12, 3, 10);
    await tester.pumpWidget(
      app(
        SerbiaSignGameRound(
          controller: appController,
          mode: SerbiaGameMode.signCards,
          random: Random(100),
          now: () => date,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(SwipeCardView),
        matching: find.text('Da li je ovo znak „${first.promptTitle}“?'),
      ),
      Offset(first.correctIndex == 1 ? 125 : -125, 0),
    );
    await tester.pump(const Duration(milliseconds: 260));
    date = date.add(const Duration(seconds: 61));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Novi rekord'), findsOneWidget);
    expect(
      (await appController.store.load()).games['signCards']?.bestScore,
      12,
    );
    await tester.tap(find.text('Igraj ponovo'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('game-swipe-yes')), findsOneWidget);
    expect(find.text('Novi rekord'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'quiz checks wrong choices, reviews and restarts the classic round',
    (tester) async {
      final appController = await controller();
      final deck = SerbiaGamesEngine(
        catalog.signs,
        random: Random(51),
      ).buildDeck(SerbiaGameMode.roadSigns);
      final now = DateTime(2026, 12, 3, 10);
      await tester.pumpWidget(
        app(
          SerbiaSignGameRound(
            controller: appController,
            mode: SerbiaGameMode.roadSigns,
            random: Random(51),
            now: () => now,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final question in deck.take(5)) {
        final wrongIndex = (question.correctIndex + 1) % 4;
        final wrongOption = find.byKey(ValueKey('game-quiz-$wrongIndex'));
        await tester.ensureVisible(wrongOption);
        await tester.tap(wrongOption);
        await tester.pump(const Duration(milliseconds: 850));
        await tester.pumpAndSettle();
      }
      expect(find.text('Nema više života.'), findsOneWidget);
      expect(find.text('0 / 5'), findsOneWidget);
      await tester.tap(find.text('Pregledaj greške'));
      await tester.pumpAndSettle();
      expect(find.text(deck.first.target.title), findsOneWidget);
      expect(find.text(deck.first.target.description), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Igraj ponovo'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('game-quiz-0')), findsOneWidget);
      expect(find.text('Nema više života.'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('phone layout centers the tall deck and square quiz board', (
    tester,
  ) async {
    final appController = await controller();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026, 12, 3, 10);
    await tester.pumpWidget(
      app(
        SerbiaSignGameRound(
          key: const ValueKey('cards'),
          controller: appController,
          mode: SerbiaGameMode.signCards,
          random: Random(100),
          now: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pile = tester.getRect(find.byKey(const ValueKey('sign-swipe-stack')));
    final yes = tester.getRect(find.byKey(const ValueKey('game-swipe-yes')));
    expect(pile.height, 520);
    expect(pile.center.dx, closeTo(195, 1));
    expect(yes.top - pile.bottom, inInclusiveRange(30, 95));

    await tester.pumpWidget(
      app(
        SerbiaSignGameRound(
          key: const ValueKey('quiz'),
          controller: appController,
          mode: SerbiaGameMode.roadSigns,
          random: Random(51),
          now: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = tester.getRect(find.byKey(const ValueKey('game-quiz-0')));
    final last = tester.getRect(find.byKey(const ValueKey('game-quiz-3')));
    expect(first.width, closeTo(first.height, .1));
    expect(last.bottom, lessThan(755));
    expect((first.top + last.bottom) / 2, closeTo(450, 64));
    expect(last.bottom - first.top, closeTo(350, 1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    '320dp at 200% text keeps the long card and its feedback scrollable',
    (tester) async {
      final appController = await controller();
      tester.view.physicalSize = const Size(320, 570);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime(2026, 12, 3, 10);
      final seed = List.generate(160, (index) => index).firstWhere((seed) {
        final target = SerbiaGamesEngine(
          catalog.signs,
          random: Random(seed),
        ).buildDeck(SerbiaGameMode.signCards).first;
        return target.promptTitle.length >= 70 && target.correctIndex == 1;
      });
      await tester.pumpWidget(
        app(
          SerbiaSignGameRound(
            key: const ValueKey('compact-cards'),
            controller: appController,
            mode: SerbiaGameMode.signCards,
            random: Random(seed),
            now: () => now,
          ),
          textScale: 2,
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byType(SwipeCardView);
      final scroll = find.descendant(
        of: card,
        matching: find.byType(SingleChildScrollView),
      );
      final scrollable = find.descendant(
        of: scroll,
        matching: find.byType(Scrollable),
      );
      await tester.drag(scroll, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(0),
      );
      await tester.tap(find.byKey(const ValueKey('game-swipe-no')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      final feedback = find.byKey(const ValueKey('sign-answer-feedback'));
      expect(feedback, findsOneWidget);
      expect(find.text('Tačan odgovor · Da'), findsOneWidget);
      expect(find.text('−1'), findsOneWidget);
      expect(tester.getRect(feedback).bottom, lessThan(570));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('320dp at 200% text lets players scroll to every quiz option', (
    tester,
  ) async {
    final appController = await controller();
    tester.view.physicalSize = const Size(320, 570);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026, 12, 3, 10);
    await tester.pumpWidget(
      app(
        SerbiaSignGameRound(
          controller: appController,
          mode: SerbiaGameMode.roadSigns,
          random: Random(51),
          now: () => now,
        ),
        textScale: 2,
      ),
    );
    await tester.pumpAndSettle();
    final last = find.byKey(const ValueKey('game-quiz-3'));
    await tester.ensureVisible(last);
    await tester.pumpAndSettle();
    expect(tester.getRect(last).center.dy, lessThan(570));
    final size = tester.getSize(last);
    expect(size.width, closeTo(size.height, .1));
    expect(size.width, greaterThan(100));
    await tester.tap(last);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'both art tiles and a sign-group filter fit a narrow large-text hub',
    (tester) async {
      final appController = await controller();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        app(
          Scaffold(body: SerbiaGames(controller: appController)),
          textScale: 1.65,
        ),
      );
      await tester.pumpAndSettle();
      final cards = find.byKey(const ValueKey('games-signCards'));
      final quiz = find.byKey(const ValueKey('games-roadSigns'));
      expect(tester.getTopLeft(cards).dx, tester.getTopLeft(quiz).dx);
      expect(tester.getTopLeft(cards).dy, lessThan(tester.getTopLeft(quiz).dy));
      await tester.ensureVisible(
        find.byKey(const ValueKey('games-sign-group')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'records separate game highs without overwriting learning data',
    () async {
      final appController = await controller();
      final store = appController.store;
      await Future.wait([
        store.toggleFavorite('rs_pravila_0002'),
        store.recordGameScore('signCards', score: 40, combo: 3),
        store.recordGameScore('roadSigns', score: 90, combo: 6),
        store.recordGameScore('signCards', score: 15, combo: 1),
      ]);
      final reloaded = await SerbiaProgressStore(
        await SharedPreferences.getInstance(),
      ).load();
      expect(reloaded.favorites, {'rs_pravila_0002'});
      expect(reloaded.games['signCards']?.bestScore, 40);
      expect(reloaded.games['signCards']?.bestCombo, 3);
      expect(reloaded.games['roadSigns']?.bestScore, 90);
      await store.resetProgress();
      expect((await store.load()).games, isEmpty);
    },
  );
}

Future<String> _renderSign(SerbiaSign sign) async {
  const dimension = 72;
  const limit = dimension - 6.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (sign.imageAsset.endsWith('.png')) {
    final bytes = await rootBundle.load(sign.imageAsset);
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    final image = (await codec.getNextFrame()).image;
    final scale = limit / max(image.width, image.height);
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final destination = Rect.fromCenter(
      center: const Offset(dimension / 2, dimension / 2),
      width: image.width * scale,
      height: image.height * scale,
    );
    canvas.drawImageRect(
      image,
      source,
      destination,
      Paint()..filterQuality = FilterQuality.medium,
    );
    image.dispose();
    codec.dispose();
  } else {
    final vector = await vg.loadPicture(SvgAssetLoader(sign.imageAsset), null);
    final scale = limit / max(vector.size.width, vector.size.height);
    canvas
      ..translate(
        (dimension - vector.size.width * scale) / 2,
        (dimension - vector.size.height * scale) / 2,
      )
      ..scale(scale)
      ..drawPicture(vector.picture);
    vector.picture.dispose();
  }
  final preview = recorder.endRecording();
  final raster = await preview.toImage(dimension, dimension);
  final pixels = (await raster.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final bytes = pixels.buffer.asUint8List(
    pixels.offsetInBytes,
    pixels.lengthInBytes,
  );
  final visible = _visiblePixels(bytes);
  expect(
    visible,
    greaterThan(250),
    reason: 'Rendered ${sign.number} is nearly blank',
  );
  expect(
    visible,
    lessThan(dimension * dimension),
    reason: 'Rendered ${sign.number} has no transparent margin',
  );
  raster.dispose();
  preview.dispose();
  return base64Encode(bytes);
}

int _visiblePixels(List<int> pixels) {
  var visible = 0;
  for (var index = 3; index < pixels.length; index += 4) {
    if (pixels[index] > 128) visible++;
  }
  return visible;
}
