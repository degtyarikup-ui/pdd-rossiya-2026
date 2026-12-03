import 'package:flutter/material.dart';
import 'package:pdd_ui/pdd_ui.dart';

import '../l10n/gen/serbia_strings.dart';
import '../progress.dart';
import 'flame_icon.dart';

/// Тёплый градиент серии — тот же, что в шапке поздравления.
const streakHeatGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFFFB13D), Color(0xFFFF7A1A)],
);

/// Огонёк серии в плитке: тёплый градиент, светлый круг и белое пламя,
/// которое спокойно «дышит» (как в поздравлении, без искр и лучей).
/// Без серии — серая плитка, пламя не горит.
class StreakFlameBadge extends StatefulWidget {
  const StreakFlameBadge({super.key, required this.active, this.size = 56});

  final bool active;
  final double size;

  @override
  State<StreakFlameBadge> createState() => _StreakFlameBadgeState();
}

class _StreakFlameBadgeState extends State<StreakFlameBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _breath.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(StreakFlameBadge old) {
    super.didUpdateWidget(old);
    if (widget.active && !_breath.isAnimating) _breath.repeat(reverse: true);
    if (!widget.active) _breath.stop();
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final size = widget.size;
    if (!widget.active) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.searchFieldFill,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: FlameIcon(size: size * 0.5, color: colors.secondaryText),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: streakHeatGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_breath.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size * (0.68 + 0.04 * t),
                height: size * (0.68 + 0.04 * t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withValues(alpha: 0.2 + 0.06 * t),
                ),
              ),
              Transform.scale(
                scale: 1 + 0.05 * t,
                alignment: Alignment.bottomCenter,
                child: FlameIcon(size: size * 0.5, color: AppColors.white),
              ),
            ],
          );
        },
      ),
    );
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Календарная неделя (Пн–Вс) с сегодняшним днём: так её читают все,
/// в отличие от «недели серии» со сдвигающимся началом.
List<DateTime> currentWeekDays(DateTime today) {
  final base = _day(today);
  final monday = DateTime(base.year, base.month, base.day - base.weekday + 1);
  return List.generate(
    7,
    (i) => DateTime(monday.year, monday.month, monday.day + i),
  );
}

/// Неделя серии: закрашенный кружок — день с занятием, сегодняшний
/// незакрытый — тёплая подложка с огоньком-обещанием, будущие — пустые.
/// Цвет — единственный носитель состояния: без обводок и теней.
class StreakWeekStrip extends StatelessWidget {
  const StreakWeekStrip({
    super.key,
    required this.streak,
    required this.today,
    this.size = 34,
    this.highlightToday = false,
  });

  final SerbiaStreak streak;
  final DateTime today;
  final double size;

  /// Сегодняшний кружок появляется с «щелчком» (в поздравлении).
  final bool highlightToday;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final labels = MaterialLocalizations.of(context).narrowWeekdays;
    final todayDay = _day(today);
    final days = currentWeekDays(todayDay);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final d in days)
          Flexible(
            child: _DayDot(
              label: labels[d.weekday % 7],
              done: streak.hasActivityOn(d),
              isToday: d == todayDay,
              future: d.isAfter(todayDay),
              size: size,
              pop: highlightToday && d == todayDay,
              colors: colors,
            ),
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.label,
    required this.done,
    required this.isToday,
    required this.future,
    required this.size,
    required this.pop,
    required this.colors,
  });

  final String label;
  final bool done;
  final bool isToday;
  final bool future;
  final double size;
  final bool pop;
  final AppThemeColors colors;

  @override
  Widget build(BuildContext context) {
    final Color fill = done
        ? colors.gold
        : isToday
        ? colors.goldLightSurface
        : colors.searchFieldFill;
    Widget dot = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: done
          ? Icon(Icons.check_rounded, size: size * 0.55, color: AppColors.white)
          : isToday
          ? FlameIcon(size: size * 0.45, color: colors.gold)
          : null,
    );
    if (pop) {
      dot = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 520),
        curve: const Interval(0.35, 1, curve: Curves.easeOutBack),
        builder: (context, t, child) =>
            Transform.scale(scale: 0.6 + 0.4 * t, child: child),
        child: dot,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11,
              height: 1,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              color: isToday
                  ? colors.primaryText
                  : future
                  ? colors.secondaryText.withValues(alpha: 0.6)
                  : colors.secondaryText,
            ),
          ),
        ),
      ],
    );
  }
}

/// Блок серии в профиле: огонёк, число дней и неделя.
///
/// На главной от серии осталась только статистика: серия — про привычку,
/// ей место рядом с достижениями, где человек смотрит на свой путь.
class StreakCard extends StatelessWidget {
  const StreakCard({
    super.key,
    required this.streak,
    this.today,
    required this.onTap,
  });

  final SerbiaStreak streak;

  /// Для тестов; по умолчанию — сейчас.
  final DateTime? today;

  /// Переопределение действия по нажатию; по умолчанию открывает календарь.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final now = today ?? DateTime.now();
    final active = streak.current > 0;
    final doneToday = streak.hasActivityOn(now);
    final status = !active
        ? SerbiaStrings.of(context).streakStartHint
        : doneToday
        ? SerbiaStrings.of(context).streakToday
        : SerbiaStrings.of(context).streakTodayPending;
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  StreakFlameBadge(active: active),
                  const SizedBox(width: AppDimensions.spacingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${streak.current} ',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: colors.primaryText,
                                ),
                              ),
                              TextSpan(
                                text: SerbiaStrings.of(
                                  context,
                                ).streakDaysWord(streak.current),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: colors.primaryText,
                                ),
                              ),
                            ],
                          ),
                          style: const TextStyle(height: 1.15),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          status,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.3,
                            color: doneToday && active
                                ? colors.green
                                : colors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.secondaryText,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingL),
              StreakWeekStrip(streak: streak, today: now),
            ],
          ),
        ),
      ),
    );
  }
}
