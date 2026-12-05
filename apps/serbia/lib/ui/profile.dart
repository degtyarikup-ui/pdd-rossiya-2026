import 'package:flutter/material.dart';
import 'package:pdd_ui/app_chrome_icon_button.dart';

import '../l10n/gen/serbia_strings.dart';
import 'account.dart';
import 'achievement_badge.dart';
import 'controller.dart';
import 'premium.dart';
import 'progress_page.dart';
import 'reference.dart';
import 'settings.dart';
import 'streak_card.dart';
import 'theme.dart';

class SerbiaProfile extends StatelessWidget {
  const SerbiaProfile({super.key, required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final colors = context.colors;
    final progress = controller.progress;
    final attempts = progress.questions.entries.where(
      (entry) => controller.catalog.questionById.containsKey(entry.key),
    );
    final total = controller.catalog.questions.length;
    final awards = [
      _Award(
        'streak',
        strings.awardStreak,
        strings.awardStreakMetric,
        progress.streak.longest,
        const [3, 7, 14, 30],
      ),
      if (total > 0)
        _Award(
          'coverage',
          strings.awardCoverage,
          strings.awardCoverageMetric,
          attempts.length,
          [
            for (final limit in [100, 300, 500])
              if (limit < total) limit,
            total,
          ],
        ),
      _Award(
        'attempts',
        strings.awardAttempts,
        strings.awardAttemptsMetric,
        attempts.fold<int>(0, (sum, entry) => sum + entry.value.attemptsCount),
        const [100, 500, 1000, 3000],
      ),
      _Award(
        'exams',
        strings.awardExams,
        strings.awardExamsMetric,
        progress.exams.where((exam) => exam.passed).length,
        const [1, 3, 5, 10],
      ),
    ];
    void open(Widget page) {
      controller.feedback();
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    }

    void openProgress() => open(SerbiaProgressPage(controller: controller));
    final sectionStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: colors.secondaryText,
      letterSpacing: 0.5,
    );

    return PageList(
      maxWidth: 720,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.profile,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
              ),
            ),
            Tooltip(
              message: strings.settings,
              child: AppChromeIconButton(
                icon: Icons.settings_outlined,
                onTap: () => open(SerbiaSettingsPage(controller: controller)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SerbiaAccountPanel(auth: controller.auth, sync: controller.sync),
        const SizedBox(height: 12),
        SerbiaPremiumBanner(controller: controller),
        const SizedBox(height: 12),
        for (final (label, icon, action) in [
          (strings.statistics, Icons.bar_chart_rounded, openProgress),
          (
            strings.reference,
            Icons.menu_book_outlined,
            () => open(
              Scaffold(
                appBar: AppBar(title: Text(strings.reference)),
                body: ReferenceLanding(catalog: controller.catalog),
              ),
            ),
          ),
        ]) ...[
          Material(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: Icon(icon),
              title: Text(label),
              trailing: const Icon(Icons.chevron_right),
              onTap: action,
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(strings.streak, style: sectionStyle),
        ),
        StreakCard(streak: progress.streak, onTap: openProgress),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Row(
            children: [
              Expanded(child: Text(strings.achievements, style: sectionStyle)),
              Text(
                strings.questionsDone(
                  awards.where((a) => a.level > 0).length,
                  awards.length,
                ),
                style: sectionStyle,
              ),
            ],
          ),
        ),
        for (var i = 0; i < awards.length; i += 2) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _AwardCell(award: awards[i])),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < awards.length
                    ? _AwardCell(award: awards[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _Award {
  const _Award(this.id, this.title, this.metric, this.value, this.targets);
  final String id;
  final String title;
  final String metric;
  final int value;
  final List<int> targets;
  int get level => targets.where((target) => value >= target).length;
}

class _AwardCell extends StatelessWidget {
  const _AwardCell({required this.award});
  final _Award award;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strings = SerbiaStrings.of(context);
    final level = award.level;
    final badge = AchievementBadge(
      id: award.id,
      imageLevel: level.clamp(1, 4),
      unlocked: level > 0,
      size: 116,
    );
    final label = strings.awardLevel(level, award.targets.length);
    final next = level < award.targets.length
        ? award.targets[level]
        : award.targets.last;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '${award.title}, $label',
      child: Material(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (context) => SingleChildScrollView(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      badge,
                      Text(
                        award.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(award.metric, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      for (final target in award.targets)
                        ListTile(
                          leading: Icon(
                            award.value >= target
                                ? Icons.check_circle
                                : Icons.lock_outline,
                            color: award.value >= target
                                ? colors.green
                                : colors.secondaryText,
                          ),
                          title: Text(strings.awardTarget(target)),
                          trailing: Text(
                            strings.questionsDone(
                              award.value.clamp(0, target),
                              target,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
            child: Column(
              children: [
                badge,
                const SizedBox(height: 12),
                Text(
                  award.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final (index, target) in award.targets.indexed) ...[
                      if (index != 0) const SizedBox(width: 3),
                      Expanded(
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(3),
                          value: index < level
                              ? 1
                              : index > level
                              ? 0
                              : (award.value -
                                        (index == 0
                                            ? 0
                                            : award.targets[index - 1])) /
                                    (target -
                                        (index == 0
                                            ? 0
                                            : award.targets[index - 1])),
                          backgroundColor: colors.searchFieldFill,
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  level == award.targets.length
                      ? label
                      : strings.questionsDone(award.value, next),
                  style: TextStyle(fontSize: 13, color: colors.secondaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
