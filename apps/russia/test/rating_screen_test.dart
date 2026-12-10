import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/rating_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_view.dart';
import 'package:pdd_app/presentation/screens/profile/profile_screen.dart';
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

  RatingOverview sampleOverview({String? schoolGroupId}) => RatingOverview(
    week: '2026-W50',
    weekEndsAt: DateTime.now().add(const Duration(days: 2, hours: 5)),
    season: '2026-12',
    seasonEndsAt: DateTime.now().add(const Duration(days: 20)),
    league: RatingLeague.byTier(3),
    peakLeague: 4,
    bestSeasonRank: 7,
    weekScore: 1420,
    seasonScore: 5300,
    medals: const RatingMedals(gold: 2, silver: 1, bronze: 1),
    unlockedPaints: const ['gold_metallic', 'carbon'],
    fuelBoostUntil: DateTime.now().add(const Duration(hours: 18)),
    daily: const RatingDailySummary(
      day: '2026-12-07',
      totalPoints: 720,
      gamePoints: 500,
      studyPoints: 220,
      gameRunsToday: 2,
      currentRunMultiplier: 1.0,
      comboDone: true,
    ),
    cohort: RatingCohort(
      week: '2026-W50',
      league: 3,
      endsAt: DateTime.now().add(const Duration(days: 2, hours: 5)),
      total: 12,
      zones: const RatingZones(promoteCount: 3, demoteCount: 2),
      top: [
        for (var i = 1; i <= 12; i++)
          RatingEntry(
            rank: i,
            name: i == 2 ? 'Никита' : 'Участник $i',
            score: 2000 - i * 100,
            league: 3,
            isMe: i == 2,
            isPremium: i == 1,
          ),
      ],
      me: const RatingEntry(
        rank: 2,
        name: 'Никита',
        score: 1800,
        league: 3,
        isMe: true,
      ),
    ),
    schoolGroupId: schoolGroupId,
  );

  RatingSeasonBoard sampleSeason() => RatingSeasonBoard(
    season: '2026-12',
    total: 120,
    top: const [
      RatingEntry(
        rank: 1,
        name: 'Лидер сезона',
        score: 9500,
        league: 6,
        isPremium: true,
      ),
    ],
    me: const RatingEntry(
      rank: 105,
      name: 'Никита',
      score: 5300,
      league: 3,
      isMe: true,
    ),
    hallOfFame: const [
      RatingHallOfFameEntry(
        season: '2026-11',
        total: 400,
        podium: [
          RatingEntry(rank: 1, name: 'Чемпион', score: 14000, league: 6),
        ],
      ),
    ],
  );

  RatingSchoolBoard sampleSchool() => const RatingSchoolBoard(
    inGroup: true,
    group: RatingSchoolGroupMeta(
      id: 'grp_1',
      name: 'Группа 12-А',
      school: 'Автошкола Старт',
      instructor: 'Иван Петров',
    ),
    total: 2,
    top: [
      RatingEntry(rank: 1, name: 'Никита', score: 1420, league: 3, isMe: true),
      RatingEntry(rank: 2, name: 'Олег', score: 850, league: 2),
    ],
  );

  Widget wrapApp(
    Widget child, {
    UserProfile? user,
    RatingService? ratingService,
    Locale locale = const Locale('ru'),
    double textScale = 1.0,
  }) {
    updateAppLocale(locale);
    return ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => user),
        if (ratingService != null)
          ratingServiceProvider.overrideWith((ref) => ratingService),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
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

  testWidgets('Guest sees sign-in invitation and opens rules sheet', (
    tester,
  ) async {
    await tester.pumpWidget(wrapApp(const RatingScreen(), user: null));
    await tester.pumpAndSettle();

    expect(find.text(appL10n.ratingGuestTitle), findsOneWidget);
    expect(find.text(appL10n.ratingSignInAction), findsOneWidget);
    expect(find.text(appL10n.ratingTabLeague), findsNothing);

    await tester.tap(find.byIcon(Icons.help_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text(appL10n.ratingRulesTitle), findsOneWidget);
    expect(find.text(appL10n.ratingRuleStudyTitle), findsOneWidget);
    expect(find.text(appL10n.ratingRuleNewQuestions), findsOneWidget);
    expect(find.text(appL10n.ratingRuleGamesCap), findsOneWidget);
    expect(find.text(appL10n.ratingRuleLeaguesTitle), findsOneWidget);
    expect(find.text(appL10n.ratingRuleSeasonTop5), findsOneWidget);
    for (final locale in const [Locale('ru'), Locale('en'), Locale('kk')]) {
      updateAppLocale(locale);
      for (final copy in [
        appL10n.ratingRulesBody,
        appL10n.ratingRuleStudyDesc,
        appL10n.ratingRuleGamesDesc,
        appL10n.ratingRuleBonusDesc,
        appL10n.ratingRuleLeaguesDesc,
        appL10n.ratingSeasonRewardsTop3Desc,
        appL10n.ratingSeasonRewardsTop5Desc,
      ]) {
        expect(copy, isNot(contains('Free')));
        expect(copy, isNot(contains('Premium')));
      }
    }
    updateAppLocale(const Locale('ru'));
  });

  testWidgets(
    'Signed-in RatingScreen renders League zones, Season and School tab',
    (tester) async {
      final service = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(schoolGroupId: 'grp_1'),
          season: sampleSeason(),
          school: sampleSchool(),
        );
      addTearDown(service.disposeService);

      await tester.pumpWidget(
        wrapApp(const RatingScreen(), user: testUser, ratingService: service),
      );
      await tester.pumpAndSettle();

      expect(find.text(appL10n.ratingTabLeague), findsOneWidget);
      expect(find.text(appL10n.ratingTabSeason), findsOneWidget);
      expect(find.text(appL10n.ratingTabSchool), findsOneWidget);

      expect(find.text('#2'), findsOneWidget);
      expect(find.text(appL10n.ratingMetricCombo), findsOneWidget);
      expect(find.text('✓'), findsOneWidget);
      expect(find.text(appL10n.ratingZonePromote), findsOneWidget);
      expect(find.text(appL10n.ratingZoneDemote), findsOneWidget);
      expect(find.text(appL10n.ratingZoneStay), findsNothing);
      expect(find.text('Участник 1'), findsOneWidget);
      expect(find.byIcon(Icons.verified_rounded), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);

      // Tapping another league emblem previews its name, tapping again resets.
      await tester.tap(find.bySemanticsLabel(LeagueStyle.localizedName(6)));
      await tester.pumpAndSettle();
      expect(find.text(LeagueStyle.localizedName(6)), findsOneWidget);
      expect(find.text(appL10n.ratingLeagueOfTotal(6, 6)), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(LeagueStyle.localizedName(6)));
      await tester.pumpAndSettle();
      expect(find.text(LeagueStyle.localizedName(3)), findsOneWidget);

      // Switch to Season tab: leaderboard is visible right away, prizes and Hall of Fame open cleanly.
      await tester.tap(find.text(appL10n.ratingTabSeason));
      await tester.pumpAndSettle();
      expect(find.text('Лидер сезона'), findsOneWidget);
      expect(find.text('105'), findsOneWidget);
      expect(find.text(appL10n.ratingTop5Prizes), findsOneWidget);
      expect(find.text(appL10n.ratingHallOfFame), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('season-rewards-row')));
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingSeasonRewardsTitle), findsOneWidget);
      expect(find.text(appL10n.ratingSeasonRewardsTop3Places), findsOneWidget);
      expect(find.text(appL10n.ratingSeasonRewardsTop5Places), findsOneWidget);
      expect(find.text(appL10n.ratingRewardTop3Badge), findsOneWidget);
      expect(find.text(appL10n.ratingRewardTop5Badge), findsOneWidget);
      await tester.tap(find.text(appL10n.done));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('season-hall-of-fame-row')));
      await tester.pumpAndSettle();
      expect(find.text('Чемпион'), findsWidgets);
      Navigator.of(tester.element(find.byType(RatingScreen))).pop();
      await tester.pumpAndSettle();

      // Switch to My Group tab and verify school group standings.
      await tester.tap(find.text(appL10n.ratingTabSchool));
      await tester.pumpAndSettle();
      expect(find.text('Группа 12-А'), findsOneWidget);
      expect(find.text('Олег'), findsOneWidget);

      // Direct initialTab: 2 opens My Group without clamping to Season.
      await tester.pumpWidget(
        wrapApp(
          const RatingScreen(initialTab: 2),
          user: testUser,
          ratingService: service,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Группа 12-А'), findsOneWidget);
    },
  );

  testWidgets(
    'RatingScreen hides school tab when not in a school group and handles large fonts',
    (tester) async {
      for (final locale in const [Locale('ru'), Locale('en'), Locale('kk')]) {
        final service = RatingService.forTesting()
          ..setBoardsForTest(
            overview: sampleOverview(schoolGroupId: null),
            season: sampleSeason(),
          );
        addTearDown(service.disposeService);

        await tester.pumpWidget(
          wrapApp(
            const RatingScreen(),
            user: testUser,
            ratingService: service,
            locale: locale,
            textScale: 1.8,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(appL10n.ratingTabSchool), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Season tab Hall of Fame renders without overflow at 2.0x text scale',
    (tester) async {
      final hallService = RatingService.forTesting()
        ..setBoardsForTest(
          overview: sampleOverview(schoolGroupId: null),
          season: const RatingSeasonBoard(
            season: '2026-12',
            total: 2,
            top: [
              RatingEntry(
                rank: 1,
                name: 'Первый',
                score: 12000,
                league: 6,
                isMe: true,
              ),
              RatingEntry(rank: 2, name: 'Второй', score: 11000, league: 5),
            ],
            hallOfFame: [
              RatingHallOfFameEntry(
                season: '2026-11',
                total: 500,
                podium: [
                  RatingEntry(rank: 1, name: 'Анна', score: 15000, league: 6),
                  RatingEntry(rank: 2, name: 'Борис', score: 14000, league: 6),
                  RatingEntry(rank: 3, name: 'Вера', score: 13000, league: 5),
                ],
              ),
            ],
          ),
        );
      addTearDown(hallService.disposeService);
      await tester.pumpWidget(
        wrapApp(
          const RatingScreen(initialTab: 1),
          user: testUser,
          ratingService: hallService,
          locale: const Locale('ru'),
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingTop5Prizes), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('season-hall-of-fame-row')));
      await tester.pumpAndSettle();
      expect(find.text('Анна'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RatingResultsSheet shows Season Top-5 rewards and omits prizes on weekly promotion',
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
          unlockedPaints: ['gold_metallic'],
        ),
        RatingPendingResult(
          id: 'season:2026-12',
          kind: 'season',
          season: '2026-12',
          oldLeague: 4,
          newLeague: 4,
          rank: 2,
          total: 120,
          score: 9500,
          badge: 'top3',
          unlockedPaints: ['gold_metallic', 'carbon', 'ruby'],
        ),
        RatingPendingResult(
          id: 'season:2027-01',
          kind: 'season',
          season: '2027-01',
          oldLeague: 4,
          newLeague: 4,
          rank: 1,
          total: 120,
          score: 9900,
          badge: 'top3',
          unlockedPaints: ['gold_metallic', 'carbon', 'ruby'],
          newPaints: ['ruby'],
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

      // Slide 0: weekly promotion has no medals/fuel/Premium/paint prizes.
      expect(find.text(appL10n.ratingResultWeekTitle), findsOneWidget);
      expect(
        find.text(appL10n.ratingResultPromoted(appL10n.ratingLeagueConfident)),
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

      // Slide 1: Season Top-3 uses season headline even without tier change, displays badge & all 3 paints.
      expect(find.text(appL10n.ratingResultSeasonTitle), findsOneWidget);
      expect(
        find.text(appL10n.ratingResultSoftReset(appL10n.ratingLeaguePro)),
        findsOneWidget,
      );
      expect(find.textContaining('Premium'), findsNothing);
      expect(find.text(appL10n.ratingResultSeasonBadgeTop3), findsOneWidget);
      expect(
        find.text(
          appL10n.ratingResultPaintUnlocked(appL10n.gamePaintGoldMetallic),
        ),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintCarbon)),
        findsOneWidget,
      );
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintRuby)),
        findsOneWidget,
      );

      await tester.tap(find.text(appL10n.ratingResultContinue));
      await tester.pumpAndSettle();

      // Slide 2: explicit newPaints avoids repeating already-unlocked paints.
      expect(
        find.text(
          appL10n.ratingResultPaintUnlocked(appL10n.gamePaintGoldMetallic),
        ),
        findsNothing,
      );
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintCarbon)),
        findsNothing,
      );
      expect(
        find.text(appL10n.ratingResultPaintUnlocked(appL10n.gamePaintRuby)),
        findsOneWidget,
      );

      await tester.tap(find.text(appL10n.ratingResultContinue));
      await tester.pumpAndSettle();
      expect(acked, ['week:2026-W49', 'season:2026-12', 'season:2027-01']);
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
          id: 'season:2026-11',
          kind: 'season',
          season: '2026-11',
          oldLeague: 5,
          newLeague: 4,
          rank: 12,
          total: 100,
          score: 4200,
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

      // Close on slide 0 before seeing slide 1: only week result should be acked.
      Navigator.of(rootContext).pop();
      await showFuture;
      await tester.pumpAndSettle();
      expect(acked, ['week:2026-W49']);
    },
  );

  testWidgets(
    'GamesHubView unlocks City with fuelBoostUntil and displays rank in rating button',
    (tester) async {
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

      expect(find.textContaining('#3'), findsOneWidget);
      expect(find.text(appL10n.gamesUnlimitedAction), findsNothing);
      expect(find.text(appL10n.ratingFuelBoostBadge(12)), findsOneWidget);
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
    expect(find.byKey(const ValueKey('profile-rating-card')), findsOneWidget);

    await tester.pumpWidget(wrapWithProgress(const SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final schoolTile = find.byKey(const ValueKey('settings-school-tile'));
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

  testWidgets(
    'RatingScreen handles dark theme, empty cohort, and adjacent promote/demote zones',
    (tester) async {
      final emptyCohortOverview = RatingOverview(
        week: '2026-W50',
        season: '2026-12',
        league: RatingLeague.byTier(1),
        peakLeague: 1,
        cohort: const RatingCohort(week: '2026-W50', league: 1, total: 0),
      );
      final emptyService = RatingService.forTesting()
        ..setBoardsForTest(overview: emptyCohortOverview);
      addTearDown(emptyService.disposeService);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) => testUser),
            ratingServiceProvider.overrideWith((ref) => emptyService),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RatingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingCohortJoinHint), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(tester.takeException(), isNull);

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
        KeyedSubtree(
          key: const ValueKey('adjacent-zones'),
          child: wrapApp(
            const RatingScreen(),
            user: testUser,
            ratingService: adjacentService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingZonePromote), findsOneWidget);
      expect(find.text(appL10n.ratingZoneDemote), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
