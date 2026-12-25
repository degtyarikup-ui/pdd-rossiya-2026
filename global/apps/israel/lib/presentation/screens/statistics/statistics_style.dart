import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';

extension StatisticsColors on AppThemeColors {
  // Slightly stronger contrast than secondaryText for the small chart labels.
  Color get statisticsMuted =>
      isDark ? const Color(0xffa2a9b9) : const Color(0xff70798b);
  Color get statisticsPlot => isDark ? const Color(0xff489eff) : accent;
  Color get statisticsTrack => isDark ? lightBlueGray : const Color(0xffe4e8ef);
}

double statisticsPadding(double width) => width < 300
    ? AppDimensions.spacingM
    : width < 344
    ? 14
    : AppDimensions.spacingL;

const statisticsHeading = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w700,
  height: 1.22,
  letterSpacing: -.4,
);
