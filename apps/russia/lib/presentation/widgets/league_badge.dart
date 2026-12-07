import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/l10n/l10n.dart';

/// Visual identity (palette, metal frame, emblem icon, localized name)
/// for each of the 6 weekly rating leagues.
@immutable
class LeagueStyle {
  const LeagueStyle({
    required this.tier,
    required this.primary,
    required this.secondary,
    required this.softLight,
    required this.softDark,
    required this.icon,
  });

  final int tier;
  final Color primary;
  final Color secondary;
  final Color softLight;
  final Color softDark;
  final IconData icon;

  static const List<LeagueStyle> _styles = [
    LeagueStyle(
      tier: 1,
      primary: Color(0xFFC97A42),
      secondary: Color(0xFF9C5828),
      softLight: Color(0xFFF6E8DC),
      softDark: Color(0xFF332318),
      icon: Icons.shield_outlined,
    ),
    LeagueStyle(
      tier: 2,
      primary: Color(0xFF7B899B),
      secondary: Color(0xFF596575),
      softLight: Color(0xFFEAF0F6),
      softDark: Color(0xFF232B34),
      icon: Icons.directions_car_rounded,
    ),
    LeagueStyle(
      tier: 3,
      primary: Color(0xFFD49B1A),
      secondary: Color(0xFFAA760A),
      softLight: Color(0xFFFDF3D6),
      softDark: Color(0xFF362B12),
      icon: Icons.workspace_premium_rounded,
    ),
    LeagueStyle(
      tier: 4,
      primary: Color(0xFF4B89CC),
      secondary: Color(0xFF2F649E),
      softLight: Color(0xFFE3F0FC),
      softDark: Color(0xFF17293B),
      icon: Icons.military_tech_rounded,
    ),
    LeagueStyle(
      tier: 5,
      primary: Color(0xFF1E9E6B),
      secondary: Color(0xFF12754D),
      softLight: Color(0xFFDDF7EC),
      softDark: Color(0xFF123224),
      icon: Icons.emoji_events_rounded,
    ),
    LeagueStyle(
      tier: 6,
      primary: Color(0xFFC91E42),
      secondary: Color(0xFF92112D),
      softLight: Color(0xFFFCE4EA),
      softDark: Color(0xFF3A131E),
      icon: Icons.auto_awesome_rounded,
    ),
  ];

  static LeagueStyle of(int tier) => _styles[(tier.clamp(1, 6)) - 1];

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
}

class LeagueEmblem extends StatelessWidget {
  const LeagueEmblem({
    super.key,
    required this.tier,
    this.size = 28,
    this.active = true,
  });

  final int tier;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final style = LeagueStyle.of(tier);
    final colors = AppColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [style.primary, style.secondary],
              )
            : null,
        color: active ? null : colors.searchFieldFill,
        boxShadow: active
            ? [
                BoxShadow(
                  color: style.primary.withValues(alpha: 0.28),
                  blurRadius: size * 0.25,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Icon(
        style.icon,
        size: size * 0.56,
        color: active ? AppColors.white : colors.secondaryText,
      ),
    );
  }
}

/// Compact clickable league pill used on Home and Profile.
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
    final style = LeagueStyle.of(tier);
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: style.primary.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              LeagueEmblem(tier: tier, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailing!,
                  style: TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: style.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
