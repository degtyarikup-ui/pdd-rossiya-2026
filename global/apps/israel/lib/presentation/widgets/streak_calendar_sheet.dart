import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/weekday_labels.dart';
import 'package:pdd_israel/data/models/streak.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/flame_icon.dart';
import 'package:pdd_israel/presentation/screens/statistics/statistics_style.dart';

/// Открывает модальный лист с календарём серии: дни с занятиями отмечены
/// огоньком, можно листать месяцы назад до самого раннего сохранённого дня.
Future<void> showStreakCalendarSheet(
  BuildContext context, {
  required Streak streak,
  DateTime? today,
}) {
  final colors = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: colors.cardBackground,
    constraints: const BoxConstraints(maxWidth: 600),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => StreakCalendarSheet(streak: streak, today: today),
  );
}

class StreakCalendarSheet extends StatefulWidget {
  const StreakCalendarSheet({super.key, required this.streak, this.today});

  final Streak streak;

  /// Для тестов; по умолчанию — сейчас.
  final DateTime? today;

  @override
  State<StreakCalendarSheet> createState() => _StreakCalendarSheetState();
}

class _StreakCalendarSheetState extends State<StreakCalendarSheet> {
  late final DateTime _today = Streak.day(widget.today ?? DateTime.now());
  late final DateTime _currentMonth = DateTime(_today.year, _today.month);
  late final DateTime _minMonth = _computeMinMonth();
  late DateTime _displayedMonth = _currentMonth;

