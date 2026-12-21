import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart'
    show gamePaintName;
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';

/// The current weekly goal and the permanent rewards, in progression order.
class LeaguesScreen extends StatelessWidget {
  const LeaguesScreen({super.key, required this.overview});

  final RatingOverview overview;

  static Future<void> show(
    BuildContext context, {
    required RatingOverview overview,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => LeaguesScreen(overview: overview)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tier = overview.league.tier.clamp(1, RatingLeague.all.length);
    final caption = Color.lerp(colors.secondaryText, colors.primaryText, .4)!;
    final radius = BorderRadius.circular(20);
    return AppContentFrame(
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          forceMaterialTransparency: true,
          toolbarHeight: AppChromeIconButton.size + 2 * AppDimensions.spacingM,
          leadingWidth: AppChromeIconButton.size + AppDimensions.screenPadding,
          leading: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppDimensions.screenPadding,
            ),
            child: Center(
              child: Tooltip(
                message: appL10n.back,
                child: AppChromeIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () {
                    HapticFeedbackHelper.tap();
                    Navigator.maybePop(context);
                  },
                ),
              ),
            ),
          ),
          centerTitle: true,
          titleSpacing: AppDimensions.spacingS,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              appL10n.ratingLeaguesAction,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              AppScrollFade.headerInset,
              AppDimensions.screenPadding,
              AppDimensions.spacingXL,
            ),
            children: [
              Material(
                key: const ValueKey('leagues-hero-card'),
                color: colors.cardBackground,
                borderRadius: radius,
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingL),
                  child: _CurrentLeague(
                    tier: tier,
                    status: _weeklyStatus(overview),
                    caption: caption,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),
              Material(
                color: colors.cardBackground,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final league in RatingLeague.all) ...[
                      if (league.tier > 1 &&
                          league.tier != tier &&
                          league.tier != tier + 1)
                        Divider(
                          height: 1,
                          indent:
                              AppDimensions.spacingL +
                              _LeagueRow.iconSize +
                              AppDimensions.spacingM,
                          endIndent: AppDimensions.spacingL,
                          color: colors.divider,
                        ),
                      _LeagueRow(
                        key: ValueKey('league-card-${league.tier}'),
                        tier: league.tier,
                        current: league.tier == tier,
                        unlockedPaints: overview.unlockedPaints,
                        caption: caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingL),
              Text(
                appL10n.ratingLeaguesResetNote,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: caption),
              ),
            ],
          ).withScrollFade(underHeader: true),
        ),
      ),
    );
  }
}

String _weeklyStatus(RatingOverview overview) {
  final l = appL10n;
  final group = overview.cohort;
  final now = DateTime.now();
  if (overview.stale ||
      !overview.isCurrentAt(now) ||
      group.finalized ||
      (group.endsAt != null && !group.endsAt!.isAfter(now)) ||
      (group.week.isNotEmpty && group.week != overview.week)) {
    return l.ratingLeagueRankUnavailable;
  }
  if (group.isEmpty && overview.weekScore == 0) return l.ratingCohortJoinHint;
  final me = group.me ?? group.top.where((row) => row.isMe).firstOrNull;
  final tier = overview.league.tier;
  if (group.league != tier ||
      me == null ||
      me.score <= 0 ||
      overview.weekScore <= 0 ||
      me.rank < 1 ||
      me.rank > group.total) {
    return l.ratingLeagueRankUnavailable;
  }

  // A small group may have no movement at all. Full-group defaults would
  // promise a promotion or warn about a demotion that cannot happen.
  final safeRank = group.total - group.zones.demoteCount;
  if (!overview.league.safe && safeRank > 0 && me.rank > safeRank) {
    return l.ratingLeagueHeroDemote(me.rank, safeRank);
  }
  if (tier == RatingLeague.all.length) {
    return l.ratingLeagueHeroMaxSafe(me.rank);
  }
  final cutoff = group.zones.promoteCount;
  if (cutoff <= 0 || cutoff >= group.total) {
    return l.ratingResultPlace(me.rank, group.total);
  }
  return me.rank <= cutoff
      ? l.ratingLeagueHeroHoldTop(me.rank, cutoff)
      : l.ratingLeagueHeroAimTop(me.rank, cutoff);
}

class _CurrentLeague extends StatelessWidget {
  const _CurrentLeague({
    required this.tier,
    required this.status,
    required this.caption,
  });

  final int tier;
  final String status;
  final Color caption;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth - 96 - AppDimensions.spacingL <
            12 * MediaQuery.textScalerOf(context).scale(14);
        final emblem = LeagueEmblem(
          tier: tier,
          size: stacked ? 72 : 96,
          highQuality: true,
        );
        final text = Column(
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(
              appL10n.ratingLeagueStepOfTotal(tier, RatingLeague.all.length),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: caption,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXS),
            Text(
              LeagueStyle.localizedName(tier),
              textAlign: stacked ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                fontSize: 24,
                height: 1.12,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              status,
              textAlign: stacked ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: colors.primaryText,
              ),
            ),
          ],
        );
        return stacked
            ? Column(
                children: [
                  emblem,
                  const SizedBox(height: AppDimensions.spacingS),
                  text,
                ],
              )
            : Row(
                children: [
                  emblem,
                  const SizedBox(width: AppDimensions.spacingL),
                  Expanded(child: text),
                ],
              );
      },
    );
  }
}

class _LeagueRow extends StatelessWidget {
  const _LeagueRow({
    super.key,
    required this.tier,
    required this.current,
    required this.unlockedPaints,
    required this.caption,
  });

  static const iconSize = 48.0;
  final int tier;
  final bool current;
  final List<String> unlockedPaints;
  final Color caption;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final paint = GameGarageService.paintForLeagueTier(tier);
    // Past seasonal paints stay available independently of the league reached.
    final unlocked = paint != null && unlockedPaints.contains(paint);
    return MergeSemantics(
      child: ColoredBox(
        color: current ? colors.lightAccent : colors.cardBackground,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingL,
            vertical: AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              LeagueEmblem(tier: tier, size: iconSize),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppDimensions.spacingS,
                      runSpacing: AppDimensions.spacingXS,
                      children: [
                        Text(
                          LeagueStyle.localizedName(tier),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colors.primaryText,
                          ),
                        ),
                        if (current)
                          Text(
                            appL10n.ratingLeagueHereBadge,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color.lerp(
                                colors.accent,
                                colors.primaryText,
                                .16,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (paint != null) ...[
                      const SizedBox(height: AppDimensions.spacingXS),
                      Row(
                        children: [
                          Icon(
                            unlocked
                                ? Icons.check_circle_rounded
                                : Icons.lock_outline_rounded,
                            color: unlocked ? colors.green : caption,
                            size: 15,
                            semanticLabel: unlocked
                                ? appL10n.ratingLeagueRewardUnlocked
                                : appL10n.gamesGarageLocked,
                          ),
                          const SizedBox(width: AppDimensions.spacingXS),
                          Expanded(
                            child: Text(
                              appL10n.ratingLeagueGarageReward(
                                gamePaintName(paint),
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                color: caption,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
