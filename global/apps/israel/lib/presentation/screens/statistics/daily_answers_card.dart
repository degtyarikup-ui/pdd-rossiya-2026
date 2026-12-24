import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/weekday_labels.dart';
import 'package:pdd_israel/l10n/l10n.dart';

import 'chart_gestures.dart';
import 'statistics_style.dart';

/// A missing local date predates tracking. An explicit zero is a recorded day.
class DailyAnswersCard extends StatefulWidget {
  const DailyAnswersCard({
    super.key,
    required this.counts,
    required this.today,
  });

  final Map<DateTime, int> counts;
  final DateTime today;

  @override
  State<DailyAnswersCard> createState() => _DailyAnswersCardState();
}

class _DailyAnswersCardState extends State<DailyAnswersCard> {
  int _period = 7;
  int _daysAgo = 0;

  @override
  void didUpdateWidget(DailyAnswersCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final today = DateUtils.dateOnly(widget.today);
    if (!DateUtils.isSameDay(today, oldWidget.today) ||
        widget.counts[today] != oldWidget.counts[today]) {
      _daysAgo = 0;
    }
  }

  void _changePeriod(int period) {
    if (_period == period) return;
    HapticFeedbackHelper.select();
    setState(() {
      _period = period;
      _daysAgo = math.min(_daysAgo, period - 1);
    });
  }

  void _select(int index) {
    final daysAgo = (_period - 1 - index).clamp(0, _period - 1);
    if (_daysAgo != daysAgo) setState(() => _daysAgo = daysAgo);
  }

