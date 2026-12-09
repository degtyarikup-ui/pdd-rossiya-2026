import 'package:flutter/material.dart';

/// Unified brand design tokens (matches PDD Russia light/dark palette).
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  final Color accent;
  final Color lightAccent;
  final Color primaryText;
  final Color secondaryText;
  final Color background;
  final Color cardBackground;
  final Color green;
  final Color greenLight;
  final Color red;
  final Color redLight;
  final Color gray;
  final Color searchFieldFill;
  final Color gold;
  final Color goldLightSurface;
  final Color divider;
  final Color white;
  final Color black;
  final bool isDark;

  const AppThemeColors({
    required this.accent,
    required this.lightAccent,
    required this.primaryText,
    required this.secondaryText,
    required this.background,
    required this.cardBackground,
    required this.green,
    required this.greenLight,
    required this.red,
    required this.redLight,
    required this.gray,
    required this.searchFieldFill,
    required this.gold,
    required this.goldLightSurface,
    required this.divider,
    this.white = const Color(0xFFFFFFFF),
    this.black = const Color(0xFF000000),
    required this.isDark,
  });

  static const light = AppThemeColors(
    accent: Color(0xFF0574F8),
    lightAccent: Color(0xFFE8F2FE),
    primaryText: Color(0xFF121212),
    secondaryText: Color(0xFF7B8194),
    background: Color(0xFFF8F8FA),
    cardBackground: Color(0xFFFFFFFF),
    green: Color(0xFF2BC280),
    greenLight: Color(0xFFE8F8F0),
    red: Color(0xFFED4621),
    redLight: Color(0xFFFFECE8),
    gray: Color(0xFFEFF0F4),
    searchFieldFill: Color(0xFFF2F2F7),
    gold: Color(0xFFFFA53C),
    goldLightSurface: Color(0xFFFFF7ED),
    divider: Color(0xFFE8E8E8),
    isDark: false,
  );

  static const dark = AppThemeColors(
    accent: Color(0xFF298BFE),
    lightAccent: Color(0xFF18283C),
    primaryText: Color(0xFFF2F3F7),
    secondaryText: Color(0xFF8A90A2),
    background: Color(0xFF121214),
    cardBackground: Color(0xFF1C1D22),
    green: Color(0xFF2BC280),
    greenLight: Color(0xFF162B1D),
    red: Color(0xFFED4621),
    redLight: Color(0xFF341717),
    gray: Color(0xFF25272E),
    searchFieldFill: Color(0xFF202229),
    gold: Color(0xFFFFA53C),
    goldLightSurface: Color(0xFF2E2215),
    divider: Color(0xFF22242B),
    isDark: true,
  );

  @override
  AppThemeColors copyWith({
    Color? accent,
    Color? lightAccent,
    Color? primaryText,
    Color? secondaryText,
    Color? background,
    Color? cardBackground,
    Color? green,
    Color? greenLight,
    Color? red,
    Color? redLight,
    Color? gray,
    Color? searchFieldFill,
    Color? gold,
    Color? goldLightSurface,
    Color? divider,
    Color? white,
    Color? black,
    bool? isDark,
  }) {
    return AppThemeColors(
      accent: accent ?? this.accent,
      lightAccent: lightAccent ?? this.lightAccent,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      background: background ?? this.background,
      cardBackground: cardBackground ?? this.cardBackground,
      green: green ?? this.green,
      greenLight: greenLight ?? this.greenLight,
      red: red ?? this.red,
      redLight: redLight ?? this.redLight,
      gray: gray ?? this.gray,
      searchFieldFill: searchFieldFill ?? this.searchFieldFill,
      gold: gold ?? this.gold,
      goldLightSurface: goldLightSurface ?? this.goldLightSurface,
      divider: divider ?? this.divider,
      white: white ?? this.white,
      black: black ?? this.black,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      accent: Color.lerp(accent, other.accent, t)!,
      lightAccent: Color.lerp(lightAccent, other.lightAccent, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      background: Color.lerp(background, other.background, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenLight: Color.lerp(greenLight, other.greenLight, t)!,
      red: Color.lerp(red, other.red, t)!,
      redLight: Color.lerp(redLight, other.redLight, t)!,
      gray: Color.lerp(gray, other.gray, t)!,
      searchFieldFill: Color.lerp(searchFieldFill, other.searchFieldFill, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldLightSurface: Color.lerp(
        goldLightSurface,
        other.goldLightSurface,
        t,
      )!,
      divider: Color.lerp(divider, other.divider, t)!,
      white: Color.lerp(white, other.white, t)!,
      black: Color.lerp(black, other.black, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

class AppColors {
  AppColors._();

  static AppThemeColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppThemeColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? AppThemeColors.dark
        : AppThemeColors.light;
  }
}

extension AppColorsContext on BuildContext {
  AppThemeColors get colors => AppColors.of(this);
}
