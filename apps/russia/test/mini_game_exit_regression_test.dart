import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/road_signs_model.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/sound_effects_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/domain/services/road_signs_engine.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/games/road_signs/road_signs_screen.dart';
import 'package:pdd_app/presentation/screens/games/road_signs/widgets/road_signs_grid.dart';
import 'package:pdd_app/presentation/screens/games/sign_swiper/sign_swiper_screen.dart';
import 'package:pdd_app/presentation/screens/games/sign_swiper/widgets/swipe_card_view.dart';
import 'package:pdd_app/presentation/screens/games/widgets/game_ui.dart';
import 'package:pdd_app/presentation/screens/games/widgets/mini_game_hud.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/achievement_awards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<RoadSignQuizQuestion> deck;
  late Map<String, dynamic> signs;
  late ProviderContainer scope;
  setUpAll(() async {
    signs = jsonDecode(
      await rootBundle.loadString('assets/countries/ru/questions/signs.json'),
    );
    deck = RoadSignsEngine(
      allSigns: RoadSignsEngine.parseSignsJson(signs),
    ).generateDeck(count: 25);
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SoundEffectsService.instance.setEnabled(false);
    final data = ProgressDataSource();
    await data.init();
    scope = ProviderContainer(
      overrides: [
        noAchievementAwards,
        progressDataSourceProvider.overrideWithValue(data),
        signsProvider.overrideWith((ref) async => signs),
      ],
    );
  });
  tearDown(() => scope.dispose());
  Future<void> start(WidgetTester t, bool quiz) async {
    t.view.physicalSize = const Size(410, 930);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: Text('Hub')),
        ),
      ),
    );
    await t.pumpAndSettle();
    Navigator.of(t.element(find.text('Hub'))).push(
      MaterialPageRoute<void>(
        builder: (_) => quiz
            ? RoadSignsScreen(initialDeck: deck)
            : const SignSwiperScreen(),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    await t.pump();
  }

  Future<void> answer(WidgetTester t, bool quiz) async {
    if (quiz) {
      await t.tap(
        find
            .descendant(
              of: find.byType(RoadSignsGrid),
              matching: find.byType(InkWell),
            )
            .at(deck.first.correctAnswerIndex),
      );
    } else {
      final c = t.widget<SwipeCardView>(find.byType(SwipeCardView)).card;
      await t.tap(
        find.byWidgetPredicate(
          (w) =>
              w is GameRoundButton &&
              w.label == (c.isCorrect ? c.rightActionLabel : c.leftActionLabel),
        ),
      );
    }
    await t.pump();
    for (final d in [160, 410, 330]) {
      await t.pump(Duration(milliseconds: d));
    }
    expect(t.widget<MiniGameHud>(find.byType(MiniGameHud)).score, 12);
  }

  for (final quiz in [true, false]) {
    for (final back in [true, false]) {
      testWidgets('quiz=$quiz, systemBack=$back after correct answer', (
        t,
      ) async {
        await start(t, quiz);
        await answer(t, quiz);
        if (back) {
          await t.binding.handlePopRoute();
        } else {
          t.widget<MiniGameHud>(find.byType(MiniGameHud)).onExit();
        }
        await t.pumpAndSettle();
        expect(find.text('Hub'), findsOneWidget);
        final saved = quiz
            ? scope.read(roadSignsProgressProvider).totalAnswered
            : scope.read(signSwiperProgressProvider).totalSwiped;
        expect(saved, 1);
      });
    }
  }
  testWidgets('Quiz compares each round with the previous high score', (
    t,
  ) async {
    await start(t, true);
    for (int i = 1; i <= 2; i++) {
      await answer(t, true);
      await t.pump(const Duration(seconds: 61));
      await t.pump();
      final result = t.widget<GameResultOverlay>(
        find.byType(GameResultOverlay),
      );
      expect(scope.read(roadSignsProgressProvider).bestScore, 12);
      expect(result.isNewRecord, i == 1);
      expect(result.bestScore, i == 1 ? 0 : 12);
      if (i == 1) {
        result.onRestart();
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
      }
    }
  });
}
