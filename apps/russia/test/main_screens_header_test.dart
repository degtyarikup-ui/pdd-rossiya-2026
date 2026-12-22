import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/achievement.dart';
import 'package:pdd_app/data/models/feed_item.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/models/streak.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/feed/widgets/feed_card.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_view.dart';
import 'package:pdd_app/presentation/screens/home/home_screen.dart';
import 'package:pdd_app/presentation/screens/profile/profile_screen.dart';
import 'package:pdd_app/presentation/screens/rating/rating_screen.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/presentation/widgets/app_navigation_shell.dart';
import 'package:pdd_app/presentation/widgets/app_tab_header.dart';
import 'package:pdd_app/presentation/widgets/notifications_bell_button.dart';
import 'package:pdd_app/presentation/widgets/question_voice_toggle.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _capture = bool.fromEnvironment('PDD_CAPTURE_HEADERS');

final _previewUser = UserProfile(
  id: 'yandex_42',
  provider: AuthProviderType.yandex,
  name: 'Сергей Дегтярик',
  email: 'sergei.degtyarick@yandex.by',
  useDefaultAvatar: true,
  createdAt: DateTime(2026, 1, 1),
);

const _previewStats = {
  'correctAnswers': 230,
  'answeredQuestions': 369,
  'wrongQuestions': 139,
  'passedTickets': 0,
  'totalQuestions': 800,
  'totalTickets': 40,
};

