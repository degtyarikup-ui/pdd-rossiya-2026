import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';

extension StatisticsColors on AppThemeColors {
  Color get statisticsMuted => secondaryText;
  Color get statisticsPlot => accent;
  Color get statisticsTrack =>
      Color.lerp(cardBackground, secondaryText, isDark ? .22 : .12)!;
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
