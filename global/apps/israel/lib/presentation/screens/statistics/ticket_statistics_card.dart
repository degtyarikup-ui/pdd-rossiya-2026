import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/services/usage_reporter.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/training/training_screen.dart';
import 'package:pdd_israel/presentation/widgets/question_number_chip.dart';

import 'chart_gestures.dart';
import 'statistics_style.dart';
import 'study_statistics.dart';

class TicketStatisticsCard extends StatefulWidget {
  const TicketStatisticsCard({super.key, required this.statistics});

  final StudyStatistics statistics;

  @override
  State<TicketStatisticsCard> createState() => _TicketStatisticsCardState();
}

class _TicketStatisticsCardState extends State<TicketStatisticsCard> {
  late int _selected = widget.statistics.latestTicketIndex;

  @override
  void didUpdateWidget(TicketStatisticsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selected >= widget.statistics.tickets.length) {
      _selected = widget.statistics.latestTicketIndex;
    }
  }

  void _select(int index) {
    final next = index.clamp(0, widget.statistics.tickets.length - 1);
    if (next == _selected) return;
    HapticFeedbackHelper.select();
    setState(() => _selected = next);
  }

  void _study(TicketStats ticket, int index) {
    HapticFeedbackHelper.tap();
    final questions = ticket.questions.map((q) => q.toMap()).toList();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TrainingScreen(
          questions: questions,
          title: appL10n.ticketNumber(ticket.number),
          startIndex: index,
          usageFeature: UsageFeature.tickets,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tickets = widget.statistics.tickets;
    final ticket = tickets[_selected];
    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = statisticsPadding(constraints.maxWidth);
        final compact = constraints.maxWidth < 300;
        final title = TextStyle(
          fontSize: compact ? 14 : 16,
          fontWeight: FontWeight.w700,
          height: 1.25,
          letterSpacing: -.35,
          color: colors.primaryText,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(pad, pad, pad, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _heading(
                      Text(
                        appL10n.tickets,
                        style: statisticsHeading.copyWith(
                          color: colors.primaryText,
                          fontSize: compact ? 16 : 18,
                        ),
                      ),
                      appL10n.statisticsPassed,
                      widget.statistics.passed,
                      tickets.length,
                      compact ? 13 : 14,
                      colors,
                    ),
                    _TicketStrip(
                      tickets: tickets,
                      index: _selected,
                      onSelect: _select,
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 26,
                child: CustomPaint(painter: _Perforation(colors)),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _heading(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/home_icon_tickets.png',
                            width: compact ? 19 : 22,
                            height: compact ? 19 : 22,
                            color: colors.accent,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              appL10n.statisticsTicket(ticket.number),
                              style: title,
                            ),
                          ),
                        ],
                      ),
                      toBeginningOfSentenceCase(appL10n.progressCorrect),
                      ticket.correct,
                      ticket.questions.length,
                      compact ? 12 : 13,
                      colors,
                    ),
                    const SizedBox(height: AppDimensions.spacingM),
                    _QuestionGrid(
                      ticket: ticket,
                      onTap: (i) => _study(ticket, i),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _heading(
    Widget title,
    String label,
    int count,
    int total,
    double fontSize,
    AppThemeColors colors,
  ) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        title,
        Text.rich(
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              color: colors.statisticsMuted,
            ),
            children: [
              TextSpan(
                text: appL10n.valueOfTotal(count, total),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TicketStrip extends StatelessWidget {
  const _TicketStrip({
    required this.tickets,
    required this.index,
    required this.onSelect,
  });

  final List<TicketStats> tickets;
  final int index;
  final ValueChanged<int> onSelect;

  String _describe(int i) {
    final ticket = tickets[i];
    return '${appL10n.statisticsTicket(ticket.number)}, ${appL10n.statisticsCorrectOf(ticket.correct, ticket.questions.length)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final count = tickets.length;
    return Semantics(
      slider: true,
      label: appL10n.tickets,
      value: _describe(index),
      decreasedValue: index > 0 ? _describe(index - 1) : null,
      onDecrease: index > 0 ? () => onSelect(index - 1) : null,
      increasedValue: index + 1 < count ? _describe(index + 1) : null,
      onIncrease: index + 1 < count ? () => onSelect(index + 1) : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final step = width / count;
          final rtl = Directionality.of(context) == TextDirection.rtl;
          final scale =
              MediaQuery.textScalerOf(context).scale(12).clamp(12.0, 16.0) / 12;
          final tagWidth = math.min(width, 26 * scale);
          final tagHeight = 20 * scale;
          double center(int i) => (i + .5) * step;
          double start(int i) =>
              (center(i) - tagWidth / 2).clamp(0.0, width - tagWidth);
          // Licence classes have 38–47 tickets. Avoid colliding labels for
          // e.g. ticket 40 and the last ticket when the bank has 43.
          final ticks = <int>[];
          for (final i in [
            0,
            count - 1,
            for (int j = 9; j < count; j += 10) j,
          ]) {
            if ((start(i) - start(index)).abs() > tagWidth &&
                ticks.every((j) => (start(i) - start(j)).abs() > tagWidth)) {
              ticks.add(i);
            }
          }
          return ChartGestures(
            key: const ValueKey('ticket-statistics-plot'),
            index: index,
            count: count,
            onSelect: onSelect,
            pick: (position) => onSelect(
              ((rtl ? width - position.dx : position.dx) / step).floor(),
            ),
            child: Column(
              children: [
                const SizedBox(height: 15),
                Transform.flip(
                  flipX: rtl,
                  child: CustomPaint(
                    size: Size(width, 47),
                    painter: _TicketBars(tickets, index, colors),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: tagHeight,
                  width: width,
                  child: Stack(
                    children: [
                      for (final i in ticks)
                        PositionedDirectional(
                          start: start(i),
                          width: tagWidth,
                          height: tagHeight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${tickets[i].number}',
                              style: TextStyle(
                                color: colors.statisticsMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      PositionedDirectional(
                        start: start(index),
                        width: tagWidth,
                        height: tagHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.primaryText,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${tickets[index].number}',
                              style: TextStyle(
                                color: colors.cardBackground,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TicketBars extends CustomPainter {
  const _TicketBars(this.tickets, this.index, this.colors);

  final List<TicketStats> tickets;
  final int index;
  final AppThemeColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final step = size.width / tickets.length;
    final barWidth = step - math.min(2, step * .3);
    for (final (i, ticket) in tickets.indexed) {
      final x = (i + .5) * step;
      void draw(Color color, double height) {
        final rect = Rect.fromCenter(
          center: Offset(x, size.height - height / 2),
          width: barWidth,
          height: height,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          paint..color = color,
        );
      }

      if (i == index) {
        draw(colors.primaryText.withValues(alpha: .1), size.height + 4);
      }
      final color = i == index
          ? colors.primaryText
          : ticket.passed
          ? colors.green
          : ticket.started
          ? colors.accent
          : colors.statisticsTrack;
      draw(
        color,
        math.max(4.0, size.height * ticket.correct / ticket.questions.length),
      );
    }
  }

  @override
  bool shouldRepaint(_TicketBars old) =>
      tickets != old.tickets || index != old.index || colors != old.colors;
}

class _Perforation extends CustomPainter {
  const _Perforation(this.colors);
  final AppThemeColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = colors.statisticsTrack;
    final y = size.height / 2;
    for (double x = 9; x < size.width - 10; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 5, y), paint);
    }
    canvas.clipRect(Offset.zero & size);
    paint.color = colors.background;
    canvas.drawCircle(Offset(0, y), 6.5, paint);
    canvas.drawCircle(Offset(size.width, y), 6.5, paint);
  }

  @override
  bool shouldRepaint(_Perforation old) => colors != old.colors;
}

class _QuestionGrid extends StatelessWidget {
  const _QuestionGrid({required this.ticket, required this.onTap});

  final TicketStats ticket;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaled = MediaQuery.textScalerOf(context).scale(12);
        final columns = constraints.maxWidth >= (scaled * 1.5 + 7) * 10
            ? 10
            : constraints.maxWidth >= (scaled * 1.5 + 7) * 5
            ? 5
            : 4;
        final gap = constraints.maxWidth < 300 ? 3.0 : 4.0;
        final height = math.max(34.0, scaled * 2);
        final results = ticket.results;

        Widget chip(int i) {
          final (background, status) = switch (results[i]) {
            true => (colors.green, appL10n.correctAnswer),
            false => (colors.red, appL10n.statisticsWrong),
            null => (colors.gray, appL10n.statisticsUnanswered),
          };
          return Semantics(
            button: true,
            excludeSemantics: true,
            label: '${appL10n.questionOfTotal(i + 1, results.length)}, $status',
            onTap: () => onTap(i),
            child: QuestionNumberChip(
              number: i + 1,
              muted: results[i] == null,
              backgroundColor: background,
              trailingGap: 0,
              onTap: () => onTap(i),
            ),
          );
        }

        return Column(
          spacing: 5,
          children: [
            for (int row = 0; row < results.length; row += columns)
              SizedBox(
                height: height,
                child: Row(
                  spacing: gap,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = row; i < row + columns; i++)
                      Expanded(
                        child: i < results.length
                            ? chip(i)
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
