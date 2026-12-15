import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/data/models/achievement.dart';
import 'package:pdd_app/data/models/app_settings.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/dev_mock_endpoint.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/data/services/game_runs_service.dart';
import 'package:pdd_app/data/services/notification_service.dart';
import 'package:pdd_app/data/services/rating_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    GameGarageService.instance.resetForTest();
    await DevMockEndpoint.resetForTesting();
    await AuthService.instance.signOut();
  });

  group('RatingOverview and models', () {
    test(
      'roundtrips overview json and preserves cohort when response omits it',
      () {
        final full = RatingOverview.fromJson({
          'ok': true,
          'week': '2026-W50',
          'weekEndsAt': '2026-12-13T21:00:00Z',
          'season': '2026-12',
          'seasonEndsAt': '2026-12-31T21:00:00Z',
          'league': {
            'tier': 3,
            'id': 'confident',
            'metal': 'gold',
            'safe': false,
          },
          'peakLeague': 3,
          'bestSeasonRank': 14,
          'weekScore': 1250,
          'seasonScore': 4200,
          'medals': {'gold': 1, 'silver': 2, 'bronze': 0},
          'unlockedPaints': ['gold_metallic'],
          'fuelBoostUntil': '2026-12-10T10:00:00Z',
          'daily': {
            'day': '2026-12-07',
            'totalPoints': 600,
            'gamePoints': 400,
            'studyPoints': 200,
            'gameRunsToday': 2,
            'currentRunMultiplier': 1.0,
            'comboDone': true,
          },
          'cohort': {
            'week': '2026-W50',
            'league': 3,
            'total': 30,
            'zones': {'promoteCount': 6, 'demoteCount': 5},
            'top': [
              {
                'rank': 1,
                'name': 'Анна',
                'score': 1500,
                'league': 3,
                'isMe': false,
                'isPremium': true,
              },
              {
                'rank': 2,
                'name': 'Никита',
                'score': 1250,
                'league': 3,
                'isMe': true,
                'isPremium': false,
              },
            ],
            'me': {
              'rank': 2,
              'name': 'Никита',
              'score': 1250,
              'league': 3,
              'isMe': true,
            },
          },
          'schoolGroup': {'id': 'grp_1'},
        });

        final roundtrip = RatingOverview.fromJson(full.toJson());
        expect(roundtrip.league.tier, 3);
        expect(roundtrip.bestSeasonRank, 14);
        expect(roundtrip.medals.total, 3);
        expect(roundtrip.unlockedPaints, ['gold_metallic']);
        expect(roundtrip.schoolGroupId, 'grp_1');
        expect(roundtrip.cohort.top.length, 2);

        // Fast /api/game/score response omits cohort details.
        final partial = RatingOverview.fromJson({
          'week': '2026-W50',
          'season': '2026-12',
          'league': 3,
          'peakLeague': 3,
          'weekScore': 1400,
          'seasonScore': 4350,
          'cohort': {'week': '2026-W50', 'league': 3, 'total': 0, 'top': []},
        }).preserveCohortIfEmpty(roundtrip);

        expect(partial.weekScore, 1400);
        expect(partial.cohort.total, 30);
        expect(partial.cohort.top.length, 2);
        expect(partial.schoolGroupId, 'grp_1');
      },
    );
  });

  group('Fuel boost and rating garage paints', () {
    test('fuel boost allows riding at 0 runs and expires cleanly', () async {
      var now = DateTime(2026, 12, 7, 12, 0);
      final runs = GameRunsService.forTesting(now: () => now);
      await runs.load();
      expect(await runs.consume(), isTrue);
      expect(await runs.consume(), isTrue);
      expect(await runs.consume(), isTrue);
      expect(runs.runs, 0);
      expect(
        GameRunsService.canRide(
          premium: false,
          runs: runs.runs,
          fuelBoost: runs.hasFuelBoost(),
        ),
        isFalse,
      );

      await runs.setFuelBoostUntil(now.add(const Duration(hours: 24)));
      expect(runs.hasFuelBoost(), isTrue);
      expect(
        GameRunsService.canRide(
          premium: false,
          runs: runs.runs,
          fuelBoost: runs.hasFuelBoost(),
        ),
        isTrue,
      );

      now = now.add(const Duration(hours: 25));
      expect(runs.hasFuelBoost(), isFalse);
      expect(
        GameRunsService.canRide(
          premium: false,
          runs: runs.runs,
          fuelBoost: runs.hasFuelBoost(),
        ),
        isFalse,
      );
    });

    test(
      'rating paints require rating unlock and work independently of premium',
      () async {
        final garage = GameGarageService.instance;
        await garage.load();
        const goldCar = GameCar('hatch', 'gold_metallic');
        const rubyCar = GameCar('hatch', 'ruby');

        expect(garage.owns('hatch', 'gold_metallic'), isFalse);
        expect(await garage.select(goldCar, premium: true), isFalse);

        await garage.syncRatingPaints(['gold_metallic', 'carbon']);
        expect(garage.owns('hatch', 'gold_metallic'), isTrue);
        expect(garage.owns('hatch', 'carbon'), isTrue);
        expect(garage.owns('hatch', 'ruby'), isFalse);
        expect(await garage.select(goldCar, premium: false), isTrue);
        expect(await garage.select(rubyCar, premium: true), isFalse);
        expect(
          garage.availablePaints(premium: false),
          containsAll(['gold_metallic', 'carbon']),
        );
        expect(
          garage.availablePaints(premium: true),
          containsAll(['pink', 'leopard', 'gold_metallic', 'carbon']),
        );

        // Signing out clears rating paints and reverts active selection cleanly.
        await garage.syncRatingPaints(const []);
        garage.invalidate();
        expect((await garage.selection(premium: false)).paint, 'red');
      },
    );

    test('peakLeague contributes to rank achievement levels', () {
      expect(rankValue(null, peakLeague: 1), 0);
      expect(rankValue(null, peakLeague: 2), 1);
      expect(rankValue(null, peakLeague: 3), 91);
      expect(rankValue(null, peakLeague: 5), 98);
      expect(rankValue(null, peakLeague: 6), 100);
    });
  });

  group('Sunday rating border reminder planner', () {
    RatingOverview makeCohortOverview({
      required int rank,
      int total = 30,
      int promote = 6,
      int demote = 5,
      int tier = 3,
      int weekScore = 900,
      DateTime? endsAt,
    }) {
      final weekEnd = (endsAt ?? DateTime(2026, 12, 13, 23, 59)).toUtc();
      return RatingOverview(
        week: '2026-W50',
        weekEndsAt: weekEnd,
        season: '2026-12',
        league: RatingLeague.byTier(tier),
        peakLeague: tier,
        weekScore: weekScore,
        cohort: RatingCohort(
          week: '2026-W50',
          league: tier,
          endsAt: weekEnd,
          total: total,
          zones: RatingZones(promoteCount: promote, demoteCount: demote),
          me: RatingEntry(
            rank: rank,
            name: 'Test',
            score: weekScore,
            isMe: true,
          ),
        ),
      );
    }

    test('plans reminder only when near promotion or demotion border', () {
      final friday = DateTime(2026, 12, 11, 14, 0);

      // Rank 7 with top 6 promoting -> 1 spot below promotion -> notify Sun 19:30.
      final promo = computeRatingReminderPlan(
        makeCohortOverview(rank: 7),
        friday,
      );
      expect(promo, isNotNull);
      expect(promo!.kind, RatingReminderKind.nearPromotion);
      expect(promo.when, DateTime(2026, 12, 13, 19, 30));

      // Rank 24 (cutoff = 30 - 5 + 1 = 26 -> >= 24) -> near demotion.
      final demote = computeRatingReminderPlan(
        makeCohortOverview(rank: 24),
        friday,
      );
      expect(demote, isNotNull);
      expect(demote!.kind, RatingReminderKind.nearDemotion);

      // Comfortably in middle (rank 15) -> no spam.
      expect(
        computeRatingReminderPlan(makeCohortOverview(rank: 15), friday),
        isNull,
      );

      // Safely inside top promotion spots (rank 2) -> no spam.
      expect(
        computeRatingReminderPlan(makeCohortOverview(rank: 2), friday),
        isNull,
      );

      // Already past Sunday 19:30 -> null.
      expect(
        computeRatingReminderPlan(
          makeCohortOverview(rank: 7),
          DateTime(2026, 12, 13, 20, 0),
        ),
        isNull,
      );
    });

    test('reminds earlier when the week ends before local evening', () {
      final plan = computeRatingReminderPlan(
        makeCohortOverview(rank: 7, endsAt: DateTime(2026, 12, 13, 16)),
        DateTime(2026, 12, 11, 14),
      );
      expect(plan?.when, DateTime(2026, 12, 13, 13));
    });
  });

  group('AppSettings ratingRemindersEnabled', () {
    test('defaults true and serializes cleanly', () {
      const defaults = AppSettings();
      expect(defaults.ratingRemindersEnabled, isTrue);
      final updated = defaults.copyWith(ratingRemindersEnabled: false);
      expect(updated.ratingRemindersEnabled, isFalse);
      final parsed = AppSettings.fromJson(updated.toJson());
      expect(parsed.ratingRemindersEnabled, isFalse);
    });
  });

  group('RatingService lifecycle & DevMockEndpoint', () {
    test(
      'fetchOverview, applyProgressSyncResponse, and acknowledgeResults',
      () async {
        AuthService.setDebugSignInAvailableForTesting(true);
        addTearDown(() => AuthService.setDebugSignInAvailableForTesting(null));
        await AuthService.instance.init();
        expect(await AuthService.instance.signInDebug(), isTrue);

        var ackedIds = <String>[];
        final service = RatingService.forTesting(
          garage: GameGarageService.instance,
          runs: GameRunsService.forTesting(now: DateTime.now),
          getFn: (path, {headers, query}) async {
            if (path == '/api/user/rating/overview') {
              return http.Response(
                jsonEncode({
                  'ok': true,
                  'week': '2026-W50',
                  'season': '2026-12',
                  'league': {
                    'tier': 3,
                    'id': 'confident',
                    'metal': 'gold',
                    'safe': false,
                  },
                  'peakLeague': 3,
                  'weekScore': 800,
                  'seasonScore': 800,
                  'unlockedPaints': ['gold_metallic'],
                  'fuelBoostUntil': DateTime.now()
                      .toUtc()
                      .add(const Duration(hours: 12))
                      .toIso8601String(),
                  'pendingResults': [
                    {
                      'id': 'week:2026-W49',
                      'kind': 'week',
                      'oldLeague': 2,
                      'newLeague': 3,
                      'outcome': 'promoted',
                      'rank': 4,
                      'total': 30,
                      'score': 900,
                      'fuelBoostHours': 12,
                      'unlockedPaints': ['gold_metallic'],
                    },
                  ],
                }),
                200,
              );
            }
            return http.Response('{}', 404);
          },
          postFn: (path, {required idempotent, headers, body}) async {
            if (path == '/api/user/rating/ack') {
              final parsed = jsonDecode(body ?? '{}') as Map<String, dynamic>;
              ackedIds = List<String>.from(parsed['ids'] as List);
              return http.Response(
                jsonEncode({'ok': true, 'pendingResults': []}),
                200,
              );
            }
            return http.Response('{}', 404);
          },
        );
        addTearDown(service.disposeService);

        await service.init();
        final ov = await service.fetchOverview(force: true);
        expect(ov, isNotNull);
        expect(ov!.league.tier, 3);
        expect(
          GameGarageService.instance.owns('hatch', 'gold_metallic'),
          isTrue,
        );
        expect(ov.pendingResults.length, 1);

        await service.applyProgressSyncResponse({
          'ratingAwarded': 120,
          'unlockedPaints': ['gold_metallic', 'carbon'],
        });
        expect(service.recentAward.value?.points, 120);
        expect(GameGarageService.instance.owns('hatch', 'carbon'), isTrue);

        await service.applyProgressSyncResponse({'unlockedPaints': const []});
        expect(
          GameGarageService.instance.owns('hatch', 'gold_metallic'),
          isFalse,
        );
        expect(GameGarageService.instance.owns('hatch', 'carbon'), isFalse);

        final ackOk = await service.acknowledgeResults(['week:2026-W49']);
        expect(ackOk, isTrue);
        expect(ackedIds, ['week:2026-W49']);
        expect(service.overview?.pendingResults, isEmpty);

        // Dev mock endpoint exposes rating routes directly for dev sessions.
        final mockResp = await DevMockEndpoint.handleGet(
          '/api/user/rating/overview',
          headers: AuthService.instance.serverHeaders,
        );
        expect(mockResp.statusCode, 200);
        final mockBody = jsonDecode(mockResp.body) as Map<String, dynamic>;
        expect(mockBody['ok'], isTrue);
        expect((mockBody['league'] as Map)['tier'], 1);
        expect(mockBody['unlockedPaints'], isEmpty);

        await AuthService.instance.signOut();
        await Future<void>.delayed(Duration.zero);
        expect(service.overview, isNull);
      },
    );

    test(
      'applyGameScoreResponse preserves schoolGroupId and refreshes stale cohort rows',
      () async {
        AuthService.setDebugSignInAvailableForTesting(true);
        addTearDown(() => AuthService.setDebugSignInAvailableForTesting(null));
        await AuthService.instance.init();
        await AuthService.instance.signInDebug();

        var overviewFetches = 0;
        final service = RatingService.forTesting(
          garage: GameGarageService.instance,
          runs: GameRunsService.forTesting(now: DateTime.now),
          getFn: (path, {headers, query}) async {
            if (path == '/api/user/rating/overview') {
              overviewFetches++;
              return http.Response(
                jsonEncode({
                  'ok': true,
                  'week': '2026-W50',
                  'season': '2026-12',
                  'league': {
                    'tier': 3,
                    'id': 'confident',
                    'metal': 'gold',
                    'safe': false,
                  },
                  'peakLeague': 3,
                  'weekScore': overviewFetches == 1 ? 500 : 1200,
                  'seasonScore': overviewFetches == 1 ? 500 : 1200,
                  'schoolGroup': {'id': 'grp_77'},
                  'cohort': {
                    'week': '2026-W50',
                    'league': 3,
                    'total': 2,
                    'top': [
                      {
                        'rank': 1,
                        'name': 'User',
                        'score': overviewFetches == 1 ? 500 : 1200,
                        'league': 3,
                        'isMe': true,
                      },
                    ],
                    'me': {
                      'rank': 1,
                      'name': 'User',
                      'score': overviewFetches == 1 ? 500 : 1200,
                      'league': 3,
                      'isMe': true,
                    },
                  },
                }),
                200,
              );
            }
            return http.Response('{}', 404);
          },
          postFn: (path, {required idempotent, headers, body}) async =>
              http.Response('{}', 404),
        );
        addTearDown(service.disposeService);

        await service.init();
        await service.fetchOverview(force: true);
        expect(overviewFetches, 1);
        expect(service.overview?.schoolGroupId, 'grp_77');

        await service.applyGameScoreResponse({
          'ratingAwarded': 700,
          'rating': {
            'week': '2026-W50',
            'season': '2026-12',
            'league': {
              'tier': 3,
              'id': 'confident',
              'metal': 'gold',
              'safe': false,
            },
            'peakLeague': 3,
            'weekScore': 1200,
            'seasonScore': 1200,
            'cohort': {'week': '2026-W50', 'league': 3, 'total': 0, 'top': []},
            'schoolGroup': null,
          },
        });
        // Immediately preserves schoolGroupId and cohort visually before async refresh settles.
        expect(service.overview?.schoolGroupId, 'grp_77');
        expect(service.overview?.cohort.total, 2);

        // Background force refresh completes and updates cohort rows to 1200.
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(overviewFetches, 2);
        expect(service.overview?.cohort.me?.score, 1200);
      },
    );

    test(
      'deleteAccount removes local cached rating overview for recreated accounts',
      () async {
        AuthService.setDebugSignInAvailableForTesting(true);
        addTearDown(() => AuthService.setDebugSignInAvailableForTesting(null));
        await AuthService.instance.init();
        expect(await AuthService.instance.signInDebug(), isTrue);
        final uid = AuthService.instance.currentUser!.id;
        final prefs = await SharedPreferences.getInstance();
        final cacheKey = RatingService.cacheKeyForUser(uid);
        await prefs.setString(
          cacheKey,
          jsonEncode({
            'savedAt': DateTime.now().millisecondsSinceEpoch,
            'body': {},
          }),
        );
        await prefs.setString('rating_overview_v1:$uid', '{}');
        expect(prefs.containsKey(cacheKey), isTrue);
        expect(prefs.containsKey('rating_overview_v1:$uid'), isTrue);

        final deleted = await AuthService.instance.deleteAccount();
        expect(deleted, isTrue);
        expect(prefs.containsKey(cacheKey), isFalse);
        expect(prefs.containsKey('rating_overview_v1:$uid'), isFalse);
      },
    );
  });
}
