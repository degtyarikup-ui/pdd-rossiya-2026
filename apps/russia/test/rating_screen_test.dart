import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/config/school_pilot.dart';
import 'package:pdd_app/data/services/school_group_route.dart';
import 'package:pdd_app/data/services/school_group_service.dart';
import 'package:pdd_app/data/services/school_login_route.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/rating_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_view.dart';
import 'package:pdd_app/presentation/screens/profile/profile_screen.dart';
import 'package:pdd_app/presentation/screens/rating/leagues_screen.dart';
import 'package:pdd_app/presentation/screens/rating/rating_results_sheet.dart';
import 'package:pdd_app/presentation/screens/rating/rating_screen.dart';
import 'package:pdd_app/presentation/screens/school_group_screen.dart';
import 'package:pdd_app/presentation/screens/settings/settings_screen.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testUser = UserProfile(
    id: 'user_1',
    name: 'Никита',
    email: 'n@example.com',
    provider: AuthProviderType.google,
    createdAt: DateTime(2026, 12, 1),
  );

  RatingOverview sampleOverview({
    String? schoolGroupId,
    int total = 12,
    int myRank = 2,
    int tier = 3,
    int peakLeague = 4,
    int promoteCount = 3,
    int demoteCount = 2,
  }) => RatingOverview(
    week: '2026-W50',
    weekEndsAt: DateTime.now().add(const Duration(days: 2, hours: 5)),
    season: '2026-12',
    seasonEndsAt: DateTime.now().add(const Duration(days: 20)),
    league: RatingLeague.byTier(tier),
    peakLeague: peakLeague,
    weekScore: 3000 - myRank * 100,
    unlockedPaints: peakLeague >= 4 ? const ['carbon'] : const [],
    cohort: RatingCohort(
      week: '2026-W50',
      league: tier,
      endsAt: DateTime.now().add(const Duration(days: 2, hours: 5)),
      total: total,
      zones: RatingZones(promoteCount: promoteCount, demoteCount: demoteCount),
      top: [
        for (var i = 1; i <= total; i++)
          RatingEntry(
            rank: i,
            name: i == myRank ? 'Никита' : 'Участник $i',
            score: 3000 - i * 100,
            league: tier,
            isMe: i == myRank,
            isPremium: i == 1,
          ),
      ],
      me: RatingEntry(
        rank: myRank,
        name: 'Никита',
        score: 3000 - myRank * 100,
        league: tier,
        isMe: true,
      ),
    ),
    schoolGroupId: schoolGroupId,
  );

  RatingSchoolBoard sampleSchool() => const RatingSchoolBoard(
    inGroup: true,
    group: RatingSchoolGroupMeta(
      id: 'grp_1',
      name: 'Группа 12-А',
      school: 'Автошкола Старт',
      instructor: 'Иван Петров',
    ),
    total: 4,
    top: [
      RatingEntry(rank: 1, name: 'Никита', score: 1420, league: 3, isMe: true),
      RatingEntry(rank: 2, name: 'Олег', score: 1120, league: 2),
      RatingEntry(rank: 3, name: 'Алина', score: 940, league: 2),
      RatingEntry(rank: 4, name: 'Илья', score: 610, league: 1),
    ],
    me: RatingEntry(
      rank: 1,
      name: 'Никита',
      score: 1420,
      league: 3,
      isMe: true,
    ),
  );

  Widget wrapApp(
    Widget child, {
    UserProfile? user,
    RatingService? ratingService,
    Locale locale = const Locale('ru'),
    double textScale = 1.0,
    ThemeData? theme,
  }) {
    updateAppLocale(locale);
    return ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => user),
        if (ratingService != null)
          ratingServiceProvider.overrideWith((ref) {
            ratingService.addListener(ref.notifyListeners);
            ref.onDispose(
              () => ratingService.removeListener(ref.notifyListeners),
            );
            return ratingService;
          }),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme ?? AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: widget!,
        ),
        home: child,
      ),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => updateAppLocale(const Locale('ru')));

  test('Store manifests exclude school links and preserve ordinary login', () {
    for (final path in [
      'android/app/src/main/AndroidManifest.xml',
      'ios/Runner/Runner.entitlements',
    ]) {
      final config = File(path).readAsStringSync();
      expect(config, isNot(contains('schools.pdd-drive.app')));
      expect(config, isNot(contains('join.pdd-drive.app')));
      expect(
        config,
        contains(
          path.startsWith('android')
              ? 'android:host="oauth"'
              : 'oauth.yandex.ru',
        ),
      );
    }
  });

  if (!schoolPilotEnabled) {
    testWidgets('Disabled pilot ignores cached school and blocks invitations', (
      tester,
    ) async {
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(schoolGroupId: 'grp_1'),
          school: sampleSchool(),
        );
      addTearDown(service.disposeService);
      await tester.pumpWidget(
        wrapApp(
          const RatingScreen(initialTab: 1),
          user: testUser,
          ratingService: service,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingTabSchool), findsNothing);
      expect(find.text('Автошкола Старт'), findsNothing);
      expect(await service.fetchSchool(), isNull);
      expect(SchoolLoginRoute.parse('a' * 64, 'b' * 64), isNull);
      expect(
        SchoolGroupRoute.fromLink(Uri.https('join.pdd-drive.app', '/student/')),
        isNull,
      );
      expect(SchoolGroupRoute.parse('my'), isNull);
      await expectLater(
        schoolGroupRequest('mine', {}),
        throwsA(isA<SchoolGroupError>()),
      );
    });
  }

  testWidgets('Guest sees clean sign-in invitation with no rules or tabs', (
    tester,
  ) async {
    await tester.pumpWidget(wrapApp(const RatingScreen(), user: null));
    await tester.pumpAndSettle();

    expect(find.text(appL10n.ratingGuestTitle), findsOneWidget);
    expect(find.text(appL10n.ratingSignInAction), findsOneWidget);
    expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
    expect(find.text(appL10n.ratingRulesTitle), findsNothing);
    expect(find.text(appL10n.ratingTabLeague), findsNothing);
    expect(find.text(appL10n.ratingTabSeason), findsNothing);
  });

  testWidgets(
    'Signed-in RatingScreen has no Season/Rules/duplicates, opens Leagues sheet, and supports School tab',
    (tester) async {
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(schoolGroupId: 'grp_1'),
          school: sampleSchool(),
        );
      addTearDown(service.disposeService);

      await tester.pumpWidget(
        wrapApp(const RatingScreen(), user: testUser, ratingService: service),
      );
      await tester.pumpAndSettle();

      // Only League & School tabs exist; Season tab and Rules button are gone.
      expect(find.text(appL10n.ratingTabLeague), findsOneWidget);
      expect(find.text(appL10n.ratingTabSchool), findsOneWidget);
      expect(find.text(appL10n.ratingTabSeason), findsNothing);
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      expect(find.byKey(const ValueKey('rating-share-button')), findsOneWidget);

      // No duplicated stats bar (no "Сегодня", "Комбо", "за неделю").
      expect(find.text(appL10n.ratingMetricCombo), findsNothing);
      expect(find.text(appL10n.ratingWeekScoreLabel), findsNothing);
      expect(find.text(appL10n.streakCalendarToday), findsNothing);

      // Self-explanatory league zones naming destination leagues.
      expect(
        find.text(appL10n.ratingPromoteToLeague(LeagueStyle.localizedName(4))),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingDemoteToLeague(LeagueStyle.localizedName(2))),
        findsOneWidget,
      );
      expect(find.text('Участник 1'), findsOneWidget);
      expect(find.byIcon(Icons.verified_rounded), findsNothing);

      expect(find.text(appL10n.ratingResultPlace(2, 12)), findsOneWidget);
      expect(find.text(appL10n.ratingWeeklyPointsHeader), findsOneWidget);
      expect(find.text(appL10n.ratingLeaguesAction), findsOneWidget);

      // The whole league summary opens the details in one tap.
      await tester.tap(find.byKey(const ValueKey('rating-leagues-card')));
      await tester.pumpAndSettle();
      expect(find.byType(LeaguesScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('leagues-hero-card')), findsOneWidget);
      expect(find.text(LeagueStyle.localizedName(6)), findsOneWidget);
      expect(find.text(appL10n.ratingLeagueHereBadge), findsOneWidget);
      for (final paint in [
        appL10n.gamePaintCarbon,
        appL10n.gamePaintGoldMetallic,
        appL10n.gamePaintRuby,
      ]) {
        expect(
          find.text(appL10n.ratingLeagueGarageReward(paint)),
          findsOneWidget,
        );
      }
      Navigator.of(tester.element(find.byType(LeaguesScreen))).pop();
      await tester.pumpAndSettle();

      // School has its own ordering. Sharing a *league* rank here would be misleading.
      await tester.tap(find.text(appL10n.ratingTabSchool));
      await tester.pumpAndSettle();
      expect(find.text('Группа 12-А'), findsOneWidget);
      expect(find.text('Олег'), findsOneWidget);
      expect(find.text(appL10n.ratingModeMonth), findsNothing);
      expect(find.byKey(const ValueKey('rating-share-button')), findsNothing);
      expect(find.byKey(const ValueKey('rating-leagues-card')), findsNothing);
      await tester.tap(find.text(appL10n.ratingTabLeague));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rating-share-button')), findsOneWidget);
      // Legacy initialTab: 2 safely opens My Group (clamped to index 1).
      await tester.pumpWidget(
        wrapApp(
          const RatingScreen(key: ValueKey('legacy'), initialTab: 2),
          user: testUser,
          ratingService: service,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Группа 12-А'), findsOneWidget);
    },
  );

  testWidgets(
    'Last week’s school rows are not shown as current while refreshing',
    (tester) async {
      final school = sampleSchool();
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(schoolGroupId: 'grp_1'),
          school: RatingSchoolBoard(
            inGroup: true,
            group: school.group,
            top: school.top,
            me: school.me,
            week: '2026-W49',
          ),
        );
      addTearDown(service.disposeService);
      await tester.pumpWidget(
        wrapApp(
          const RatingScreen(initialTab: 1),
          user: testUser,
          ratingService: service,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Группа 12-А'), findsOneWidget);
      expect(find.text('Олег'), findsNothing);
      expect(find.text(appL10n.gameRatingReload), findsOneWidget);
      expect(find.text(appL10n.ratingSchoolEmpty), findsNothing);
      service.setBoardsForTest(school: school);
      await tester.pumpAndSettle();
      expect(find.text('Олег'), findsOneWidget);
      expect(find.text(appL10n.gameRatingReload), findsNothing);
    },
  );

  testWidgets(
    'Floating self pill appears when user row is off-screen and hides after jumping to self',
    (tester) async {
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(
            total: 25,
            myRank: 20,
            tier: 2,
            peakLeague: 2,
            promoteCount: 8,
            demoteCount: 0,
          ),
        );
      addTearDown(service.disposeService);

      await tester.pumpWidget(
        wrapApp(const RatingScreen(), user: testUser, ratingService: service),
      );
      await tester.pumpAndSettle();

      // No tab bar when user is not in a driving school.
      expect(find.text(appL10n.ratingTabLeague), findsNothing);
      expect(find.text(appL10n.ratingTabSchool), findsNothing);

      final shortcut = find.byKey(const ValueKey('rating-floating-me'));
      expect(shortcut, findsOneWidget);
      expect(
        find.descendant(
          of: shortcut,
          matching: find.byIcon(Icons.arrow_downward_rounded),
        ),
        findsOneWidget,
      );
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      expect(shortcut, findsNothing);
      expect(find.text(appL10n.gameRatingYou).hitTestable(), findsOneWidget);

      // Change the current player to the leader while the list is still near
      // the bottom. A podium built in a separate lazy sliver lost its target.
      service.setBoardsForTest(overview: sampleOverview(total: 25, myRank: 1));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: shortcut,
          matching: find.byIcon(Icons.arrow_upward_rounded),
        ),
        findsOneWidget,
      );
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      expect(shortcut, findsNothing);
      expect(find.text(appL10n.gameRatingYou).hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'Empty week state provides 1-tap Solve a ticket and Play actions',
    (tester) async {
      var openedTickets = false;
      var openedGames = false;
      final emptyService = RatingService.forTesting()
        ..setBoardsForTest(
          overview: RatingOverview(
            week: '2026-W50',
            season: '2026-12',
            league: RatingLeague.byTier(1),
            peakLeague: 1,
            cohort: const RatingCohort(week: '2026-W50', league: 1, total: 0),
          ),
        );
      addTearDown(emptyService.disposeService);

      await tester.pumpWidget(
        wrapApp(
          RatingScreen(
            onOpenTickets: () => openedTickets = true,
            onOpenGames: () => openedGames = true,
          ),
          user: testUser,
          ratingService: emptyService,
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LeagueEmblem), findsOneWidget);
      expect(find.text(appL10n.ratingStartWeekTitle), findsOneWidget);
      expect(find.text(appL10n.ratingCohortJoinHint), findsOneWidget);
      expect(find.byKey(const ValueKey('rating-floating-me')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('rating-start-tickets')));
      await tester.pumpAndSettle();
      expect(openedTickets, isTrue);

      await tester.tap(find.byKey(const ValueKey('rating-start-games')));
      await tester.pumpAndSettle();
      expect(openedGames, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RatingScreen and Leagues sheet handle 2.0x text scale across ru, en, kk without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 620);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final locale in const [Locale('ru'), Locale('en'), Locale('kk')]) {
        final service = RatingService.forTesting()
          ..setBoardsForTest(
            overview: sampleOverview(tier: 5, peakLeague: 5, myRank: 11),
          );
        addTearDown(service.disposeService);

        await tester.pumpWidget(
          wrapApp(
            const RatingScreen(),
            user: testUser,
            ratingService: service,
            locale: locale,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(appL10n.ratingTabSchool), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('rating-leagues-card')));
        await tester.pumpAndSettle();
        expect(find.byType(LeaguesScreen), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('league-card-6')),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        expect(tester.takeException(), isNull);
        Navigator.of(tester.element(find.byType(LeaguesScreen))).pop();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'RatingScreen handles small cohort with adjacent promote/demote zones',
    (tester) async {
      final adjacentService = RatingService.forTesting()
        ..setBoardsForTest(
          overview: RatingOverview(
            week: '2026-W50',
            season: '2026-12',
            league: RatingLeague.byTier(3),
            peakLeague: 3,
            cohort: const RatingCohort(
              week: '2026-W50',
              league: 3,
              total: 4,
              zones: RatingZones(promoteCount: 2, demoteCount: 2),
              top: [
                RatingEntry(rank: 1, name: 'Первый', score: 900, league: 3),
                RatingEntry(rank: 2, name: 'Второй', score: 800, league: 3),
                RatingEntry(rank: 3, name: 'Третий', score: 200, league: 3),
                RatingEntry(rank: 4, name: 'Четвёртый', score: 100, league: 3),
              ],
            ),
          ),
        );
      addTearDown(adjacentService.disposeService);

      await tester.pumpWidget(
        wrapApp(
          const RatingScreen(),
          user: testUser,
          ratingService: adjacentService,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(appL10n.ratingPromoteToLeague(LeagueStyle.localizedName(4))),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingDemoteToLeague(LeagueStyle.localizedName(2))),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Server cutoffs split rank 2 and rank 3, not the whole top three',
    (tester) async {
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(
            tier: 4,
            total: 9,
            promoteCount: 2,
            demoteCount: 0,
            myRank: 4,
          ),
        );
      addTearDown(service.disposeService);
      await tester.pumpWidget(
        wrapApp(const RatingScreen(), user: testUser, ratingService: service),
      );
      await tester.pumpAndSettle();
      final boundary = find.text(
        appL10n.ratingPromoteToLeague(appL10n.ratingLeagueInstructor),
      );
      final y = tester.getCenter(boundary).dy;
      expect(tester.getCenter(find.text('Участник 2')).dy, lessThan(y));
      expect(tester.getCenter(find.text('Участник 3')).dy, greaterThan(y));
      expect(find.text('1–2'), findsOneWidget);

      service.setBoardsForTest(
        overview: sampleOverview(
          tier: 4,
          total: 2,
          promoteCount: 0,
          demoteCount: 0,
        ),
      );
      await tester.pumpAndSettle();
      expect(boundary, findsNothing);
      expect(
        find.text(appL10n.ratingDemoteToLeague(appL10n.ratingLeagueConfident)),
        findsNothing,
      );
      expect(find.text(appL10n.ratingResultPlace(2, 2)), findsOneWidget);

      service.setBoardsForTest(
        overview: sampleOverview(
          tier: 6,
          total: 10,
          myRank: 9,
          promoteCount: 0,
          demoteCount: 2,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('9–10'), findsOneWidget);
      expect(
        find.text(appL10n.ratingDemoteToLeague(appL10n.ratingLeagueInstructor)),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingPromoteToLeague(appL10n.ratingLeagueLegend)),
        findsNothing,
      );
      expect(find.text(appL10n.ratingResultPlace(9, 10)), findsOneWidget);
    },
  );

  testWidgets(
    'An incomplete board never resets an existing score or invents a rank',
    (tester) async {
      final data = sampleOverview();
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: data.copyWith(cohort: const RatingCohort()),
        );
      addTearDown(service.disposeService);
      await tester.pumpWidget(
        wrapApp(const RatingScreen(), user: testUser, ratingService: service),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(appL10n.gamesWeeklyScore(data.weekScore)),
        findsOneWidget,
      );
      expect(find.text(appL10n.ratingStartWeekTitle), findsNothing);
      expect(find.text(appL10n.gameRatingReload), findsOneWidget);
      await tester.tap(find.text(appL10n.gameRatingReload));
      await tester.pumpAndSettle();

      service.setBoardsForTest(
        overview: data.copyWith(
          cohort: RatingCohort(league: 3, total: 12, me: data.cohort.me),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.gameRatingYou), findsOneWidget);
      expect(find.text(appL10n.ratingResultPlace(2, 12)), findsOneWidget);
      expect(find.byKey(const ValueKey('rating-floating-me')), findsNothing);

      service.setBoardsForTest(
        overview: data.copyWith(
          cohort: RatingCohort(league: 3, total: 12, top: data.cohort.top),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingResultPlace(2, 12)), findsOneWidget);
      expect(find.text(appL10n.gameRatingYou), findsOneWidget);

      service.setBoardsForTest(
        overview: data.copyWith(
          cohort: const RatingCohort(
            league: 3,
            total: 1,
            top: [RatingEntry(rank: 1, name: 'Никита', score: 0, isMe: true)],
          ),
          weekScore: 0,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingResultPlace(1, 1)), findsNothing);
      expect(find.text(appL10n.ratingStartWeekTitle), findsOneWidget);
    },
  );

  testWidgets('Old, stale and missing data are distinct from a new week', (
    tester,
  ) async {
    await initAppDateFormatting();
    final service = RatingService.forTesting();
    addTearDown(service.disposeService);
    await tester.pumpWidget(
      wrapApp(const RatingScreen(), user: testUser, ratingService: service),
    );
    await tester.pumpAndSettle();
    expect(find.text(appL10n.gameRatingUnavailable), findsOneWidget);
    expect(find.text(appL10n.ratingStartWeekTitle), findsNothing);

    final sample = sampleOverview();
    service.setBoardsForTest(
      overview: sample.copyWith(
        stale: true,
        fetchedAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(appL10n.gameRatingReload), findsOneWidget);
    expect(find.text('Участник 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('rating-share-button')), findsNothing);
    expect(
      find.text(appL10n.ratingPromoteToLeague(appL10n.ratingLeaguePro)),
      findsNothing,
    );

    service.setBoardsForTest(
      overview: RatingOverview(
        week: sample.week,
        weekEndsAt: DateTime.now().subtract(const Duration(hours: 1)),
        season: sample.season,
        league: sample.league,
        peakLeague: sample.peakLeague,
        cohort: sample.cohort,
        unlockedPaints: sample.unlockedPaints,
        stale: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Участник 1'), findsNothing);
    expect(find.text(appL10n.gameRatingUnavailable), findsOneWidget);
    expect(find.byKey(const ValueKey('rating-share-button')), findsNothing);
    expect(find.text(appL10n.ratingStartWeekTitle), findsNothing);
    expect(find.text(appL10n.ratingResultPlace(2, 12)), findsNothing);
    await tester.tap(find.text(appL10n.ratingLeaguesAction));
    await tester.pumpAndSettle();
    expect(find.byType(LeaguesScreen), findsOneWidget);
    expect(find.text(appL10n.ratingLeagueRankUnavailable), findsOneWidget);
    expect(
      find.text(appL10n.ratingLeagueGarageReward(appL10n.gamePaintCarbon)),
      findsOneWidget,
    );
  });

  testWidgets(
    'RatingResultsSheet shows newly unlocked league Garage paints on weekly promotion',
    (tester) async {
      updateAppLocale(const Locale('ru'));
      var acked = <String>[];
      final items = const [
        RatingPendingResult(
          id: 'week:2026-W49',
          kind: 'week',
          week: '2026-W49',
          oldLeague: 2,
          newLeague: 3,
          outcome: 'promoted',
          rank: 1,
          total: 30,
          score: 1540,
          unlockedPaints: [],
          newPaints: [],
        ),
        RatingPendingResult(
          id: 'week:2026-W50',
          kind: 'week',
          week: '2026-W50',
          oldLeague: 3,
          newLeague: 4,
          outcome: 'promoted',
          rank: 2,
          total: 30,
          score: 2100,
          unlockedPaints: ['carbon'],
          newPaints: ['carbon'],
        ),
        RatingPendingResult(
          id: 'week:2026-W51',
          kind: 'week',
          week: '2026-W51',
          oldLeague: 4,
          newLeague: 5,
          outcome: 'promoted',
          rank: 1,
          total: 30,
          score: 2900,
          unlockedPaints: ['gold_metallic', 'carbon'],
          newPaints: ['gold_metallic'],
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RatingResultsSheet(
              results: items,
              onAck: (ids) async {
                acked = ids;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Slide 0: promotion 2 -> 3 has no paint yet.
      expect(find.text(appL10n.ratingResultWeekTitle), findsOneWidget);
      expect(
        find.text(appL10n.ratingResultPromoted(appL10n.ratingLeagueConfident)),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintCarbon)),
        findsNothing,
      );

      await tester.tap(find.text(appL10n.ratingResultContinue));
      await tester.pumpAndSettle();

      // Slide 1: promotion 3 -> 4 unlocks Carbon.
      expect(
        find.text(appL10n.ratingResultPromoted(appL10n.ratingLeaguePro)),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintCarbon)),
        findsOneWidget,
      );
      expect(
        find.text(
          appL10n.ratingResultPaintUnlocked(appL10n.gamePaintGoldMetallic),
        ),
        findsNothing,
      );

      await tester.tap(find.text(appL10n.ratingResultContinue));
      await tester.pumpAndSettle();

      // Slide 2: promotion 4 -> 5 shows only the new paint (Gold Metallic), not Carbon again.
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintCarbon)),
        findsNothing,
      );
      expect(
        find.text(
          appL10n.ratingResultPaintUnlocked(appL10n.gamePaintGoldMetallic),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text(appL10n.ratingResultContinue));
      await tester.pumpAndSettle();
      expect(acked, ['week:2026-W49', 'week:2026-W50', 'week:2026-W51']);
    },
  );

  testWidgets(
    'RatingResultsSheet.show acknowledges only viewed slides if dismissed early',
    (tester) async {
      updateAppLocale(const Locale('ru'));
      var acked = <String>[];
      final items = const [
        RatingPendingResult(
          id: 'week:2026-W49',
          kind: 'week',
          week: '2026-W49',
          oldLeague: 4,
          newLeague: 5,
          outcome: 'promoted',
          rank: 1,
          total: 30,
          score: 1800,
        ),
        RatingPendingResult(
          id: 'week:2026-W50',
          kind: 'week',
          week: '2026-W50',
          oldLeague: 5,
          newLeague: 6,
          outcome: 'promoted',
          rank: 1,
          total: 30,
          score: 2600,
        ),
      ];

      late BuildContext rootContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) {
              rootContext = ctx;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );

      final showFuture = RatingResultsSheet.show(
        rootContext,
        items,
        onAck: (ids) async {
          acked = ids;
          return true;
        },
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingResultWeekTitle), findsOneWidget);

      // Close on slide 0 before seeing slide 1: only first result should be acked.
      Navigator.of(rootContext).pop();
      await showFuture;
      await tester.pumpAndSettle();
      expect(acked, ['week:2026-W49']);
    },
  );

  testWidgets(
    'GamesHubView unlocks City with fuelBoostUntil and exposes rank semantics in rating button',
    (tester) async {
      final handle = tester.ensureSemantics();
      updateAppLocale(const Locale('ru'));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: GamesHubView(
            weekScore: 1420,
            leagueTier: 4,
            cohortRank: 3,
            fuelBoostUntil: DateTime.now().add(
              const Duration(hours: 12, minutes: 30),
            ),
            premium: false,
            runsLoaded: true,
            hasPendingRun: false,
            runs: 0,
            onCity: () {},
            onTrafficController: () {},
            onSigns: () {},
            onCrossroads: () {},
            onParking: () {},
            onLeaderboard: () {},
            onGarage: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rating = find.byKey(const ValueKey('games-leaderboard'));
      expect(rating, findsOneWidget);
      expect(tester.getSemantics(rating).label, contains('#3'));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('games-card-city')),
          matching: find.byKey(const ValueKey('games-premium-badge')),
        ),
        findsNothing,
      );
      expect(find.text(appL10n.ratingFuelBoostBadge(12)), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets(
    'UserAvatar renders clean circular avatars without decorative frames',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Row(
            children: [
              UserAvatar(useDefault: true, leagueTier: 2),
              UserAvatar(useDefault: true, leagueTier: 5),
            ],
          ),
        ),
      );
      expect(find.byType(Container), findsNothing);
      expect(find.byType(ClipOval), findsNWidgets(2));
    },
  );

  testWidgets('My driving school entry moved from Profile to Settings', (
    tester,
  ) async {
    final progress = ProgressDataSource();
    await progress.init();
    Widget wrapWithProgress(Widget child) => ProviderScope(
      overrides: [
        progressDataSourceProvider.overrideWithValue(progress),
        currentUserProvider.overrideWith((ref) => testUser),
        achievementsProvider.overrideWith((_) async => const []),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: widget!,
        ),
        home: child,
      ),
    );

    await tester.pumpWidget(wrapWithProgress(const ProfileScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(appL10n.studentSchoolTitle), findsNothing);
    expect(find.text(testUser.name), findsOneWidget);
    expect(find.text(appL10n.ratingTitle), findsNothing);

    await tester.pumpWidget(wrapWithProgress(const SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final schoolTile = find.byKey(const ValueKey('settings-school-tile'));
    if (!schoolPilotEnabled) {
      expect(schoolTile, findsNothing);
      expect(find.text(appL10n.studentSchoolTitle), findsNothing);
      return;
    }
    expect(schoolTile, findsOneWidget);
    expect(find.text(appL10n.studentSchoolTitle), findsOneWidget);

    await tester.ensureVisible(schoolTile);
    await tester.tap(schoolTile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SchoolGroupScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  const capturePreview = bool.fromEnvironment('PDD_CAPTURE_RATING');
  testWidgets(
    'Capture real Flutter rating previews when PDD_CAPTURE_RATING=true',
    (tester) async {
      if (!capturePreview) return;
      final onest = FontLoader(AppTheme.fontFamily);
      for (final file in const [
        'assets/fonts/Onest-Regular.ttf',
        'assets/fonts/Onest-Medium.ttf',
        'assets/fonts/Onest-SemiBold.ttf',
        'assets/fonts/Onest-Bold.ttf',
        'assets/fonts/Onest-ExtraBold.ttf',
      ]) {
        onest.addFont(rootBundle.load(file));
      }
      await onest.load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Future<void> snap(GlobalKey key, String name) async {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('output/rating-preview/$name.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      const names = [
        'Александр Хохлов',
        'Виолетта Морс',
        'Михаил Соколов',
        'Антон Иванов',
        'Анна Смирнова',
        'Алексей Курочкин',
        'Андрей Волков',
        'Дарья Козлова',
        'Сергей Петров',
        'Елена Морозова',
        'Дмитрий Новиков',
        'Ольга Фёдорова',
        'Максим Егоров',
        'Полина Орлова',
        'Артём Павлов',
        'Никита Семёнов',
        'Ирина Шах',
        'Кирилл Захаров',
        'Мария Васильева',
        'Илья Макаров',
      ];
      final midOverview = RatingOverview(
        week: '2026-W50',
        weekEndsAt: DateTime.now().add(const Duration(days: 3, hours: 14)),
        season: '2026-12',
        league: RatingLeague.byTier(2),
        peakLeague: 2,
        weekScore: 580,
        cohort: RatingCohort(
          week: '2026-W50',
          league: 2,
          endsAt: DateTime.now().add(const Duration(days: 3, hours: 14)),
          total: names.length,
          zones: const RatingZones(promoteCount: 5, demoteCount: 0),
          top: [
            for (var i = 0; i < names.length; i++)
              RatingEntry(
                rank: i + 1,
                name: names[i],
                score: 2420 - i * 115,
                league: 2,
                isMe: i == 16,
              ),
          ],
          me: RatingEntry(
            rank: 17,
            name: names[16],
            score: 2420 - 16 * 115,
            league: 2,
            isMe: true,
          ),
        ),
      );

      final service = RatingService.forTesting()
        ..setBoardsForTest(overview: midOverview);
      addTearDown(service.disposeService);

      Future<void> precacheVisuals(GlobalKey key) async {
        final ctx = key.currentContext!;
        await tester.runAsync(() async {
          await Future.wait([
            for (var t = 1; t <= 6; t++)
              for (final width in const [96, 512])
                precacheImage(
                  ResizeImage(
                    AssetImage(LeagueStyle.assetPath(t)),
                    width: width,
                  ),
                  ctx,
                ),
            precacheImage(
              const ResizeImage(
                AssetImage('assets/images/default_avatar.webp'),
                width: 192,
              ),
              ctx,
            ),
          ]);
        });
        await tester.pumpAndSettle();
      }

      // 1. Light theme with floating "You" pill
      final k1 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: k1,
          child: wrapApp(
            const RatingScreen(),
            user: testUser,
            ratingService: service,
            theme: AppTheme.lightTheme,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await precacheVisuals(k1);
      await snap(k1, 'rating_light_mid');

      // 2. Details and the six leagues, light theme.
      await tester.tap(find.byKey(const ValueKey('rating-leagues-card')));
      await tester.pumpAndSettle();
      await snap(k1, 'rating_light_leagues_top');
      Navigator.of(tester.element(find.byType(LeaguesScreen))).pop();
      await tester.pumpAndSettle();

      // 3. Dark theme with floating "You" pill & dark Leagues screen
      final k2 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: k2,
          child: wrapApp(
            const RatingScreen(),
            user: testUser,
            ratingService: service,
            theme: AppTheme.darkTheme,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await precacheVisuals(k2);
      await snap(k2, 'rating_dark_mid');
      await tester.tap(find.byKey(const ValueKey('rating-leagues-card')));
      await tester.pumpAndSettle();
      await snap(k2, 'rating_dark_leagues_top');
      Navigator.of(tester.element(find.byType(LeaguesScreen))).pop();
      await tester.pumpAndSettle();

      // 4. Empty week state
      final emptySvc = RatingService.forTesting()
        ..setBoardsForTest(
          overview: RatingOverview(
            week: '2026-W50',
            weekEndsAt: DateTime.now().add(const Duration(days: 5, hours: 2)),
            season: '2026-12',
            league: RatingLeague.byTier(1),
            peakLeague: 1,
            cohort: const RatingCohort(week: '2026-W50', league: 1, total: 0),
          ),
        );
      addTearDown(emptySvc.disposeService);
      final k3 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: k3,
          child: wrapApp(
            const RatingScreen(),
            user: testUser,
            ratingService: emptySvc,
            theme: AppTheme.lightTheme,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await precacheVisuals(k3);
      await snap(k3, 'rating_light_empty');
    },
  );
}
