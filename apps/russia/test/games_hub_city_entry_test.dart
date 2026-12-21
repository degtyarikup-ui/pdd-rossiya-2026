import 'helpers/achievement_awards.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// The real paywall is exercised with only the store boundary replaced.
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/sources/questions_data_source.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/data/services/game_runs_service.dart';
import 'package:pdd_app/data/services/sound_effects_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/godot_game.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_fuel_widgets.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_screen.dart';
import 'package:pdd_app/presentation/widgets/premium_paywall_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const gameChannel = MethodChannel('pdd/godot_game');
  const regionChannel = MethodChannel('pdd/device_region');
  final premium = StateProvider<bool>((ref) => false);
  late ProgressDataSource progress;
  late List<String> gameCalls;

  setUpAll(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    InAppPurchasePlatform.instance = _UnavailableStore();
    debugDefaultTargetPlatformOverride = null;
    final fonts = FontLoader(AppTheme.fontFamily);
    for (final weight in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
    ]) {
      fonts.addFont(rootBundle.load('assets/fonts/Onest-$weight.ttf'));
    }
    await fonts.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    GodotGame.resetForTest();
    HapticFeedbackHelper.setEnabled(false);
    SoundEffectsService.instance.setEnabled(false);
    progress = ProgressDataSource();
    await progress.init();
    gameCalls = [];
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(gameChannel, (call) async {
      gameCalls.add(call.method);
      return call.method == 'available' ? true : null;
    });
    messenger.setMockMethodCallHandler(regionChannel, (_) async => 'US');
  });

  tearDown(() {
    HapticFeedbackHelper.setEnabled(true);
    SoundEffectsService.instance.setEnabled(true);
    debugDefaultTargetPlatformOverride = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(gameChannel, null);
    messenger.setMockMethodCallHandler(regionChannel, null);
  });

  Future<ProviderContainer> open(
    WidgetTester tester, {
    int runs = 0,
    bool pending = false,
    QuestionsDataSource? questions,
  }) async {
    GameGarageService.instance.resetForTest();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('game_runs', runs);
    await prefs.setInt(
      'game_runs_since',
      DateTime.now().millisecondsSinceEpoch,
    );
    if (pending) {
      await prefs.setString(
        'game_run_pending',
        jsonEncode({
          'run_id': 'saved-city-run',
          'answered': 3,
          'correct': 2,
          'score': 20,
        }),
      );
    }
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          noAchievementAwards,
          isAuthenticatedProvider.overrideWithValue(true),
          isPremiumProvider.overrideWith((ref) => ref.watch(premium)),
          progressDataSourceProvider.overrideWithValue(progress),
          if (questions != null)
            questionsDataSourceProvider.overrideWithValue(questions),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GamesHubScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(GamesHubScreen)),
    );
  }

  Finder paintIcon(String name, IconData icon) =>
      find.descendant(of: find.byTooltip(name), matching: find.byIcon(icon));

  void reduceMotion(WidgetTester tester) {
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  }

  Finder getCity() => find.byKey(const ValueKey('games-card-city'));
  Finder getRuns() => find.byKey(const ValueKey('games-runs-status'));

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }

  Future<void> settleCityLaunch(WidgetTester tester) async {
    // Preparation and native launch each paint their loader before proceeding.
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  void expectDirectPaywall() {
    expect(
      find.byType(PremiumPaywallSheet, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(GameRunsSheet, skipOffstage: false), findsNothing);
    expect(gameCalls, isEmpty);
  }

  testWidgets('Garage shows lock requirements and saves the chosen paint', (
    tester,
  ) async {
    reduceMotion(tester);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('game_garage_correct', 10);
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('games-garage')));
    await tester.pumpAndSettle();
    expect(find.byType(GameGarage), findsOneWidget);
    expect(find.textContaining('Открыто машин'), findsNothing);
    final mini = find.byKey(const ValueKey('garage-car-mini'));
    expect(mini, findsOneWidget);
    expect(
      find.descendant(of: mini, matching: find.text('PRO')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: mini, matching: find.byIcon(Icons.lock_rounded)),
      findsOneWidget,
    );
    final hatch = find.byKey(const ValueKey('garage-car-hatch'));
    final title = find.descendant(
      of: hatch,
      matching: find.text(appL10n.gameCarHatch),
    );
    final distance = find.descendant(of: hatch, matching: find.text('0 км'));
    final card = tester.getRect(hatch);
    expect(tester.getCenter(title).dx, closeTo(card.center.dx, 1));
    expect(tester.getCenter(title).dy, greaterThan(card.center.dy));
    expect(tester.getCenter(distance).dx, lessThan(card.center.dx));
    expect(tester.getCenter(distance).dy, lessThan(card.center.dy));
    expect(tester.widget<Text>(title).style?.color, Colors.white);
    final wagon = find.text(appL10n.gameCarWagon);
    expect(tester.widget<Text>(wagon).style?.color, Colors.black);
    await tester.ensureVisible(wagon);
    expect(find.text(appL10n.gameAchievementCount(10, 20)), findsOneWidget);
    await tester.tap(wagon);
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPaywallSheet), findsOneWidget);
    expect(
      find.text(appL10n.gamesGaragePaywallCar(appL10n.gameCarWagon)),
      findsOneWidget,
    );
    expect(find.text(appL10n.gamesGarageSave), findsNothing);
    await tester.tap(find.byKey(const ValueKey('premium-close-benefits')));
    await tester.pumpAndSettle();
    final sedan = find.text(appL10n.gameCarSedan);
    await tester.ensureVisible(sedan);
    await tester.tap(sedan);
    await tester.pumpAndSettle();
    final backdrop = find.byKey(const ValueKey('garage-detail-background'));
    final save = find.widgetWithText(ElevatedButton, appL10n.gamesGarageSave);
    final carPreview = find.byKey(const ValueKey('garage-detail-car'));
    final carImage = find.descendant(
      of: carPreview,
      matching: find.byType(Image),
    );
    expect(
      (tester.widget<Image>(carImage).image as AssetImage).assetName,
      'assets/game/garage/sedan-red.webp',
    );
    expect(tester.getRect(backdrop), const Rect.fromLTWH(0, 0, 390, 844));
    expect(tester.getCenter(carPreview).dy, closeTo(422, 55));
    expect(tester.getCenter(find.text('0 км')).dx, greaterThan(300));
    expect(tester.getRect(save).bottom, greaterThan(810));
    expect(tester.getCenter(save).dx, closeTo(195, 1));
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(6));
    final lockedPink =
        '${appL10n.gamePaintPink} · ${appL10n.gamesGarageLocked}';
    expect(
      tester.getTopLeft(save).dy -
          tester.getBottomLeft(find.byTooltip(lockedPink)).dy,
      closeTo(32, 1),
    );
    final pinkLock = paintIcon(lockedPink, Icons.lock_rounded);
    expect(pinkLock, findsOneWidget);
    expect(tester.widget<Icon>(pinkLock).color, AppColors.primaryText);
    expect(
      find.ancestor(
        of: pinkLock,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == AppColors.premiumLime,
        ),
      ),
      findsOneWidget,
    );
    expect(
      paintIcon(appL10n.gamePaintRed, Icons.check_rounded),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(lockedPink));
    await tester.pumpAndSettle();
    expect(
      paintIcon(appL10n.gamePaintRed, Icons.check_rounded),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(appL10n.gamePaintBlue));
    await tester.pumpAndSettle();
    expect(
      paintIcon(appL10n.gamePaintBlue, Icons.check_rounded),
      findsOneWidget,
    );
    expect(
      (tester.widget<Image>(carImage).image as AssetImage).assetName,
      'assets/game/garage/sedan-blue.webp',
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(GameGarage), findsOneWidget);
    expect(prefs.getString('game_vehicle'), 'sedan');
    expect(prefs.getString('game_vehicle_paint'), 'blue');
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(
      paintIcon(appL10n.gamePaintRed, Icons.check_rounded),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(appL10n.back));
    await tester.pumpAndSettle();
    await tester.tap(sedan);
    await tester.pumpAndSettle();
    expect(
      paintIcon(appL10n.gamePaintBlue, Icons.check_rounded),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets(
    'Locked rating paint hint replaces immediately instead of queueing',
    (tester) async {
      Future<void> pumpFrames(Duration total) async {
        final steps = (total.inMilliseconds / 50).ceil();
        for (var i = 0; i < steps; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await open(tester);
      await tester.tap(find.byKey(const ValueKey('games-garage')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('garage-car-hatch')));
      await pumpFrames(const Duration(milliseconds: 450));

      final gold = find.byTooltip(
        '${appL10n.gamePaintGoldMetallic} · ${appL10n.gamesGarageLocked}',
      );
      final carbon = find.byTooltip(
        '${appL10n.gamePaintCarbon} · ${appL10n.gamesGarageLocked}',
      );
      final ruby = find.byTooltip(
        '${appL10n.gamePaintRuby} · ${appL10n.gamesGarageLocked}',
      );
      final goldHint = appL10n.gameGaragePaintLeagueHint(
        appL10n.ratingLeagueInstructor,
      );
      final rubyHint = appL10n.gameGaragePaintLeagueHint(
        appL10n.ratingLeagueLegend,
      );

      // Tapping another locked paint immediately replaces the previous hint.
      await tester.tap(gold);
      await pumpFrames(const Duration(milliseconds: 300));
      expect(find.text(goldHint), findsOneWidget);

      await tester.tap(ruby);
      await pumpFrames(const Duration(milliseconds: 300));
      expect(find.text(goldHint), findsNothing);
      expect(find.text(rubyHint), findsOneWidget);

      // Rapid switching does not build up a backlog of queued SnackBars.
      for (final target in [gold, carbon, ruby, gold, ruby]) {
        await tester.tap(target);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await pumpFrames(const Duration(milliseconds: 300));
      expect(find.text(rubyHint), findsOneWidget);
      expect(find.text(goldHint), findsNothing);

      // Once the single 3s hint dismisses, no queued SnackBars replay.
      await pumpFrames(const Duration(milliseconds: 3500));
      expect(find.text(rubyHint), findsNothing);
      expect(find.text(goldHint), findsNothing);

      // Selecting an unlocked paint or leaving the car screen dismisses the hint.
      await tester.tap(ruby);
      await pumpFrames(const Duration(milliseconds: 300));
      expect(find.text(rubyHint), findsOneWidget);
      await tester.tap(find.byTooltip(appL10n.gamePaintRed));
      await pumpFrames(const Duration(milliseconds: 350));
      expect(find.text(rubyHint), findsNothing);

      await tester.tap(gold);
      await pumpFrames(const Duration(milliseconds: 300));
      expect(find.text(goldHint), findsOneWidget);
      await tester.tap(find.byTooltip(appL10n.back));
      await tester.pumpAndSettle();
      await pumpFrames(const Duration(seconds: 4));
      expect(find.byType(GameGarage), findsOneWidget);
      expect(find.text(goldHint), findsNothing);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets('Garage opens the requested car after confirmed Premium', (
    tester,
  ) async {
    reduceMotion(tester);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('game_vehicle_paints_v1', '{"mini":"leopard"}');
    final container = await open(tester);
    await tester.tap(find.byKey(const ValueKey('games-garage')));
    await tester.pumpAndSettle();
    final mini = find.byKey(const ValueKey('garage-car-mini'));
    await tester.ensureVisible(mini);
    await tester.tap(mini);
    await tester.pumpAndSettle();
    final paywall = find.byType(PremiumPaywallSheet);
    expect(paywall, findsOneWidget);
    container.read(premium.notifier).state = true;
    Navigator.of(tester.element(paywall)).pop(true);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.gameCarMini), findsOneWidget);
    expect(
      paintIcon(appL10n.gamePaintLeopard, Icons.check_rounded),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(ElevatedButton, appL10n.gamesGarageSave),
      findsOneWidget,
    );
    expect(prefs.getString('game_vehicle'), isNull);
    await close(tester);
  });

  testWidgets('Garage preview switches access without saving the car', (
    tester,
  ) async {
    reduceMotion(tester);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('game_garage_correct', 200);
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('games-garage')));
    await tester.pumpAndSettle();
    final menu = find.byKey(const ValueKey('garage-preview-menu'));
    if (!const bool.fromEnvironment('GAME_DEBUG')) {
      expect(menu, findsNothing);
      await close(tester);
      return;
    }

    Future<void> preset(String label) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.text(appL10n.gamesGarageDebugAnswers(200)), findsOneWidget);
      final option = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (widget) => widget is CheckedPopupMenuItem,
        ),
      );
      await tester.tap(option);
      await tester.pumpAndSettle();
    }

    final locks = find.byIcon(Icons.lock_rounded);
    final pro = find.text(appL10n.premiumBadgeShort);
    await preset(appL10n.gamesGaragePreviewNew);
    expect(locks, findsNWidgets(7));
    expect(pro, findsNWidgets(2));
    await preset(appL10n.gamesGaragePreviewEarned);
    expect(locks, findsNWidgets(2));
    expect(pro, findsNWidgets(2));
    await preset(appL10n.gamesPremiumBadge);
    expect(locks, findsNothing);
    expect(pro, findsNothing);
    final mini = find.text(appL10n.gameCarMini);
    await tester.ensureVisible(mini);
    await tester.tap(mini);
    await tester.pumpAndSettle();
    expect(locks, findsNothing);
    await tester.tap(find.byTooltip(appL10n.gamePaintPink));
    await tester.pumpAndSettle();
    expect(
      paintIcon(appL10n.gamePaintPink, Icons.check_rounded),
      findsOneWidget,
    );
    await tester.tap(
      find.widgetWithText(ElevatedButton, appL10n.gamesGarageSave),
    );
    await tester.pumpAndSettle();
    expect(prefs.getString('game_vehicle'), isNull);
    await preset(appL10n.gamesGaragePreviewActual);
    expect(locks, findsNWidgets(2));
    expect(pro, findsNWidgets(2));
    expect(prefs.getInt('game_garage_correct'), 200);
    await close(tester);
  });

  for (final part in ['cover', 'title', 'runs']) {
    testWidgets('City $part opens paywall directly when runs are exhausted', (
      tester,
    ) async {
      await open(tester);
      final target = switch (part) {
        'title' => tester.getCenter(find.text(appL10n.gameCityTitle)),
        'runs' => tester.getCenter(getRuns()),
        _ => tester.getRect(getCity()).topRight + const Offset(-24, 24),
      };
      await tester.tapAt(target);
      await tester.pumpAndSettle();
      expectDirectPaywall();
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }

  testWidgets('Saved city run still opens paywall when no runs remain', (
    tester,
  ) async {
    await open(tester, pending: true);
    expect(await GodotGame.hasPendingRun(), isTrue);
    await tester.tapAt(tester.getCenter(find.text(appL10n.gameCityTitle)));
    await tester.pumpAndSettle();
    expectDirectPaywall();
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets(
    'A saved ride resumes from the city card without an extra caption',
    (tester) async {
      await open(tester, runs: 1, pending: true);
      expect(find.text(appL10n.gamesResumeRide), findsNothing);
      expect(find.textContaining(appL10n.gamesRefillIn('')), findsNothing);
      expect(find.text(appL10n.gamesRunsFraction(1, 3)), findsOneWidget);
      List<String>? arguments;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(gameChannel, (call) async {
            if (call.method == 'available') return true;
            if (call.method == 'start') {
              arguments = (call.arguments['args'] as List).cast<String>();
            }
            return null;
          });
      await tester.tapAt(tester.getCenter(getCity()));
      await settleCityLaunch(tester);
      const prefix = '--ride-options=';
      final options =
          jsonDecode(
                arguments!
                    .singleWhere((arg) => arg.startsWith(prefix))
                    .substring(prefix.length),
              )
              as Map;
      expect(options['resume']['run_id'], 'saved-city-run');
      expect(options['resume']['answered'], 3);
      await close(tester);
    },
  );

  testWidgets('Rapid city taps open one paywall and dismissal permits retry', (
    tester,
  ) async {
    await open(tester);
    final title = tester.getCenter(find.text(appL10n.gameCityTitle));
    final runs = tester.getCenter(getRuns());
    // Both taps arrive before the asynchronous runs refresh has completed.
    await tester.tapAt(runs);
    await tester.tapAt(title);
    await tester.pumpAndSettle();
    expectDirectPaywall();

    Navigator.of(tester.element(find.byType(PremiumPaywallSheet))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPaywallSheet), findsNothing);
    await tester.tapAt(runs);
    await tester.pumpAndSettle();
    expectDirectPaywall();
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('Tapping city runs launches the game when a run is available', (
    tester,
  ) async {
    await open(tester, runs: 1);
    await tester.tapAt(tester.getCenter(getRuns()));
    await settleCityLaunch(tester);
    expect(gameCalls, ['available', 'start']);
    expect(find.byType(PremiumPaywallSheet), findsNothing);
    expect(find.byType(GameRunsSheet), findsNothing);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets(
    'returning from the native city adds canonical mistakes and retains the answer log for resume',
    (tester) async {
      final bank = (await tester.runAsync(
        () => QuestionsDataSource().loadTickets(TicketCategory.ab),
      ))!;
      final container = await open(tester, runs: 1, questions: _CityBank(bank));
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final summary = {
        'run_started': true,
        'finished': false,
        'answered': 1,
        'correct': 0,
        'score': 0,
        'mistakes': ['ticket_1_1'],
        'answer_log': [
          {'situation': 'ticket_1_1', 'correct': false, 'answeredAt': stamp},
        ],
      };
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(gameChannel, (call) async {
            gameCalls.add(call.method);
            return call.method == 'available' ? true : jsonEncode(summary);
          });
      await tester.tapAt(tester.getCenter(getRuns()));
      await settleCityLaunch(tester);
      final first = bank.singleWhere(
        (q) => q.ticketNumber == 1 && q.questionNumber == 1,
      );
      expect(
        (await progress.getQuestionProgress(
          first.id,
          TicketCategory.ab,
        ))!['isCorrect'],
        false,
      );
      expect(await container.read(wrongQuestionIdsProvider.future), [first.id]);
      expect((await container.read(statsProvider.future))['wrongQuestions'], 1);
      final prefs = await SharedPreferences.getInstance();
      final pending = jsonDecode(prefs.getString('game_run_pending')!) as Map;
      expect(pending['answer_log'], summary['answer_log']);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets('Premium activated in paywall allows the next city tap', (
    tester,
  ) async {
    final container = await open(tester);
    await tester.tapAt(tester.getCenter(find.text(appL10n.gameCityTitle)));
    await tester.pumpAndSettle();
    expectDirectPaywall();

    container.read(premium.notifier).state = true;
    Navigator.of(tester.element(find.byType(PremiumPaywallSheet))).pop(true);
    await tester.pumpAndSettle();
    expect(GameRunsService.instance.runs, 0);
    await tester.tapAt(tester.getCenter(find.text(appL10n.gameCityTitle)));
    await settleCityLaunch(tester);
    expect(gameCalls, ['available', 'start']);
    expect(find.byType(PremiumPaywallSheet), findsNothing);
    expect(find.byType(GameRunsSheet), findsNothing);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('Quota exhausted during launch opens the paywall directly', (
    tester,
  ) async {
    await open(tester, runs: 1);
    final prefs = await SharedPreferences.getInstance();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(gameChannel, (call) async {
          gameCalls.add(call.method);
          if (call.method == 'available') {
            // Another launch spent the final run after the hub checked it.
            await prefs.setInt('game_runs', 0);
            return true;
          }
          return null;
        });
    await tester.tapAt(tester.getCenter(getRuns()));
    await settleCityLaunch(tester);
    expect(
      find.byType(PremiumPaywallSheet, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(GameRunsSheet, skipOffstage: false), findsNothing);
    expect(gameCalls, ['available']);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
  for (final id in ['parking', 'violator']) {
    group('Premium-only $id', () {
      Finder game() => find.byKey(ValueKey('games-card-$id'));
      String title() => id == 'parking'
          ? appL10n.gamesParkingTitle
          : appL10n.gamesViolatorTitle;

      Future<void> tapGame(WidgetTester tester) async {
        await tester.scrollUntilVisible(game(), 200);
        await tester.pumpAndSettle();
        await tester.tap(game());
        await tester.pumpAndSettle();
      }

      testWidgets('a free player gets the paywall that names the game', (
        tester,
      ) async {
        await open(tester, runs: 3);
        await tapGame(tester);
        expect(find.byType(PremiumPaywallSheet), findsOneWidget);
        expect(find.text(appL10n.paywallLockedGame(title())), findsOneWidget);
        expect(gameCalls, ['available']);

        // Closing the paywall stays in the hub and starts nothing.
        Navigator.of(tester.element(find.byType(PremiumPaywallSheet))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(PremiumPaywallSheet), findsNothing);
        expect(gameCalls, ['available']);
        expect(tester.takeException(), isNull);
        await close(tester);
      });

      testWidgets('a purchase goes straight into the chosen game', (
        tester,
      ) async {
        final container = await open(tester, runs: 3);
        await tapGame(tester);
        expect(find.byType(PremiumPaywallSheet), findsOneWidget);
        container.read(premium.notifier).state = true;
        Navigator.of(
          tester.element(find.byType(PremiumPaywallSheet)),
        ).pop(true);
        await settleCityLaunch(tester);
        expect(find.byType(PremiumPaywallSheet), findsNothing);
        expect(gameCalls, ['available', 'start']);
        expect(find.byKey(const ValueKey('games-premium-badge')), findsNothing);
        expect(tester.takeException(), isNull);
        await close(tester);
      });

      testWidgets('an SBP browser handoff does not start the game', (
        tester,
      ) async {
        await open(tester, runs: 3);
        await tapGame(tester);
        Navigator.of(
          tester.element(find.byType(PremiumPaywallSheet)),
        ).pop(false);
        await tester.pumpAndSettle();
        expect(gameCalls, ['available']);
        expect(tester.takeException(), isNull);
        await close(tester);
      });

      testWidgets('Premium opens the game without the paywall', (tester) async {
        final container = await open(tester, runs: 3);
        container.read(premium.notifier).state = true;
        await tester.pumpAndSettle();
        await tapGame(tester);
        await settleCityLaunch(tester);
        expect(find.byType(PremiumPaywallSheet), findsNothing);
        expect(gameCalls, ['available', 'start']);
        expect(tester.takeException(), isNull);
        await close(tester);
      });

      testWidgets('a platform without the game shows no paywall', (
        tester,
      ) async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(gameChannel, (call) async {
              gameCalls.add(call.method);
              return call.method == 'available' ? false : null;
            });
        await open(tester, runs: 3);
        await tapGame(tester);
        expect(find.byType(PremiumPaywallSheet), findsNothing);
        expect(find.text(appL10n.gameUnavailable), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close(tester);
      });
    });
  }
}

class _UnavailableStore extends InAppPurchasePlatform {
  @override
  Future<bool> isAvailable() async => false;
}

class _CityBank extends QuestionsDataSource {
  _CityBank(this.bank);
  final List<Question> bank;
  @override
  Future<List<Question>> loadTickets(
    TicketCategory category, [
    String? lang,
  ]) async => bank;
}