  @override
  void initState() {
    super.initState();
    final locale = appL10n.localeName;
    if (!DateFormat.localeExists(locale)) {
      initializeDateFormatting(locale).then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  DateTime _computeMinMonth() {
    var minMonth = DateTime(_currentMonth.year, _currentMonth.month - 11);
    for (final d in widget.streak.activeDays) {
      final m = DateTime(d.year, d.month);
      if (m.isBefore(minMonth)) minMonth = m;
    }
    final start = widget.streak.startDate;
    if (start != null) {
      final m = DateTime(start.year, start.month);
      if (m.isBefore(minMonth)) minMonth = m;
    }
    final last = widget.streak.lastActiveDate;
    if (widget.streak.current > 0 && last != null) {
      final runStart = Streak.shiftDay(last, 1 - widget.streak.current);
      final m = DateTime(runStart.year, runStart.month);
      if (m.isBefore(minMonth)) minMonth = m;
    }
    return minMonth;
  }

  bool get _canGoPrev => _displayedMonth.isAfter(_minMonth);
  bool get _canGoNext => _displayedMonth.isBefore(_currentMonth);

  void _shiftMonth(int delta) {
    final target = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + delta,
    );
    if (target.isBefore(_minMonth) || target.isAfter(_currentMonth)) return;
    HapticFeedbackHelper.select();
    setState(() {
      _direction = delta;
      _displayedMonth = target;
    });
  }

  String _formatMonthTitle(DateTime month) {
    final locale = appL10n.localeName;
    if (DateFormat.localeExists(locale)) {
      final raw = DateFormat('LLLL yyyy', locale).format(month);
      if (raw.isEmpty) return raw;
      return raw[0].toUpperCase() + raw.substring(1);
    }
    return DateFormat('MM.yyyy').format(month);
  }

  double _drag = 0;
  int _direction = 0;

  void _endDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_drag.abs() < 42 && velocity.abs() < 320) return;
    final swipe = velocity.abs() < 320 ? _drag : velocity;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    _shiftMonth((swipe < 0) != rtl ? 1 : -1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final month = _displayedMonth;
    final dates = List.generate(
      DateUtils.getDaysInMonth(month.year, month.month),
      (i) => DateTime(month.year, month.month, i + 1),
    );
    final active = [
      for (final date in dates)
        !date.isAfter(_today) && widget.streak.hasActivityOn(date),
    ];
    final activeCount = active.where((day) => day).length;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final inset = MediaQuery.sizeOf(context).width < 355
        ? 14.0
        : AppDimensions.screenPadding;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(inset, 0, inset, AppDimensions.spacingXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Summary(streak: widget.streak),
            const SizedBox(height: AppDimensions.spacingXXL),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    header: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatMonthTitle(month),
                          style: TextStyle(
                            fontSize: 20,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                            letterSpacing: -.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          appL10n.streakCalendarMonthActiveDays(activeCount),
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                            color: colors.statisticsMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _monthButton(colors, previous: true),
                const SizedBox(width: 8),
                _monthButton(colors, previous: false),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _drag = 0,
              onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
              onHorizontalDragEnd: _endDrag,
              child: AnimatedSize(
                alignment: Alignment.topCenter,
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 190),
                curve: Curves.easeOutCubic,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(month),
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  tween: Tween(
                    begin: _direction == 0 || reduced ? 1 : 0,
                    end: 1,
                  ),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) => Transform.translate(
                    offset: Offset(
                      (1 - t) *
                          _direction *
                          (Directionality.of(context) == TextDirection.rtl
                              ? -14
                              : 14),
                      0,
                    ),
                    child: Opacity(opacity: .65 + .35 * t, child: child),
                  ),
                  child: _MonthGrid(
                    today: _today,
                    dates: dates,
                    active: active,
                  ),
                ),
              ),
            ),
          ],
        ),
      ).withScrollFade(backgroundColor: colors.cardBackground),
    );
  }

  Widget _monthButton(AppThemeColors colors, {required bool previous}) {
    final enabled = previous ? _canGoPrev : _canGoNext;
    final label = previous
        ? appL10n.streakCalendarPrevMonth
        : appL10n.streakCalendarNextMonth;
    void switchMonth() => _shiftMonth(previous ? -1 : 1);
    return Semantics(
      label: label,
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      onTap: enabled ? switchMonth : null,
      child: AppChromeIconButton(
        key: ValueKey(
          previous
              ? 'streak_calendar_prev_month'
              : 'streak_calendar_next_month',
        ),
        icon: previous
            ? Icons.chevron_left_rounded
            : Icons.chevron_right_rounded,
        backgroundColor: colors.searchFieldFill,
        iconColor: enabled
            ? colors.primaryText
            : colors.secondaryText.withValues(alpha: .5),
        onTap: enabled ? switchMonth : null,
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.streak});
  final Streak streak;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    Widget stat(int value, String label) => Expanded(
      child: Semantics(
        label: '$label, ${appL10n.progressStreakDays(value)}',
        excludeSemantics: true,
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 34,
                  height: 1.1,
                  color: colors.primaryText,
                  letterSpacing: -1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.statisticsMuted,
                fontSize: 13,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        stat(streak.current, appL10n.homeWidgetCurrent),
        Container(
          width: 1,
          height: 44,
          margin: const EdgeInsets.symmetric(vertical: 7),
          color: colors.divider,
        ),
        stat(streak.longest, appL10n.personalRecord),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.today,
    required this.dates,
    required this.active,
  });
  final DateTime today;
  final List<DateTime> dates;
  final List<bool> active;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final offset = dates.first.weekday - 1;
    final rows = ((offset + dates.length) / 7).ceil();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final label in weekdayShortLabels())
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.statisticsMuted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppDimensions.spacingS),
        for (var row = 0; row < rows; row++) ...[
          if (row > 0) const SizedBox(height: 5),
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _day(row * 7 + col - offset, colors)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _day(int index, AppThemeColors colors) {
    if (index < 0 || index >= dates.length) return const SizedBox.shrink();
    final date = dates[index];
    final isToday = date == today;
    final done = active[index];
    final future = date.isAfter(today);
    final previous =
        done &&
        index > 0 &&
        date.weekday != DateTime.monday &&
        active[index - 1];
    final next =
        done &&
        index + 1 < dates.length &&
        date.weekday != DateTime.sunday &&
        active[index + 1] &&
        dates[index + 1] != today;
    final connectedStart = previous && !isToday;
    const round = Radius.circular(15);
    final color = isToday
        ? colors.accent
        : future
        ? colors.secondaryText.withValues(alpha: .68)
        : colors.primaryText;
    final iso = date.toIso8601String().split('T').first;
    final locale = appL10n.localeName;
    return Semantics(
      key: ValueKey('streak_calendar_day_$iso'),
      label: [
        if (isToday) appL10n.streakCalendarToday,
        DateFormat.localeExists(locale)
            ? DateFormat.yMMMMd(locale).format(date)
            : iso,
        if (done) appL10n.streakCalendarStudied,
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        margin: EdgeInsetsDirectional.only(
          start: connectedStart ? 0 : 1.5,
          end: next ? 0 : 1.5,
        ),
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: isToday
              ? colors.lightAccent
              : done
              ? colors.goldLightSurface
              : null,
          borderRadius: BorderRadiusDirectional.horizontal(
            start: connectedStart ? Radius.zero : round,
            end: next ? Radius.zero : round,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.15,
                  fontWeight: done || isToday
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 2),
            if (done || isToday)
              FlameIcon(
                size: 18,
                color: isToday ? colors.accent : colors.gold,
                outlined: !done,
              )
            else
              const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }
}