  String _label(DateTime date, int index) => switch (_period - 1 - index) {
    0 => appL10n.statisticsToday,
    1 => appL10n.statisticsYesterday,
    _ => DateFormat.MMMMd(appL10n.localeName).format(date),
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final dates = List.generate(
      _period,
      (i) => DateUtils.addDaysToDate(widget.today, i + 1 - _period),
    );
    final values = dates.map((date) => widget.counts[date]).toList();
    values.last ??= 0;
    final counts = values.whereType<int>();
    final total = counts.reduce((a, b) => a + b);
    final limit = _upperBound(counts.reduce(math.max));
    final index = _period - 1 - _daysAgo;
    final selected = values[index]?.toString() ?? '—';
    final label = _label(dates[index], index);

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = statisticsPadding(constraints.maxWidth);
        final compact = constraints.maxWidth < 300;
        final caption = TextStyle(
          color: colors.statisticsMuted,
          fontSize: compact ? 13 : 14,
          fontWeight: FontWeight.w500,
          letterSpacing: -.15,
        );
        return Container(
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          padding: EdgeInsets.fromLTRB(padding, padding, padding, padding - 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    appL10n.statisticsByDay,
                    style: statisticsHeading.copyWith(
                      color: colors.primaryText,
                      fontSize: compact
                          ? 16
                          : padding == 14
                          ? 17
                          : 18,
                    ),
                  ),
                  _periodSelector(colors, compact),
                ],
              ),
              const SizedBox(height: 7),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 8,
                children: [
                  Text.rich(
                    TextSpan(
                      style: caption,
                      children: [
                        TextSpan(
                          text: selected,
                          style: TextStyle(
                            color: colors.primaryText,
                            fontSize: compact ? 28 : 32,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.9,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        TextSpan(
                          text: ' $label',
                          style: const TextStyle(wordSpacing: 3),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text.rich(
                      TextSpan(
                        style: caption,
                        children: [
                          TextSpan(
                            text: '${appL10n.statisticsPeriodTotal(_period)} ',
                          ),
                          TextSpan(
                            text: '$total',
                            style: TextStyle(
                              color: colors.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _chart(colors, dates, values, limit, index),
            ],
          ),
        );
      },
    );
  }

  Widget _periodSelector(AppThemeColors colors, bool compact) => Material(
    color: colors.gray,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final period in const [7, 30])
            Flexible(
              child: Semantics(
                button: true,
                selected: _period == period,
                child: InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => _changePeriod(period),
                  child: Ink(
                    decoration: BoxDecoration(
                      color: _period == period ? colors.accent : null,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 5 : 8,
                      vertical: 7,
                    ),
                    child: Text(
                      appL10n.statisticsPeriod(period),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: compact ? 11 : 12,
                        height: 16 / 12,
                        color: _period == period
                            ? colors.white
                            : colors.statisticsMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _chart(
    AppThemeColors colors,
    List<DateTime> dates,
    List<int?> values,
    int limit,
    int index,
  ) {
    final style = TextStyle(
      fontSize: 11.5,
      height: 14 / 11.5,
      fontWeight: FontWeight.w500,
      color: colors.statisticsMuted,
    );
    String describe(int i) => '${values[i] ?? '—'} ${_label(dates[i], i)}';
    return Semantics(
      container: true,
      slider: true,
      label: appL10n.statisticsByDay,
      value: describe(index),
      decreasedValue: index > 0 ? describe(index - 1) : null,
      onDecrease: index > 0 ? () => _select(index - 1) : null,
      increasedValue: index < _period - 1 ? describe(index + 1) : null,
      onIncrease: index < _period - 1 ? () => _select(index + 1) : null,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 18, maxWidth: 54),
            child: SizedBox(
              height: _plotHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final tick in [limit, limit ~/ 2, 0])
                    SizedBox(
                      height: 14,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('$tick', style: style),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final rtl = Directionality.of(context) == TextDirection.rtl;
                void pick(Offset point) {
                  final x = rtl ? width - point.dx : point.dx;
                  final fraction = (x / width - _edge) / (1 - 2 * _edge);
                  final nearest = (fraction * (_period - 1)).round();
                  // Sparse month labels are inset at the edges. Tapping their
                  // text should select the printed date, not its neighbour.
                  if (point.dy >= _plotHeight && _period == 30) {
                    _select(
                      _tickIndices(width).reduce(
                        (a, b) =>
                            (a - nearest).abs() < (b - nearest).abs() ? a : b,
                      ),
                    );
                  } else {
                    _select(nearest);
                  }
                }

                return ChartGestures(
                  key: const ValueKey('daily-answers-plot'),
                  index: index,
                  count: _period,
                  onSelect: _select,
                  pick: pick,
                  child: Column(
                    children: [
                      Transform.flip(
                        flipX: rtl,
                        child: CustomPaint(
                          size: Size(width, _plotHeight),
                          painter: _DailyPlot(values, limit, index, colors),
                        ),
                      ),
                      const SizedBox(height: 5),
                      _ticks(dates, width, index, style, colors.statisticsPlot),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 3),
        ],
      ),
    );
  }

  List<int> _tickIndices(double width) => _period == 7
      ? const [0, 1, 2, 3, 4, 5, 6]
      : width < 225
      ? const [0, 14, 29]
      : const [0, 7, 14, 21, 29];

  Widget _ticks(
    List<DateTime> dates,
    double width,
    int index,
    TextStyle style,
    Color active,
  ) {
    final weekly = _period == 7;
    final ticks = _tickIndices(width);
    final weekdays = weekdayShortLabels();
    final locale = appL10n.localeName;
    final format = weekly
        ? null
        : DateFormat(locale == 'en' ? 'MM/dd' : 'dd.MM', locale);
    final cell = math.min(width / ticks.length, weekly ? 30.0 : 40.0);
    return SizedBox(
      height: 16,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final i in ticks)
            PositionedDirectional(
              width: cell,
              height: 16,
              start: (_x(i, _period, width) - cell / 2).clamp(
                weekly ? -12.0 : -6.0,
                width - cell + (weekly ? 12 : 6),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  weekly
                      ? weekdays[dates[i].weekday - 1]
                      : format!.format(dates[i]),
                  style: i == index
                      ? style.copyWith(
                          color: active,
                          fontWeight: FontWeight.w700,
                        )
                      : style,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _plotHeight = 104.0;
const _edge = 6 / 274;
double _x(int i, int period, double width) =>
    width * (_edge + (1 - 2 * _edge) * i / (period - 1));

int _upperBound(int max) {
  if (max <= 4) return 4;
  final step = switch (max) {
    <= 10 => 2,
    <= 20 => 4,
    <= 100 => 10,
    _ => 2 * math.pow(10, max.toString().length - 2).toInt(),
  };
  return ((max + step - 1) ~/ step) * step;
}

class _DailyPlot extends CustomPainter {
  const _DailyPlot(this.values, this.limit, this.index, this.colors);

  final List<int?> values;
  final int limit;
  final int index;
  final AppThemeColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final weekly = values.length == 7;
    final ink = colors.statisticsPlot;
    final paint = Paint()..strokeWidth = 1;
    const top = 7.0;
    final base = size.height - top;
    final left = _edge * size.width;
    final right = size.width - left;
    paint.color = colors.isDark ? const Color(0xff2b2d34) : colors.divider;
    for (final y in [top, size.height / 2]) {
      for (var x = left; x < right; x += 7) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, right), y), paint);
      }
    }
    canvas.drawLine(Offset(left, base), Offset(right, base), paint);
    final points = [
      for (final (i, count) in values.indexed)
        count == null
            ? null
            : Offset(
                _x(i, values.length, size.width),
                base - (base - top) * count / limit,
              ),
    ];
    final line = Path();
    final area = Path();
    // Close each contiguous stretch separately, so a gap never becomes a zero.
    Offset? previous;
    for (final p in points) {
      if (p == null) {
        previous = null;
        continue;
      }
      if (previous == null) {
        line.moveTo(p.dx, p.dy);
      } else {
        final k = (p.dx - previous.dx) * .4;
        line.cubicTo(previous.dx + k, previous.dy, p.dx - k, p.dy, p.dx, p.dy);
        area
          ..moveTo(previous.dx, base)
          ..lineTo(previous.dx, previous.dy)
          ..cubicTo(previous.dx + k, previous.dy, p.dx - k, p.dy, p.dx, p.dy)
          ..lineTo(p.dx, base)
          ..close();
      }
      previous = p;
    }
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [ink.withValues(alpha: .19), ink.withValues(alpha: .012)],
    );
    canvas.drawPath(
      area,
      Paint()..shader = gradient.createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = weekly ? 2.7 : 2.1
        ..color = ink,
    );
    for (final point in points.whereType<Offset>()) {
      canvas.drawCircle(point, weekly ? 4.45 : 2.65, paint..color = ink);
      canvas.drawCircle(
        point,
        weekly ? 2.25 : 1.25,
        paint..color = colors.cardBackground,
      );
    }
    final x = _x(index, values.length, size.width);
    paint.color = ink.withValues(alpha: .38);
    for (var y = 5.0; y < base; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 3, base)), paint);
    }
    final current = points[index];
    if (current == null) return;
    canvas.drawCircle(current, 9, paint..color = ink.withValues(alpha: .14));
    canvas.drawCircle(current, 6.5, paint..color = colors.cardBackground);
    canvas.drawCircle(current, 4.5, paint..color = ink);
  }

  @override
  bool shouldRepaint(_DailyPlot oldDelegate) =>
      index != oldDelegate.index ||
      colors != oldDelegate.colors ||
      !listEquals(values, oldDelegate.values);
}
