import 'package:flutter/material.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/profile/widgets/achievement_tier_style.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/data/models/achievement.dart';

/// Приглушение неполученного значка: 75% к оттенкам серого (luminance
/// 0.2126 / 0.7152 / 0.0722) и 25% исходного цвета — металл угадывается,
/// но значок явно «ещё не ваш». Полный серый на белой карточке давал
/// сплошь серый экран.
const List<double> achievementGrayscaleMatrix = <double>[
  0.4095, 0.5364, 0.0542, 0, 0, //
  0.1595, 0.7864, 0.0542, 0, 0, //
  0.1595, 0.5364, 0.3042, 0, 0, //
  0, 0, 0, 1, 0, //
];

class AchievementBadge extends StatelessWidget {
  final AchievementId id;
  final int imageLevel;
  final bool unlocked;
  final double size;
  final bool highQuality;

  const AchievementBadge({
    super.key,
    required this.id,
    required this.imageLevel,
    required this.unlocked,
    required this.size,
    this.highQuality = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clampedLevel = imageLevel.clamp(1, 4);
    final assetPath = achievementAsset(id, clampedLevel);

    // The old plaques had Russian lettering baked into the picture.
    final l = context.l10n;
    final plate = switch (id) {
      AchievementId.streak => (
        Icons.local_fire_department_rounded,
        l.progressStreakDays(AchievementThresholds.streak[clampedLevel - 1]),
      ),
      AchievementId.tickets => (Icons.fact_check_rounded, l.tickets),
      AchievementId.exams => (Icons.badge_rounded, l.exam),
      AchievementId.signsExpert => (Icons.traffic_rounded, l.signs),
      AchievementId.rank => (
        Icons.emoji_events_rounded,
        clampedLevel == 4
            ? l.achievementRankFirst
            : l.achievementRankTop(const [100, 10, 3][clampedLevel - 1]),
      ),
      _ => null,
    };
    Widget badgeWidget = plate != null
        ? _AwardPlate(
            icon: plate.$1,
            label: plate.$2,
            level: clampedLevel,
            size: size,
          )
        : Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: BoxFit.contain,
            // The award hero keeps the original artwork through its reveal and
            // high-density captures. Small profile cells retain their compact cache.
            cacheWidth: highQuality
                ? 512
                : (size * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
                    96,
                    512,
                  ),
            filterQuality: highQuality ? FilterQuality.high : FilterQuality.low,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: colors.searchFieldFill,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: size * 0.48,
                  color: colors.secondaryText,
                ),
              );
            },
          );

    if (!unlocked) {
      // Бледнее цветного, но символ и число ещё читаются.
      final opacity = isDark ? 0.3 : 0.38;
      badgeWidget = Opacity(
        opacity: opacity,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(achievementGrayscaleMatrix),
          child: badgeWidget,
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Center(child: badgeWidget),
    );
  }
}

class _AwardPlate extends StatelessWidget {
  const _AwardPlate({
    required this.icon,
    required this.label,
    required this.level,
    required this.size,
  });
  final IconData icon;
  final String label;
  final int level;
  final double size;

  @override
  Widget build(BuildContext context) {
    final metal = TierMetal.of(level);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: FittedBox(
          child: SizedBox.square(
            dimension: 144,
            child: Transform.rotate(
              angle: -.09,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 10,
                    height: 137,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: LinearGradient(
                        colors: [
                          metal.deep,
                          metal.light,
                          metal.mid,
                          metal.deep,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    child: Container(
                      width: 90,
                      height: 90,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            metal.deep,
                            metal.light,
                            metal.mid,
                            metal.deep,
                            metal.light,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: metal.deep.withValues(alpha: .45),
                            offset: const Offset(0, 3),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [metal.light, metal.mid, metal.deep],
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: 49,
                          shadows: [
                            Shadow(
                              color: metal.deep,
                              offset: const Offset(0, 2),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 100,
                    child: Container(
                      height: 31,
                      width: 109,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: const Color(0xfffaf9f4),
                        border: Border.all(color: metal.deep, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: metal.mid,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 18,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: Color(0xff242326),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
