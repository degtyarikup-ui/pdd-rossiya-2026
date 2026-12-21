import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/data/services/rating_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';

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
    final style = LeagueStyle.of(result.newLeague);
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

    final newPaints = _newlyUnlockedPaints(result);
    final hasSeasonBadge =
        result.isSeason && (result.badge == 'top3' || result.badge == 'top5');
    final hasRewards =
        result.medal != null ||
        result.fuelBoostHours > 0 ||
        hasSeasonBadge ||
        newPaints.isNotEmpty;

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
                  ? Image.asset(
                      'assets/images/achievements/rank_4.webp',
                      width: 100,
                      height: 100,
                      fit: BoxFit.contain,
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
              if (result.fuelBoostHours > 0)
                _RewardRow(
                  icon: Icons.local_gas_station_rounded,
                  color: colors.accent,
                  label: appL10n.ratingResultFuelBoost(result.fuelBoostHours),
                ),
              if (hasSeasonBadge)
                _RewardRow(
                  icon: Icons.workspace_premium_rounded,
                  color: colors.gold,
                  label: result.badge == 'top3'
                      ? appL10n.ratingResultSeasonBadgeTop3
                      : appL10n.ratingResultSeasonBadgeTop5,
                ),
              for (final paint in newPaints)
                _RewardRow(
                  paintId: paint,
                  paintColor: Color(
                    GameGarageService.ratingPaintHex[paint] ??
                        style.primary.toARGB32(),
                  ),
                  label: appL10n.ratingResultPaintUnlocked(
                    gamePaintName(paint),
                  ),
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

  List<String> _newlyUnlockedPaints(RatingPendingResult result) {
    if (result.newPaints != null) return result.newPaints!;
    if (!result.isSeason) {
      if (result.newLeague <= result.oldLeague) return const [];
      return [
        for (final paint in result.unlockedPaints)
          if (GameGarageService.ratingPaintLeagueTier[paint] case final reqTier?
              when reqTier > result.oldLeague && reqTier <= result.newLeague)
            paint,
      ];
    }
    final rank = result.rank;
    if (rank == null || rank < 1 || rank > 5) return const [];
    return [
      for (final paint in result.unlockedPaints)
        if (GameGarageService.ratingPaintSeasonRank[paint] case final maxRank?
            when rank <= maxRank)
          paint,
    ];
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({
    this.icon,
    this.color,
    this.paintId,
    this.paintColor,
    required this.label,
  });

  final IconData? icon;
  final Color? color;
  final String? paintId;
  final Color? paintColor;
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
          if (paintId != null)
            SizedBox(
              width: 56,
              height: 32,
              child: Image.asset(
                'assets/game/garage/coupe-$paintId.webp',
                fit: BoxFit.contain,
                cacheWidth: 192,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: paintColor ?? colors.gold,
                    ),
                  ),
                ),
              ),
            )
          else if (paintColor != null)
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: paintColor,
              ),
            )
          else if (icon != null)
            Icon(icon, size: 22, color: color ?? colors.accent),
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