final _previewOverview = RatingOverview(
  week: '2026-W51',
  weekEndsAt: DateTime(2026, 12, 20, 23, 59),
  season: '2026-12',
  league: RatingLeague.byTier(2),
  peakLeague: 2,
  weekScore: 2048,
  cohort: const RatingCohort(
    week: '2026-W51',
    league: 2,
    total: 30,
    me: RatingEntry(
      rank: 6,
      score: 2048,
      name: 'Сергей Дегтярик',
      isMe: true,
      league: 2,
    ),
    top: [],
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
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
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  tearDown(() => updateAppLocale(const Locale('ru')));

  Future<void> snap(WidgetTester tester, GlobalKey key, String name) async {
    if (!_capture) return;
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('output/main-headers-preview/$name.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final reduced in [false, true]) {
    testWidgets(
      'Single pill on hold, cancel and rapid taps (reduced: $reduced)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final selections = <int>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: RepaintBoundary(
                key: key,
                child: StatefulBuilder(
                  builder: (context, setState) => AppNavigationShell(
                    selectedIndex: selections.lastOrNull ?? 0,
                    onSelected: (index) =>
                        setState(() => selections.add(index)),
                    items: mainNavigationItems,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final tabs = find.byType(NavigationDestination);
        final indicator = find.byKey(const ValueKey('navigation-selection'));
        final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(
          bar.overlayColor?.resolve({WidgetState.pressed}),
          Colors.transparent,
        );
        expect(
          Theme.of(tester.element(tabs.first)).splashFactory,
          NoSplash.splashFactory,
        );
        final games = tabs.at(1);
        final restingWidth = tester.getRect(games).width;
        final initial = tester.getRect(indicator);
        final touch = await tester.startGesture(tester.getCenter(games));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          tester.getRect(games).width,
          reduced ? restingWidth : lessThan(restingWidth),
        );
        expect(tester.getRect(indicator), initial);
        await snap(tester, key, 'nav_hold_$reduced');
        await touch.cancel();
        await tester.pumpAndSettle();
        expect(selections, isEmpty);
        expect(tester.getRect(games).width, restingWidth);

        final profileX = tester.getCenter(tabs.last).dx;
        await tester.tap(tabs.last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 65));
        final x = tester.getCenter(indicator).dx;
        expect(
          x,
          reduced ? profileX : inExclusiveRange(initial.center.dx, profileX),
        );
        await snap(tester, key, 'nav_slide_$reduced');
        await tester.tap(games);
        await tester.pumpAndSettle();
        expect(selections, [3, 1]);
        expect(
          tester.getCenter(indicator).dx,
          closeTo(tester.getCenter(games).dx, .01),
        );
        expect(tester.getRect(games).width, restingWidth);
        await snap(tester, key, 'nav_rest_$reduced');
      },
    );
  }

  testWidgets('The pill has no shadow and the backdrop starts at its top edge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
          child: RepaintBoundary(
            key: key,
            child: StatefulBuilder(
              builder: (context, setState) => AppNavigationShell(
                selectedIndex: selected,
                onSelected: (index) => setState(() => selected = index),
                items: mainNavigationItems,
                child: const ColoredBox(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.only(left: 10),
                    child: ColoredBox(
                      color: Colors.black,
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('navigation-pill'));
    final pill = tester.getRect(bar);
    expect(pill, const Rect.fromLTWH(20, 742, 350, 68));
    final decoration =
        tester.widget<DecoratedBox>(bar).decoration as ShapeDecoration;
    expect(decoration.shape, isA<StadiumBorder>());
    expect(decoration.shadows, isNull);
    final filter = tester.getRect(find.byType(BackdropFilter));
    expect(filter.top, pill.top);
    expect(filter.bottom, 844);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(key),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = (await image.toByteData())!;
      int red(int x, int y) => bytes.getUint8((image.width * y + x) * 4);
      final top = pill.top.toInt();
      // The black/white boundary is sharp above the bar. Both the tint and
      // the blur become visible in its left margin, then give way to the page.
      expect(red(9, top - 1), 255);
      expect(red(10, top - 1), 0);
      expect(red(9, top + 18), lessThan(252));
      expect(red(11, top + 18), greaterThan(red(16, top + 18)));
      expect(red(16, top + 18), lessThan(red(16, top + 38)));
      expect(red(16, 843), 248);
      image.dispose();
    });
    for (final index in [1, 2, 3, 0]) {
      final tab = find.byType(NavigationDestination).at(index);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(selected, index);
      expect(tester.getRect(bar), pill);
      final indicator = tester.getRect(
        find.byKey(const ValueKey('navigation-selection')),
      );
      expect(indicator.center.dx, closeTo(tester.getCenter(tab).dx, .01));
      expect(indicator.height, 56);
    }
  });

  testWidgets(
    'Training, Games, and Profile headers align pixel-for-pixel across tabs',
    (tester) async {
      updateAppLocale(const Locale('ru'));
      SharedPreferences.setMockInitialValues({
        'notification_prompt_shown': true,
        'home_exam_concept_index': 4,
      });
      final source = ProgressDataSource();
      await source.init();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<({Offset titleTopLeft, Offset bellTopLeft, Offset supportTopLeft})>
      measureScreen(Widget child, {int? selectedIndex}) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              progressDataSourceProvider.overrideWithValue(source),
              isAuthenticatedProvider.overrideWithValue(true),
              currentUserProvider.overrideWithValue(_previewUser),
              ratingOverviewProvider.overrideWithValue(_previewOverview),
              statsProvider.overrideWith((_) async => _previewStats),
              ticketsProvider.overrideWith((_) async => const []),
              favoriteQuestionsProvider.overrideWith((_) async => const []),
              unfinishedSessionProvider.overrideWith((_) async => null),
              achievementsProvider.overrideWith((_) async => const []),
              streakProvider.overrideWith((_) async => Streak.empty()),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, inner) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(top: 54, bottom: 21),
                  viewPadding: const EdgeInsets.only(top: 54, bottom: 21),
                  disableAnimations: true,
                ),
                child: inner!,
              ),
              home: selectedIndex == null
                  ? child
                  : AppNavigationShell(
                      selectedIndex: selectedIndex,
                      onSelected: (_) {},
                      desktopEnabled: false,
                      items: mainNavigationItems,
                      child: child,
                    ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final header = find.byType(AppTabHeader);
        expect(header, findsOneWidget);
        final bell = find.byType(NotificationsBellButton);
        final support = find.byType(SupportChatChromeButton);
        expect(bell, findsOneWidget);
        expect(support, findsOneWidget);
        expect(tester.getSize(bell), const Size(40, 40));
        expect(tester.getSize(support), const Size(40, 40));
        return (
          titleTopLeft: tester.getTopLeft(header),
          bellTopLeft: tester.getTopLeft(bell),
          supportTopLeft: tester.getTopLeft(support),
        );
      }

      final homeMetrics = await measureScreen(const HomeScreen());
      expect(find.byKey(const ValueKey('home-rating-pill')), findsNothing);
      expect(find.byKey(const ValueKey('home-rating-button')), findsOneWidget);

      final gamesMetrics = await measureScreen(
        GamesHubView(
          weekScore: 2048,
          leagueTier: 2,
          cohortRank: 6,
          premium: false,
          runsLoaded: true,
          runs: 3,
          onCity: () {},
          onTrafficController: () {},
          onSigns: () {},
          onCrossroads: () {},
          onParking: () {},
          onRoadSigns: () {},
          onViolator: () {},
          onDrive: () {},
          onLeaderboard: () {},
          onGarage: () {},
        ),
        selectedIndex: 1,
      );
      final profileMetrics = await measureScreen(
        const ProfileScreen(),
        selectedIndex: 3,
      );

      expect(homeMetrics.titleTopLeft, gamesMetrics.titleTopLeft);
      expect(homeMetrics.titleTopLeft, profileMetrics.titleTopLeft);
      expect(homeMetrics.bellTopLeft, gamesMetrics.bellTopLeft);
      expect(homeMetrics.bellTopLeft, profileMetrics.bellTopLeft);
      expect(homeMetrics.supportTopLeft, gamesMetrics.supportTopLeft);
      expect(homeMetrics.supportTopLeft, profileMetrics.supportTopLeft);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Home header buttons open Rating and Support screens', (
    tester,
  ) async {
    updateAppLocale(const Locale('ru'));
    SharedPreferences.setMockInitialValues({
      'notification_prompt_shown': true,
      'home_exam_concept_index': 4,
    });
    final source = ProgressDataSource();
    await source.init();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressDataSourceProvider.overrideWithValue(source),
          isAuthenticatedProvider.overrideWithValue(false),
          currentUserProvider.overrideWithValue(null),
          statsProvider.overrideWith((_) async => _previewStats),
          ticketsProvider.overrideWith((_) async => const []),
          favoriteQuestionsProvider.overrideWith((_) async => const []),
          unfinishedSessionProvider.overrideWith((_) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.byKey(const ValueKey('home-rating-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(RatingScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(RatingScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.byType(SupportChatChromeButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SupportChatScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Feed top pills share 40px height and align on one line on 390px phone',
    (tester) async {
      updateAppLocale(const Locale('ru'));
      SharedPreferences.setMockInitialValues({});
      final source = ProgressDataSource();
      await source.init();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const item = FeedItem(
        id: 'q-3-11',
        type: FeedItemType.ticketQuestion,
        badgeText: 'Билет 3 · Вопрос 11',
        questionText:
            'В каком случае водитель может начать обгон, если такой маневр на данном участке дороги не запрещен?',
        answers: [
          'Только если полоса, предназначенная для встречного движения, свободна на достаточном для обгона расстоянии',
          'Только если его транспортное средство никто не обгоняет',
          'В случае, если выполнены оба условия',
        ],
        correctAnswerIndex: 2,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressDataSourceProvider.overrideWithValue(source),
            isPremiumProvider.overrideWithValue(false),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, inner) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 54, bottom: 21),
                viewPadding: const EdgeInsets.only(top: 54, bottom: 21),
              ),
              child: inner!,
            ),
            home: Scaffold(
              body: FeedCard(
                item: item,
                voiceControl: const QuestionVoiceToggle(compact: true),
                isCurrent: false,
                voiceEnabled: false,
                onAutoNext: () {},
                onPrevious: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final limitText = appL10n.feedLimitRemaining(
        PremiumService.instance.remainingFreeCards,
        PremiumService.instance.dailyFreeLimit,
      );
      final badgeRect = tester.getRect(find.text('Билет 3 · Вопрос 11'));
      final timerRect = tester.getRect(find.byIcon(Icons.timer_outlined));
      final voiceRect = tester.getRect(find.byType(QuestionVoiceToggle));
      final limitRect = tester.getRect(find.text(limitText));

      expect(voiceRect.height, closeTo(40, 0.5));
      expect(voiceRect.top, closeTo(70, 0.5)); // 54 topInset + 16 spacingL
      // All 4 pills align vertically on the exact same single row on 390px phone.
      expect((badgeRect.center.dy - voiceRect.center.dy).abs(), lessThan(2));
      expect((timerRect.center.dy - voiceRect.center.dy).abs(), lessThan(2));
      expect((limitRect.center.dy - voiceRect.center.dy).abs(), lessThan(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Capture visual previews of all 4 main tabs (light & dark)', (
    tester,
  ) async {
    if (!_capture) return;
    updateAppLocale(const Locale('ru'));
    SharedPreferences.setMockInitialValues({
      'notification_prompt_shown': true,
      'home_exam_concept_index': 4,
    });
    final source = ProgressDataSource();
    await source.init();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final q = Question(
      id: 'ab-1',
      ticketNumber: 3,
      questionNumber: 11,
      question: 'Вопрос',
      answers: const [Answer(text: 'Да', isCorrect: true)],
      comment: '',
      pddPoints: const [],
    );

    final today = DateTime(2026, 12, 16);
    final previewStreak = Streak(
      current: 2,
      longest: 5,
      lastActiveDate: today,
      startDate: today.subtract(const Duration(days: 1)),
      activeDays: {today, today.subtract(const Duration(days: 1))},
    );

    for (final dark in [false, true]) {
      final suffix = dark ? 'dark' : 'light';
      final theme = dark ? AppTheme.darkTheme : AppTheme.lightTheme;

      Future<void> captureTab(String name, int? tabIndex, Widget child) async {
        final key = GlobalKey();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              progressDataSourceProvider.overrideWithValue(source),
              isAuthenticatedProvider.overrideWithValue(true),
              isPremiumProvider.overrideWithValue(false),
              currentUserProvider.overrideWithValue(_previewUser),
              ratingOverviewProvider.overrideWithValue(_previewOverview),
              statsProvider.overrideWith((_) async => _previewStats),
              ticketsProvider.overrideWith(
                (_) async => [
                  {
                    'questions': [q],
                  },
                ],
              ),
              favoriteQuestionsProvider.overrideWith((_) async => ['ab-1']),
              unfinishedSessionProvider.overrideWith((_) async => null),
              achievementsProvider.overrideWith(
                (_) async => const [
                  AchievementProgress(
                    id: AchievementId.game,
                    value: 600,
                    levels: AchievementThresholds.game,
                  ),
                  AchievementProgress(
                    id: AchievementId.trafficController,
                    value: 1000,
                    levels: AchievementThresholds.trafficController,
                  ),
                ],
              ),
              streakProvider.overrideWith((_) async => previewStreak),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, inner) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(top: 54, bottom: 21),
                  viewPadding: const EdgeInsets.only(top: 54, bottom: 21),
                  disableAnimations: true,
                ),
                child: inner!,
              ),
              home: RepaintBoundary(
                key: key,
                child: tabIndex == null
                    ? child
                    : AppNavigationShell(
                        selectedIndex: tabIndex,
                        onSelected: (_) {},
                        desktopEnabled: false,
                        items: mainNavigationItems,
                        child: child,
                      ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          for (final id in [
            'signs',
            'road_signs',
            'regulator',
            'crossroads',
            'violator',
            'parking',
            'drive',
            'city',
          ]) {
            await precacheImage(
              AssetImage('assets/images/games/hub_$id.webp'),
              tester.element(find.byType(MaterialApp)),
            );
          }
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await snap(tester, key, '${name}_$suffix');
      }

      await captureTab('01_training', null, const HomeScreen());
      await captureTab(
        '02_games',
        1,
        GamesHubView(
          weekScore: 2048,
          leagueTier: 2,
          cohortRank: 6,
          premium: false,
          runsLoaded: true,
          runs: 3,
          onCity: () {},
          onTrafficController: () {},
          onSigns: () {},
          onCrossroads: () {},
          onParking: () {},
          onRoadSigns: () {},
          onViolator: () {},
          onDrive: () {},
          onLeaderboard: () {},
          onGarage: () {},
        ),
      );
      await captureTab(
        '03_feed',
        2,
        Builder(
          builder: (context) => Scaffold(
            backgroundColor: AppColors.of(context).homeScreenBackground,
            body: FeedCard(
              item: const FeedItem(
                id: 'q-3-11',
                type: FeedItemType.ticketQuestion,
                badgeText: 'Билет 3 · Вопрос 11',
                questionText:
                    'В каком случае водитель может начать обгон, если такой маневр на данном участке дороги не запрещен?',
                answers: [
                  'Только если полоса, предназначенная для встречного движения, свободна на достаточном для обгона расстоянии',
                  'Только если его транспортное средство никто не обгоняет',
                  'В случае, если выполнены оба условия',
                ],
                correctAnswerIndex: 2,
              ),
              voiceControl: const QuestionVoiceToggle(compact: true),
              isCurrent: false,
              voiceEnabled: false,
              onAutoNext: () {},
              onPrevious: () {},
            ),
          ),
        ),
      );
      await captureTab('04_profile', 3, const ProfileScreen());
    }
    await tester.pumpWidget(const SizedBox());
  });
}
