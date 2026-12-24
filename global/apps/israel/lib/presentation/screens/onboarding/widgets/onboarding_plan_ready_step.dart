import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/services/onboarding_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_heading.dart';

/// Экран 4 онбординга: дата готовности к экзамену по выбранному темпу и
/// краткие факты о базе.
class OnboardingPlanReadyStep extends StatefulWidget {
  const OnboardingPlanReadyStep({
    super.key,
    required this.category,
    required this.pace,
    this.now,
  });

  final TicketCategory category;
  final OnboardingPace pace;
  final DateTime? now;

  @override
  State<OnboardingPlanReadyStep> createState() =>
      _OnboardingPlanReadyStepState();
}

class _OnboardingPlanReadyStepState extends State<OnboardingPlanReadyStep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _chartController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _chartController.value = 1;
    } else if (!_started) {
      _started = true;
      _chartController.forward();
    }
  }

  @override
  void dispose() {
    _chartController.dispose();
    super.dispose();
  }

  String _formatShortDate(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    try {
      return DateFormat.MMMd(locale).format(date);
    } catch (_) {
      final d = date.day.toString().padLeft(2, '0');
      final m = date.month.toString().padLeft(2, '0');
      return '$d.$m';
    }
  }

  String _formatHeadlineDate(BuildContext context, DateTime date) {
    final localeObj = Localizations.localeOf(context);
    final locale = localeObj.toLanguageTag();
    try {
      if (localeObj.languageCode == 'en') {
        return DateFormat.MMMd(locale).format(date);
      }
      return DateFormat.MMMMd(locale).format(date);
    } catch (_) {
      return _formatShortDate(context, date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final config = CountryConfig.current;
    final rules = config.examRules;
    final questions = widget.category.questionCount(l10n.localeName);
    final baseNow = widget.now ?? DateTime.now();
    final targetDate = DateTime(
      baseNow.year,
      baseNow.month,
      baseNow.day + widget.pace.forecastDays,
    );
    final axisDateLabel = _formatShortDate(context, targetDate);
    final headlineDateLabel = _formatHeadlineDate(context, targetDate);
    final categoryLabel = widget.category.label;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final compact = availableHeight < 530;
        final topPad = compact ? 4.0 : 12.0;
        final sectionGap = compact ? 12.0 : 22.0;
        final chartHeight = (availableHeight * (compact ? .23 : .285)).clamp(
          92.0,
          216.0,
        );
        final itemVerticalPad = compact
            ? 8.0
            : (availableHeight * .022).clamp(10.0, 18.0);

        return SingleChildScrollView(
          key: const ValueKey('onboarding-step-3-scroll'),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  topPad,
                  AppDimensions.screenPadding,
                  8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OnboardingHeading(
                      title: l10n.onboardingPlanReadyTitle(headlineDateLabel),
                      subtitle: config.hasCdCategory
                          ? l10n.onboardingPlanReadySubtitle(
                              categoryLabel,
                              widget.pace.minutesPerDay,
                            )
                          : l10n.onboardingPlanReadyPaceOnlySubtitle(
                              widget.pace.minutesPerDay,
                            ),
                      compact: compact,
                    ),
                    SizedBox(height: sectionGap),
                    _ReadinessForecastCard(
                      todayLabel: l10n.onboardingForecastToday,
                      targetDateLabel: axisDateLabel,
                      chartHeight: chartHeight,
                      animation: _chartController,
                    ),
                    SizedBox(height: sectionGap),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.cardBackground,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: colors.divider),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          children: [
                            for (final (index, item) in [
                              (
                                Icons.style_rounded,
                                colors.accent,
                                colors.lightAccent,
                                l10n.onboardingPlanItemTickets(
                                  (questions / rules.mainCount).ceil(),
                                  questions,
                                ),
                              ),
                              (
                                Icons.timer_rounded,
                                colors.goldStroke,
                                colors.goldLightSurface,
                                l10n.onboardingPlanItemExam(
                                  rules.mainCount,
                                  rules.totalMinutes,
                                  rules.maxMistakes,
                                ),
                              ),
                              (
                                Icons.offline_pin_rounded,
                                colors.greenStroke,
                                colors.greenLight,
                                l10n.onboardingPlanItemOffline,
                              ),
                            ].indexed) ...[
                              if (index > 0)
                                Divider(height: 1, indent: compact ? 36 : 46),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: itemVerticalPad,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: compact ? 28 : 34,
                                      height: compact ? 28 : 34,
                                      decoration: BoxDecoration(
                                        color: item.$3,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        item.$1,
                                        color: item.$2,
                                        size: compact ? 17 : 21,
                                      ),
                                    ),
                                    SizedBox(width: compact ? 8 : 12),
                                    Expanded(
                                      child: Text(
                                        item.$4,
                                        style: TextStyle(
                                          fontSize: compact ? 13.5 : 15.5,
                                          fontWeight: FontWeight.w600,
                                          height: 1.28,
                                          color: colors.primaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ).withScrollFade(backgroundColor: Colors.transparent);
      },
    );
  }
}

class _ReadinessForecastCard extends StatelessWidget {
  const _ReadinessForecastCard({
    required this.todayLabel,
    required this.targetDateLabel,
    required this.chartHeight,
    required this.animation,
  });

  final String todayLabel;
  final String targetDateLabel;
  final double chartHeight;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.divider, width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(chartHeight < 130 ? 12 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: chartHeight,
                child: AnimatedBuilder(
                  animation: animation,
                  builder: (context, _) {
                    final progress = Curves.easeOutCubic.transform(
                      animation.value,
                    );
                    // Mirror only the plot. The date labels already follow
                    // the reading direction of the surrounding Row/Wrap.
                    return Transform.flip(
                      key: const ValueKey('onboarding-forecast-plot'),
                      flipX: Directionality.of(context) == TextDirection.rtl,
                      child: CustomPaint(
                        size: Size(double.infinity, chartHeight),
                        painter: _ForecastCurvePainter(
                          progress: progress,
                          startColor: colors.accent,
                          midColor: Color.lerp(
                            colors.accent,
                            colors.greenStroke,
                            .6,
                          )!,
                          endColor: colors.greenStroke,
                          axisColor: colors.divider,
                          surfaceColor: colors.cardBackground,
                          flagDarkColor: colors.primaryText,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            SizedBox(height: chartHeight < 130 ? 4 : 10),
            if (largeText)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    todayLabel,
                    style: TextStyle(fontSize: 13, color: colors.secondaryText),
                  ),
                  Text(
                    targetDateLabel,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                    ),
                  ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    todayLabel,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: colors.secondaryText,
                    ),
                  ),
                  Text(
                    targetDateLabel,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ForecastCurvePainter extends CustomPainter {
  const _ForecastCurvePainter({
    required this.progress,
    required this.startColor,
    required this.midColor,
    required this.endColor,
    required this.axisColor,
    required this.surfaceColor,
    required this.flagDarkColor,
  });

  final double progress;
  final Color startColor;
  final Color midColor;
  final Color endColor;
  final Color axisColor;
  final Color surfaceColor;
  final Color flagDarkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final leftX = 12.0;
    final rightX = size.width - 16.0;
    final bottomY = size.height - 10.0;
    final topY = 24.0;

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.2;

    for (var i = 1; i <= 3; i++) {
      final y = bottomY - (bottomY - topY) * i / 3;
      for (double x = leftX; x < rightX - 4; x += 9) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), axisPaint);
      }
    }
    canvas.drawLine(Offset(leftX, bottomY), Offset(rightX, bottomY), axisPaint);

    final fullCurve = Path()
      ..moveTo(leftX, bottomY)
      ..cubicTo(
        leftX + (rightX - leftX) * 0.34,
        bottomY - 2,
        leftX + (rightX - leftX) * 0.62,
        topY + 4,
        rightX,
        topY,
      );

    final metrics = fullCurve.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final clamped = progress.clamp(0.0, 1.0);
    final drawLen = metric.length * clamped;
    final partial = metric.extractPath(0, drawLen);
    final currentEnd =
        metric.getTangentForOffset(drawLen)?.position ?? Offset(leftX, bottomY);

    if (drawLen > 1) {
      final fillPath = Path.from(partial)
        ..lineTo(currentEnd.dx, bottomY)
        ..lineTo(leftX, bottomY)
        ..close();

      final chartRect = Rect.fromLTRB(leftX, topY, rightX, bottomY);
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            startColor.withValues(alpha: 0.08),
            midColor.withValues(alpha: 0.14),
            endColor.withValues(alpha: 0.24),
          ],
        ).createShader(chartRect);
      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [startColor, midColor, endColor],
        ).createShader(chartRect);
      canvas.drawPath(partial, strokePaint);
    }

    // Стартовая точка «Сегодня».
    canvas.drawCircle(
      Offset(leftX, bottomY),
      6.5,
      Paint()..color = surfaceColor,
    );
    canvas.drawCircle(Offset(leftX, bottomY), 4.5, Paint()..color = startColor);

    // Финишная точка 100% + клетчатый флажок.
    if (clamped > 0.85) {
      final endAlpha = ((clamped - 0.85) / 0.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(rightX, topY),
        8.5,
        Paint()..color = surfaceColor.withValues(alpha: endAlpha),
      );
      canvas.drawCircle(
        Offset(rightX, topY),
        6.5,
        Paint()..color = endColor.withValues(alpha: endAlpha),
      );
      canvas.drawCircle(
        Offset(rightX, topY),
        2.5,
        Paint()..color = surfaceColor.withValues(alpha: endAlpha),
      );

      _paintFinishFlag(
        canvas,
        poleBottom: Offset(rightX, topY - 2),
        alpha: endAlpha,
      );
    }
  }

  void _paintFinishFlag(
    Canvas canvas, {
    required Offset poleBottom,
    required double alpha,
  }) {
    final poleTop = Offset(poleBottom.dx, poleBottom.dy - 18);
    final polePaint = Paint()
      ..color = flagDarkColor.withValues(alpha: 0.7 * alpha)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(poleBottom, poleTop, polePaint);

    const cols = 4;
    const rows = 3;
    const cell = 3.2;
    final flagLeft = poleTop.dx + 0.8;
    final flagTop = poleTop.dy;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final isDark = (r + c).isEven;
        final rect = Rect.fromLTWH(
          flagLeft + c * cell,
          flagTop + r * cell,
          cell,
          cell,
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = (isDark ? flagDarkColor : surfaceColor).withValues(
              alpha: alpha,
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ForecastCurvePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.startColor != startColor ||
      oldDelegate.midColor != midColor ||
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.flagDarkColor != flagDarkColor ||
      oldDelegate.endColor != endColor ||
      oldDelegate.axisColor != axisColor;
}
