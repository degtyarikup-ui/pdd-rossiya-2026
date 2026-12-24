import 'package:flutter/material.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/home/study_mode_icon.dart';
import 'package:pdd_israel/presentation/widgets/app_tab_header.dart';
import 'package:pdd_israel/presentation/widgets/exam_hero_card.dart';
import 'package:pdd_israel/presentation/widgets/home_card_badge.dart';

/// Desktop presentation only. Sessions, progress and navigation belong to Home.
class DesktopStudyDashboard extends StatelessWidget {
  const DesktopStudyDashboard({
    super.key,
    required this.progress,
    required this.category,
    required this.onExam,
    required this.onTopics,
    required this.onTickets,
    required this.onMistakes,
    required this.onFavorites,
    required this.onMarathon,
    required this.onRate,
    this.header,
    this.resume,
    this.marathonBusy = false,
    this.mistakeCount = 0,
    this.favoriteCount = 0,
  });
  final Widget progress;
  final Widget? header, resume;
  final String category;
  final VoidCallback onExam,
      onTopics,
      onTickets,
      onMistakes,
      onFavorites,
      onMarathon,
      onRate;
  final bool marathonBusy;
  final int mistakeCount, favoriteCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rules = CountryConfig.current.examRules;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final twoColumns = constraints.maxWidth >= 760 && scale <= 1.35;
        final modes = [
          (
            title: appL10n.topics,
            mode: StudyMode.topics,
            onTap: onTopics,
            count: 0,
          ),
          (
            title: appL10n.tickets,
            mode: StudyMode.tickets,
            onTap: onTickets,
            count: 0,
          ),
          (
            title: appL10n.mistakes,
            mode: StudyMode.mistakes,
            onTap: onMistakes,
            count: mistakeCount,
          ),
          (
            title: appL10n.favorites,
            mode: StudyMode.favorites,
            onTap: onFavorites,
            count: favoriteCount,
          ),
        ];
        final primary = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            progress,
            const SizedBox(height: 20),
            ?resume,
            ExamHeroCard(
              key: const ValueKey('desktop-start-exam'),
              height: resume == null ? 320 : 240,
              questionsBadge: appL10n.examQuestionsBadge(rules.mainCount),
              timeBadge: appL10n.examMinutesBadge(rules.totalMinutes),
              categoryBadge: category,
              onTap: onExam,
              forcedConcept: ExamCardConcept.license,
            ),
          ],
        );
        final modeCards = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            for (final mode in modes)
              _StudyModeCard(
                title: mode.title,
                mode: mode.mode,
                onTap: mode.onTap,
                questionCount: mode.count,
              ),
          ],
        );
        final content = SingleChildScrollView(
          clipBehavior: header == null ? Clip.hardEdge : Clip.none,
          key: const PageStorageKey('desktop-study-scroll'),
          padding: EdgeInsets.fromLTRB(32, header == null ? 32 : 0, 32, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (twoColumns)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: primary),
                    const SizedBox(width: 20),
                    Expanded(flex: 5, child: modeCards),
                  ],
                )
              else ...[
                primary,
                const SizedBox(height: 20),
                modeCards,
              ],
              const SizedBox(height: 16),
              Material(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  leading: const StudyModeIcon(
                    mode: StudyMode.marathon,
                    size: 48,
                  ),
                  title: Text(
                    appL10n.marathon,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                    ),
                  ),
                  trailing: marathonBusy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.arrow_forward_rounded, color: colors.accent),
                  onTap: marathonBusy ? null : onMarathon,
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: onRate,
                  icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                  label: Text(appL10n.rateUs),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primaryText.withValues(alpha: .62),
                  ),
                ),
              ),
            ],
          ),
        );
        return AppTabBody(
          header: header,
          headerPadding: const EdgeInsets.fromLTRB(32, 32, 32, 20),
          backgroundColor: colors.homeScreenBackground,
          child: content,
        );
      },
    );
  }
}

class _StudyModeCard extends StatelessWidget {
  const _StudyModeCard({
    required this.title,
    required this.mode,
    required this.onTap,
    required this.questionCount,
  });
  final String title;
  final StudyMode mode;
  final VoidCallback onTap;
  final int questionCount;
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              StudyModeIcon(mode: mode, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (questionCount > 0) ...[
                const SizedBox(width: 16),
                HomeCardBadge.count(
                  count: questionCount,
                  backgroundColor: mode.tint.withValues(
                    alpha: colors.isDark ? .20 : .11,
                  ),
                  textColor: mode.badgeText(colors),
                ),
              ],
              const SizedBox(width: 16),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: colors.primaryText.withValues(alpha: .62),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
