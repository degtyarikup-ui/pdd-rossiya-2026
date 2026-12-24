import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/data/models/achievement.dart';
import 'package:pdd_israel/presentation/screens/profile/widgets/achievement_tier_style.dart';
import 'package:pdd_israel/presentation/widgets/league_badge.dart';

void main() {
  test('уровень выбирает металл, выход за 1..4 прижимается к краям', () {
    expect(TierMetal.of(0), same(TierMetal.bronze));
    expect(TierMetal.of(1), same(TierMetal.bronze));
    expect(TierMetal.of(2), same(TierMetal.silver));
    expect(TierMetal.of(3), same(TierMetal.gold));
    expect(TierMetal.of(4), same(TierMetal.platinum));
    expect(TierMetal.of(9), same(TierMetal.platinum));
    // Высший уровень — акцентный синий приложения на экране награды.
    expect(TierMetal.platinum.award, AppColors.accentFill);
  });

  testWidgets('контраст подписей лиг и наград в обеих темах', (tester) async {
    void check(Color foreground, Color background, String reason) {
      final a = foreground.computeLuminance() + .05;
      final b = background.computeLuminance() + .05;
      expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5), reason: reason);
    }

    for (final colors in [AppThemeColors.light, AppThemeColors.dark]) {
      final dark = colors.isDark;
      for (var tier = 1; tier <= 6; tier++) {
        final style = LeagueStyle.of(tier);
        check(
          style.ink(dark),
          style.softBackground(dark),
          'league $tier, dark=$dark',
        );
      }
      for (var level = 1; level <= 4; level++) {
        final metal = TierMetal.of(level);
        check(colors.white, metal.award, 'award $level');
        await tester.pumpWidget(
          Theme(
            data: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: AchievementTierBackground(
                level: level,
                focus: const Offset(.5, .5),
                badgeSize: 100,
                badgeTop: 12,
                radius: 16,
                child: const SizedBox(width: 155, height: 224),
              ),
            ),
          ),
        );
        final decoration =
            tester.widget<DecoratedBox>(find.byType(DecoratedBox)).decoration
                as BoxDecoration;
        for (final stop in decoration.gradient!.colors) {
          check(metal.ink(dark), stop, 'card $level, dark=$dark');
        }
      }
    }
  });

  test('центр лучей задан для каждой ачивки и лежит внутри значка', () {
    for (final id in AchievementId.values) {
      final f = achievementFocus(id);
      expect(f.dx, inInclusiveRange(.3, .7), reason: id.name);
      expect(f.dy, inInclusiveRange(.2, .6), reason: id.name);
    }
  });

  testWidgets('полоска: полученные сегменты полные, следующий по прогрессу', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            child: TierLevelBar(
              level: 2,
              total: 4,
              progress: .5,
              fill: Colors.orange,
              track: Colors.grey,
            ),
          ),
        ),
      ),
    );
    final values = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .map((p) => p.value)
        .toList();
    expect(values, [1, 1, .5, 0]);
  });
}
