import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/statistics/statistics_style.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';

/// Компактный вход в статистику. Доля верных ответов считается от всей базы
/// выбранной категории, включая вопросы, на которые ещё не отвечали.
class ProgressPanelCard extends StatelessWidget {
  const ProgressPanelCard({
    super.key,
    required this.stats,
    required this.onTap,
  });

  final Map<String, int> stats;
  final VoidCallback onTap;

  static final _labelParts = RegExp(r'(\d+)|\D+');
  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 12, 10, 12);
  static const _iconSize = 22.0;
  static const _percentSize = 17.0;
  static const _lineHeight = 1.2;
  static const _railHeight = 6.0;

  /// На главной оставшееся место поровну делят ряды режимов. Если крупный
  /// текст переносится, карточка может расти и экран прокручивается целиком.
  static double heightFor(TextScaler scaler) =>
      _padding.vertical +
      math.max(_iconSize, scaler.scale(_percentSize) * _lineHeight) +
      AppDimensions.spacingS +
      _railHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final total = stats['totalQuestions'] ?? 0;
    final correct = stats['correctAnswers'] ?? 0;
    final complete = total > 0 && correct == total;
    // Округление на последнем вопросе не должно досрочно заполнять шкалу.
    final percent = total <= 0
        ? 0
        : complete
        ? 100
        : (100 * correct / total).round().clamp(0, 99);
    // Пока нет данных, показываем вход в статистику без фиктивных «0 из 0».
    final label = total > 0
        ? appL10n.statisticsCorrectOf(correct, total)
        : appL10n.studyStatistics;
    return Semantics(
      button: true,
      label: appL10n.studyStatistics,
      value: total > 0 ? '$label, $percent%' : null,
      onTap: onTap,
      excludeSemantics: true,
      child: AppPressFeedback(
        pressedScale: .975,
        child: Material(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: _padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    spacing: 5,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              for (final part in _labelParts.allMatches(label))
                                TextSpan(
                                  text: part[0],
                                  style: part[1] != null
                                      ? const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        )
                                      : null,
                                ),
                            ],
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: colors.primaryText,
                            height: _lineHeight,
                            letterSpacing: -.2,
                          ),
                        ),
                      ),
                      if (total > 0)
                        Text(
                          '$percent%',
                          style: TextStyle(
                            fontSize: _percentSize,
                            fontWeight: FontWeight.w700,
                            color: complete ? colors.green : colors.accent,
                            height: _lineHeight,
                            letterSpacing: -.45,
                          ),
                        ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: _iconSize,
                        color: colors.secondaryText,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: LinearProgressIndicator(
                      value: percent / 100,
                      minHeight: _railHeight,
                      borderRadius: BorderRadius.circular(_railHeight),
                      color: complete ? colors.green : colors.accent,
                      backgroundColor: colors.statisticsTrack,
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
