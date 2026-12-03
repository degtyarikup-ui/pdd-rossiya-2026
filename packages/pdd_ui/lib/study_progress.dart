import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';

class PddStudyMetric {
  const PddStudyMetric(this.value, this.label, {this.color});

  final String value;
  final String label;
  final Color? color;
}

class PddStudyProgress extends StatelessWidget {
  const PddStudyProgress({
    super.key,
    required this.readiness,
    required this.readinessLabel,
    required this.metrics,
  });

  final int readiness;
  final String readinessLabel;
  final List<PddStudyMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ReadinessGauge(percent: readiness),
              const SizedBox(width: AppDimensions.spacingL),
              Expanded(
                child: Text(
                  readinessLabel,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    letterSpacing: -0.1,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingL),
          Divider(height: 1, thickness: 1, color: colors.divider),
          const SizedBox(height: AppDimensions.spacingM),
          Row(
            children: [
              for (final (index, metric) in metrics.indexed) ...[
                if (index > 0) const _MicroDivider(),
                _Micro(
                  value: metric.value,
                  label: metric.label,
                  color: metric.color,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Дуга готовности. Форма выбрана не случайно: это приборная шкала —
/// из мира предмета, а не абстрактное кольцо.
class ReadinessGauge extends StatelessWidget {
  const ReadinessGauge({super.key, required this.percent});

  final int percent;

  static const double _width = 118;
  static const double _arcHeight = 64;
  static const double _totalHeight = _arcHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      width: _width,
      height: _totalHeight,
      child: Stack(
        children: [
          // Дуга занимает только верх; подпись живёт под её концами, иначе
          // скруглённые концы налезают на текст.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: CustomPaint(
              size: const Size(_width, _arcHeight),
              painter: _GaugePainter(
                percent / 100,
                trackColor: colors.divider,
                fillColor: colors.accent,
              ),
            ),
          ),
          // Число — внутри полукруга. FittedBox страхует «100%»: оно шире
          // «1%», а внутренний просвет дуги вверху сужается — без него
          // длинное значение легло бы на саму дугу.
          Positioned(
            // По низу: нижняя граница цифр совпадает с нижним краем дуги.
            bottom: 0,
            left: 18,
            right: 18,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    // Нижний выносной элемент шрифта исключён из разметки строки:
                    // тогда нижняя граница блока совпадает с основанием цифр, и
                    // «bottom: 0» ставит их ровно на уровень концов дуги. Иначе
                    // пришлось бы угадывать размер выносного элемента константой.
                    textHeightBehavior: const TextHeightBehavior(
                      applyHeightToFirstAscent: false,
                      applyHeightToLastDescent: false,
                    ),
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$percent',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            height: 1,
                            letterSpacing: -0.8,
                            color: colors.primaryText,
                          ),
                        ),
                        TextSpan(
                          text: '%',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: 1,
                            color: colors.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(
    this.progress, {
    required this.trackColor,
    required this.fillColor,
  });

  /// 0..1 — доля заполнения дуги.
  final double progress;
  final Color trackColor;
  final Color fillColor;

  static const double _stroke = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.width - _stroke) / 2;
    final center = Offset(size.width / 2, size.height - _stroke / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;

    // Полукруг: от «9 часов» по часовой стрелке до «3 часов».
    canvas.drawArc(rect, math.pi, math.pi, false, track);

    if (progress <= 0) return;

    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, math.pi, math.pi * progress.clamp(0, 1), false, fill);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.fillColor != fillColor;
}

class _Micro extends StatelessWidget {
  const _Micro({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.1,
                letterSpacing: -0.3,
                color: color ?? colors.primaryText,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              height: 1.1,
              color: colors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _MicroDivider extends StatelessWidget {
  const _MicroDivider();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(width: 1, height: 26, color: colors.divider);
  }
}
