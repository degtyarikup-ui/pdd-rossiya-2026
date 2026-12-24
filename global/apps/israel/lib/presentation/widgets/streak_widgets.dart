import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/weekday_labels.dart';
import 'package:pdd_israel/data/models/streak.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/statistics/statistics_style.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_israel/presentation/widgets/flame_icon.dart';
import 'package:pdd_israel/presentation/widgets/streak_calendar_sheet.dart';

/// Use calendar dates even on weeks where local clocks change.
List<DateTime> currentWeekDays(DateTime today) =>
    List.generate(7, (i) => Streak.shiftDay(today, i + 1 - today.weekday));

class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.streak, this.today, this.onTap});

  final Streak streak;
  final DateTime? today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final now = Streak.day(today ?? DateTime.now());
    final days = currentWeekDays(now);
    final labels = weekdayShortLabels();
    final active = [
      for (final day in days) !day.isAfter(now) && streak.hasActivityOn(day),
    ];
    final doneToday = active[now.weekday - 1];
    final words = appL10n.streakDaysWord(streak.current);
    final handleTap =
        onTap ??
        () {
          HapticFeedbackHelper.tap();
          showStreakCalendarSheet(context, streak: streak, today: today);
        };
    final animated =
        active.contains(true) &&
        !MediaQuery.disableAnimationsOf(context) &&
        (ModalRoute.isCurrentOf(context) ?? true);

    return Semantics(
      button: true,
      label: '${streak.current} $words',
      value: [
        doneToday ? appL10n.streakToday : appL10n.streakTodayPending,
        for (var i = 0; i < 7; i++)
          if (active[i]) '${labels[i]}, ${appL10n.streakCalendarStudied}',
      ].join('. '),
      onTap: handleTap,
      excludeSemantics: true,
      child: AppPressFeedback(
        pressedScale: .975,
        child: Material(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: handleTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${streak.current}',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -.9,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                TextSpan(
                                  text: ' $words',
                                  style: const TextStyle(wordSpacing: 1.5),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.15,
                              letterSpacing: -.35,
                              fontWeight: FontWeight.w600,
                              color: colors.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingS),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.secondaryText,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  StreakWeekStrip(
                    labels: labels,
                    active: active,
                    todayIndex: now.weekday - 1,
                    animated: animated,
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

class StreakWeekStrip extends StatefulWidget {
  const StreakWeekStrip({
    super.key,
    required this.labels,
    required this.active,
    required this.todayIndex,
    required this.animated,
  });

  final List<String> labels;
  final List<bool> active;
  final int todayIndex;
  final bool animated;

  @override
  State<StreakWeekStrip> createState() => _StreakWeekStripState();
}

class _StreakWeekStripState extends State<StreakWeekStrip>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animated) _motion.repeat();
  }

  @override
  void didUpdateWidget(StreakWeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animated == oldWidget.animated) return;
    if (widget.animated) {
      _motion.repeat();
    } else {
      _motion.stop();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [for (var i = 0; i < 7; i++) Expanded(child: _day(context, i))],
  );

  Widget _day(BuildContext context, int i) {
    final colors = AppColors.of(context);
    final isToday = i == widget.todayIndex;
    final done = widget.active[i];
    // Match the month view. Consecutive study days form one band, with
    // today's blue mark kept separate on either side of the interface.
    final previous = done && !isToday && i > 0 && widget.active[i - 1];
    final next =
        done && !isToday && i + 1 < widget.todayIndex && widget.active[i + 1];
    const round = Radius.circular(13);
    return Container(
      margin: EdgeInsetsDirectional.only(
        start: previous ? 0 : 1,
        end: next ? 0 : 1,
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: isToday
            ? colors.lightAccent
            : done
            ? colors.goldLightSurface
            : null,
        borderRadius: BorderRadiusDirectional.horizontal(
          start: previous ? Radius.zero : round,
          end: next ? Radius.zero : round,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 30,
            child: Center(
              child: done || isToday
                  ? RepaintBoundary(
                      child: FlameIcon(
                        size: 30,
                        color: isToday ? colors.accent : colors.gold,
                        outlined: !done,
                        motion: done && widget.animated ? _motion : null,
                        slot: i,
                      ),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.secondaryText.withValues(
                          alpha: colors.isDark ? .70 : .80,
                        ),
                      ),
                      child: const SizedBox.square(dimension: 11),
                    ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.labels[i],
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                height: 1.1,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: isToday ? colors.accent : colors.statisticsMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
