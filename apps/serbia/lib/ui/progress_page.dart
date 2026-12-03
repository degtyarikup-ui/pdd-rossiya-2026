import 'package:flutter/material.dart';

import '../l10n/gen/serbia_strings.dart';
import '../progress.dart';
import 'controller.dart';
import 'study_progress.dart';
import 'theme.dart';

class SerbiaProgressPage extends StatelessWidget {
  const SerbiaProgressPage({super.key, required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final progress = controller.progress;
    final exams = [...progress.exams]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    final now = DateTime.now();
    final localizations = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.progress)),
      body: PageList(
        children: [
          SerbiaStudyProgress(controller: controller),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.streak,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _Measure(
                        label: strings.streak,
                        value: strings.days(progress.streak.current),
                      ),
                    ),
                    Expanded(
                      child: _Measure(
                        label: strings.longestStreak,
                        value: strings.days(progress.streak.longest),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  strings.thisWeek,
                  style: TextStyle(
                    color: context.scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var offset = 6; offset >= 0; offset--)
                      _ActivityDay(
                        date: DateTime(now.year, now.month, now.day - offset),
                        streak: progress.streak,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SectionTitle(strings.examHistory),
          if (exams.isEmpty)
            Panel(child: Text(strings.noExamHistory))
          else
            for (final result in exams) ...[
              IconTile(
                icon: result.passed
                    ? Icons.check_circle_outline
                    : Icons.highlight_off_rounded,
                symbolColor: result.passed
                    ? context.colors.green
                    : context.scheme.error,
                title: result.passed ? strings.examPassed : strings.examFailed,
                subtitle: localizations.formatShortDate(
                  result.completedAt.toLocal(),
                ),
                value: result.earnedPoints == null || result.maxPoints == null
                    ? null
                    : strings.scoreValue(
                        result.earnedPoints!,
                        result.maxPoints!,
                      ),
              ),
              const SizedBox(height: 7),
            ],
        ],
      ),
    );
  }
}

class _ActivityDay extends StatelessWidget {
  const _ActivityDay({required this.date, required this.streak});
  final DateTime date;
  final SerbiaStreak streak;

  @override
  Widget build(BuildContext context) {
    final active = streak.hasActivityOn(date);
    final localizations = MaterialLocalizations.of(context);
    return Tooltip(
      message: localizations.formatFullDate(date),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? context.colors.goldLightSurface : context.colors.gray,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: active
                ? context.scheme.onSurface
                : context.scheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _Measure extends StatelessWidget {
  const _Measure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
