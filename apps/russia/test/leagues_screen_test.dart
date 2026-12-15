import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/rating/leagues_screen.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';

RatingOverview _overview({
  int tier = 4,
  int rank = 1,
  int total = 9,
  int promote = 2,
  int demote = 0,
  int score = 100,
  List<String> paints = const [],
  String groupWeek = '2026-W50',
}) => RatingOverview(
  week: '2026-W50',
  season: '2026-12',
  league: RatingLeague.byTier(tier),
  peakLeague: tier,
  weekScore: score,
  unlockedPaints: paints,
  cohort: RatingCohort(
    week: groupWeek,
    league: tier,
    total: total,
    zones: RatingZones(promoteCount: promote, demoteCount: demote),
    me: RatingEntry(
      rank: rank,
      name: 'A',
      score: score,
      league: tier,
      isMe: true,
    ),
  ),
);

Widget _app(
  Widget home, {
  String lang = 'ru',
  double scale = 1,
  bool dark = false,
}) {
  final locale = Locale(lang);
  updateAppLocale(locale);
  return MaterialApp(
    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: home,
  );
}

Future<void> _pump(WidgetTester tester, RatingOverview data) async {
  await tester.pumpWidget(_app(LeaguesScreen(overview: data)));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => updateAppLocale(const Locale('ru')));

  testWidgets(
    'Shows six leagues in order and returns through the back button',
    (tester) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  LeaguesScreen.show(context, overview: _overview()),
              child: Text(appL10n.ratingLeaguesAction),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(find.text(appL10n.ratingLeagueStepOfTotal(4, 6)), findsOneWidget);
      expect(
        tester
            .widgetList<LeagueEmblem>(find.byType(LeagueEmblem))
            .map((e) => e.tier),
        [4, 1, 2, 3, 4, 5, 6],
      );
      expect(find.text(appL10n.ratingLeagueHereBadge), findsOneWidget);
      await tester.tap(find.byTooltip(appL10n.back));
      await tester.pumpAndSettle();
      expect(find.byType(LeaguesScreen), findsNothing);
    },
  );

  testWidgets('Uses actual group zones, including explicit zero counts', (
    tester,
  ) async {
    await _pump(tester, _overview(total: 2, promote: 0));
    expect(find.text(appL10n.ratingResultPlace(1, 2)), findsOneWidget);
    await _pump(tester, _overview(rank: 2));
    expect(find.text(appL10n.ratingLeagueHeroHoldTop(2, 2)), findsOneWidget);
    await _pump(tester, _overview(rank: 9));
    expect(find.text(appL10n.ratingLeagueHeroAimTop(9, 2)), findsOneWidget);
    await _pump(tester, _overview(tier: 6, total: 30, promote: 0, demote: 7));
    expect(find.text(appL10n.ratingLeagueHeroMaxSafe(1)), findsOneWidget);
    await _pump(
      tester,
      _overview(tier: 6, total: 30, promote: 0, demote: 7, rank: 24),
    );
    expect(find.text(appL10n.ratingLeagueHeroDemote(24, 23)), findsOneWidget);
  });

  testWidgets('Distinguishes an idle week from stale or incomplete standings', (
    tester,
  ) async {
    final data = _overview();
    await _pump(
      tester,
      data.copyWith(weekScore: 0, cohort: const RatingCohort()),
    );
    expect(find.text(appL10n.ratingCohortJoinHint), findsOneWidget);
    for (final partial in [
      data.copyWith(cohort: const RatingCohort()),
      data.copyWith(cohort: const RatingCohort(league: 4, total: 9)),
      data.copyWith(stale: true),
      _overview(groupWeek: '2026-W49'),
      _overview(score: 0),
      _overview(rank: 10),
    ]) {
      await _pump(tester, partial);
      expect(find.text(appL10n.ratingLeagueRankUnavailable), findsOneWidget);
    }
  });

  testWidgets(
    'Checks paint ownership independently of current or peak league',
    (tester) async {
      await _pump(
        tester,
        _overview(tier: 2, paints: ['carbon', 'gold_metallic', 'ruby']),
      );
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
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
      await _pump(tester, _overview(tier: 5, paints: ['carbon']));
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNWidgets(2));
    },
  );

  testWidgets('All rows stay readable on a narrow screen at 2x text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final lang in ['ru', 'en', 'kk']) {
      await tester.pumpWidget(
        _app(
          LeaguesScreen(overview: _overview(tier: 5, rank: 9, promote: 1)),
          lang: lang,
          scale: 2,
          dark: lang != 'ru',
        ),
      );
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text(appL10n.ratingLeagueHeroAimTop(9, 1)), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(appL10n.ratingLeaguesResetNote),
        300,
      );
      expect(tester.takeException(), isNull, reason: lang);
    }
  });
}
