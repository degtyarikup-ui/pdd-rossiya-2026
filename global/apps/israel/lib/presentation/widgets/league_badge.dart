import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/profile/widgets/achievement_badge.dart';

/// Палитра и имя каждой из 6 недельных лиг, согласованные с цветами приложения
/// (`AppColors` и `TierMetal`) и материалами 3D-эмблем (`assets/images/leagues/`).
@immutable
class LeagueStyle {
  const LeagueStyle({
    required this.tier,
    required this.primary,
    required this.secondary,
    required this.glow,
    required this.softLight,
    required this.softDark,
    required this.icon,
  });

  final int tier;
  final Color primary;
  final Color secondary;
  final Color glow;
  final Color softLight;
  final Color softDark;
  final IconData icon;

  static const List<LeagueStyle> _styles = [
    // 1. Курсант — бронза и учебный конус
    LeagueStyle(
      tier: 1,
      primary: Color(0xFFC9834F),
      secondary: Color(0xFF9C5E30),
      glow: Color(0xFFF0965A),
      softLight: Color(0xFFF6EBE2),
      softDark: Color(0xFF2D2118),
      icon: Icons.traffic_rounded,
    ),
    // 2. Водитель — шлифованное серебро и ключ
    LeagueStyle(
      tier: 2,
      primary: Color(0xFF8594A8),
      secondary: Color(0xFF5F6B7C),
      glow: Color(0xFF8CAAD6),
      softLight: Color(0xFFECF0F5),
      softDark: Color(0xFF242932),
      icon: Icons.vpn_key_rounded,
    ),
    // 3. Уверенный — янтарная эмаль и вираж
    LeagueStyle(
      tier: 3,
      primary: AppColors.goldArt,
      secondary: Color(0xFFD9821B),
      glow: Color(0xFFFFBE2E),
      softLight: Color(0xFFFFF4E5),
      softDark: Color(0xFF332615),
      icon: Icons.route_rounded,
    ),
    // 4. Профи — синий металл, графит и секундомер
    LeagueStyle(
      tier: 4,
      primary: AppColors.accentArt,
      secondary: Color(0xFF0458C4),
      glow: Color(0xFF3B8BFF),
      softLight: Color(0xFFE8F2FE),
      softDark: Color(0xFF17273C),
      icon: Icons.timer_rounded,
    ),
    // 5. Инструктор — изумрудная эмаль и стрелка между полосами
    LeagueStyle(
      tier: 5,
      primary: AppColors.greenArt,
      secondary: Color(0xFF1D9661),
      glow: Color(0xFF3AD692),
      softLight: Color(0xFFE8F8F0),
      softDark: Color(0xFF162B20),
      icon: Icons.north_rounded,
    ),
    // 6. Легенда ПДД — золотая корона на рубиновой эмали
    LeagueStyle(
      tier: 6,
      primary: Color(0xFFE53946),
      secondary: Color(0xFFB72430),
      glow: Color(0xFFFF5A67),
      softLight: Color(0xFFFDEAEB),
      softDark: Color(0xFF36181C),
      icon: Icons.workspace_premium_rounded,
    ),
  ];

  static LeagueStyle of(int tier) => _styles[(tier.clamp(1, 6)) - 1];

  static String assetPath(int tier) =>
      'assets/images/leagues/league_${tier.clamp(1, 6)}.webp';

  static String localizedName(int tier) {
    final l = appL10n;
    return switch (tier) {
      1 => l.ratingLeagueCadet,
      2 => l.ratingLeagueDriver,
      3 => l.ratingLeagueConfident,
      4 => l.ratingLeaguePro,
      5 => l.ratingLeagueInstructor,
      _ => l.ratingLeagueLegend,
    };
  }

  Color softBackground(bool isDark) => isDark ? softDark : softLight;

  /// Контрастный цвет подписи лиги для светлой и тёмной темы.
  Color ink(bool isDark) {
    return isDark
        ? Color.lerp(primary, AppThemeColors.dark.primaryText, .38)!
        : Color.lerp(secondary, AppThemeColors.light.primaryText, .35)!;
  }
}

/// Объёмная 3D-эмблема лиги (`assets/images/leagues/league_1..6.webp`),
/// отрендеренная в студийном стиле ачивок приложения.
class LeagueEmblem extends StatelessWidget {
  const LeagueEmblem({
    super.key,
    required this.tier,
    this.size = 36,
    this.active = true,
    this.highQuality = false,
  });

  final int tier;
  final double size;
  final bool active;
  final bool highQuality;

  @override
  Widget build(BuildContext context) {
    final clamped = tier.clamp(1, 6);
    final style = LeagueStyle.of(clamped);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    Widget img = Image.asset(
      LeagueStyle.assetPath(clamped),
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: highQuality ? 512 : (size * dpr).ceil().clamp(96, 512),
      filterQuality: highQuality ? FilterQuality.high : FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: style.softBackground(isDark),
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          alignment: Alignment.center,
          child: Icon(style.icon, size: size * 0.54, color: style.ink(isDark)),
        );
      },
    );

    if (!active) {
      img = Opacity(
        opacity: isDark ? .64 : .58,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(achievementGrayscaleMatrix),
          child: img,
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Center(child: img),
    );
  }
}

/// Компактная плоская карточка лиги на главной — в том же стиле, что карточки
/// профиля и статистики: без обводок, градиентов и теней.
class LeaguePill extends StatelessWidget {
  const LeaguePill({
    super.key,
    required this.tier,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final int tier;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = LeagueStyle.of(tier);

    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              LeagueEmblem(tier: tier, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailing!,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: style.ink(isDark),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: colors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
