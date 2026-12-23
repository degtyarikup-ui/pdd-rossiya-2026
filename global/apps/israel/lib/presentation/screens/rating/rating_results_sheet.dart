import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdd_israel/data/models/achievement.dart';
import 'package:pdd_israel/presentation/screens/profile/widgets/achievement_badge.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/data/models/rating_models.dart';
import 'package:pdd_israel/data/services/rating_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/league_badge.dart';

/// Итоговый лист недели: показывает переход между лигами и открытые покраски
/// Гаража (а также корректно отображает старые неподтверждённые итоги сезона),
/// подтверждая только просмотренные слайды при закрытии.
class RatingResultsSheet extends StatefulWidget {
  const RatingResultsSheet({
    super.key,
    required this.results,
    this.onAck,
    this.onResultViewed,
  });

  final List<RatingPendingResult> results;
  final Future<bool> Function(List<String> ids)? onAck;
  final void Function(String id)? onResultViewed;

  static Future<void> show(
    BuildContext context,
    List<RatingPendingResult> results, {
    Future<bool> Function(List<String> ids)? onAck,
  }) async {
    if (results.isEmpty) return;
    final seenIds = <String>{if (results.first.id.isNotEmpty) results.first.id};
    var acknowledged = false;
    Future<void> ack() async {
      if (acknowledged || seenIds.isEmpty) return;
      final ackIds = [
        for (final r in results)
          if (r.id.isNotEmpty && seenIds.contains(r.id)) r.id,
      ];
      if (ackIds.isEmpty) return;
      acknowledged = true;
      final ok = await (onAck ?? RatingService.instance.acknowledgeResults)(
        ackIds,
      );
      if (!ok) acknowledged = false;
    }

    final colors = AppColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => RatingResultsSheet(
        results: results,
        onResultViewed: (id) {
          if (id.isNotEmpty) seenIds.add(id);
        },
      ),
    );
    await ack();
  }

  @override
  State<RatingResultsSheet> createState() => _RatingResultsSheetState();
}

class _RatingResultsSheetState extends State<RatingResultsSheet> {
  int _index = 0;
  int _maxViewedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final result = widget.results[_index];

    final fmt = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final leagueName = LeagueStyle.localizedName(result.newLeague);

    final String title = result.isSeason
        ? appL10n.ratingResultSeasonTitle
        : appL10n.ratingResultWeekTitle;

    final String headline;
    if (result.isSeason) {
      headline = appL10n.ratingResultSoftReset(leagueName);
    } else if (result.outcome == 'promoted' ||
        result.newLeague > result.oldLeague) {
      headline = appL10n.ratingResultPromoted(leagueName);
    } else if (result.outcome == 'demoted' ||
        result.newLeague < result.oldLeague) {
      headline = appL10n.ratingResultDemoted(leagueName);
    } else {
      headline = appL10n.ratingResultStayed(leagueName);
    }

    final hasSeasonBadge =
        result.isSeason && (result.badge == 'top3' || result.badge == 'top5');
    final hasRewards = result.medal != null || hasSeasonBadge;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.screenPadding,
        4,
        AppDimensions.screenPadding,
        AppDimensions.spacingXL + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.secondaryText,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: hasSeasonBadge
                  ? const AchievementBadge(
                      id: AchievementId.rank,
                      imageLevel: 4,
                      unlocked: true,
                      size: 100,
                    )
                  : result.oldLeague != result.newLeague
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LeagueEmblem(
                          tier: result.oldLeague,
                          size: 56,
                          highQuality: true,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: colors.secondaryText,
                            size: 24,
                          ),
                        ),
                        LeagueEmblem(
                          tier: result.newLeague,
                          size: 76,
                          highQuality: true,
                        ),
                      ],
                    )
                  : LeagueEmblem(
                      tier: result.newLeague,
                      size: 80,
                      highQuality: true,
                    ),
            ),
            const SizedBox(height: 18),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
            if (result.rank != null &&
                result.rank! > 0 &&
                result.total > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${appL10n.ratingResultPlace(result.rank!, result.total)} · ${fmt.format(result.score)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  color: colors.secondaryText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
            if (hasRewards) ...[
              const SizedBox(height: 18),
              if (result.medal != null)
                _RewardRow(
                  icon: Icons.emoji_events_rounded,
                  color: colors.gold,
                  label: switch (result.medal) {
                    'gold' => appL10n.ratingResultMedalGold,
                    'silver' => appL10n.ratingResultMedalSilver,
                    _ => appL10n.ratingResultMedalBronze,
                  },
                ),
              if (hasSeasonBadge)
                _RewardRow(
                  icon: Icons.workspace_premium_rounded,
                  color: colors.gold,
                  label: result.badge == 'top3'
                      ? appL10n.ratingResultSeasonBadgeTop3
                      : appL10n.ratingResultSeasonBadgeTop5,
                ),
            ],
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () {
                if (_index + 1 < widget.results.length) {
                  final next = _index + 1;
                  if (next > _maxViewedIndex) _maxViewedIndex = next;
                  widget.onResultViewed?.call(widget.results[next].id);
                  setState(() => _index = next);
                } else {
                  final viewedIds = widget.results
                      .take(_maxViewedIndex + 1)
                      .map((r) => r.id)
                      .where((id) => id.isNotEmpty)
                      .toList();
                  if (widget.onAck != null && viewedIds.isNotEmpty) {
                    unawaited(widget.onAck!.call(viewedIds));
                  }
                  Navigator.of(context).pop();
                }
              },
              child: Text(appL10n.ratingResultContinue),
            ),
          ],
        ),
      ).withScrollFade(backgroundColor: colors.cardBackground),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({this.icon, this.color, required this.label});

  final IconData? icon;
  final Color? color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      child: Row(
        children: [
          if (icon != null) Icon(icon, size: 22, color: color ?? colors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
