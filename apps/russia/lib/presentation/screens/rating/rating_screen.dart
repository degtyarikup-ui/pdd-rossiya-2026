import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';

/// Unified rating screen: Weekly League cohort, Monthly Season Top-100 & Hall
/// of Fame, and (when bound) Driving School group standings.
class RatingScreen extends ConsumerStatefulWidget {
  const RatingScreen({super.key, this.initialTab = 0});

  final int initialTab;

  static Future<void> show(BuildContext context, {int initialTab = 0}) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => RatingScreen(initialTab: initialTab)),
    );
  }

  @override
  ConsumerState<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends ConsumerState<RatingScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  int _tabCount = 2;
  bool _userChangedTab = false;
  bool _loadingOverview = false;
  bool _loadingSeason = false;
  bool _loadingSchool = false;
  String _schoolMode = 'week';
  String? _loadedForUserId;

  @override
  void initState() {
    super.initState();
    _loadedForUserId = ref.read(currentUserProvider)?.id;
    final service = ref.read(ratingServiceProvider);
    final hasSchool =
        service.overview?.schoolGroupId != null ||
        service.schoolBoard?.inGroup == true;
    _syncTabController(hasSchool: hasSchool, initialIndex: widget.initialTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_refreshAll());
    });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _syncTabController({required bool hasSchool, int initialIndex = 0}) {
    final targetCount = hasSchool ? 3 : 2;
    if (_tabController != null && _tabCount == targetCount) return;
    final oldController = _tabController;
    final previousIndex = _userChangedTab
        ? (oldController?.index ?? initialIndex)
        : widget.initialTab;
    _tabCount = targetCount;
    _tabController = TabController(
      length: targetCount,
      vsync: this,
      initialIndex: previousIndex.clamp(0, targetCount - 1),
    );
    _tabController!.addListener(_onTabChanged);
    if (oldController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldController.dispose();
      });
    }
  }

  void _onTabChanged() {
    if (!mounted || _tabController == null || _tabController!.indexIsChanging) {
      return;
    }
    _userChangedTab = true;
    final index = _tabController!.index;
    final service = ref.read(ratingServiceProvider);
    if (index == 1 && service.seasonBoard == null) {
      unawaited(_refreshSeason());
    } else if (index == 2 && service.schoolBoard == null) {
      unawaited(_refreshSchool());
    }
  }

  Future<void> _refreshAll() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final cachedGroupId = ref.read(ratingServiceProvider).overview?.schoolGroupId;
    await Future.wait([
      _refreshOverview(),
      _refreshSeason(),
      if (cachedGroupId != null) _refreshSchool(),
    ]);
    if (!mounted) return;
    final overview = ref.read(ratingServiceProvider).overview;
    if (overview?.schoolGroupId != null &&
        overview!.schoolGroupId != cachedGroupId) {
      await _refreshSchool();
    }
  }

  Future<void> _refreshOverview() async {
    if (_loadingOverview) return;
    setState(() => _loadingOverview = true);
    try {
      await ref.read(ratingServiceProvider).fetchOverview(force: true);
    } finally {
      if (mounted) setState(() => _loadingOverview = false);
    }
  }

  Future<void> _refreshSeason() async {
    if (_loadingSeason) return;
    setState(() => _loadingSeason = true);
    try {
      await ref.read(ratingServiceProvider).fetchSeason();
    } finally {
      if (mounted) setState(() => _loadingSeason = false);
    }
  }

  Future<void> _refreshSchool() async {
    if (_loadingSchool) return;
    setState(() => _loadingSchool = true);
    try {
      await ref.read(ratingServiceProvider).fetchSchool(mode: _schoolMode);
    } finally {
      if (mounted) setState(() => _loadingSchool = false);
    }
  }

  void _showRulesDialog() {
    final colors = AppColors.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.cardBackground,
        title: Text(
          appL10n.ratingRulesTitle,
          style: TextStyle(
            fontFamily: 'Onest',
            fontWeight: FontWeight.w800,
            color: colors.primaryText,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            appL10n.ratingRulesBody,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: colors.primaryText,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(appL10n.done),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final user = ref.watch(currentUserProvider);
    if (user?.id != _loadedForUserId) {
      _loadedForUserId = user?.id;
      if (user != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_refreshAll());
        });
      }
    }
    final ratingService = ref.watch(ratingServiceProvider);
    final overview = ratingService.overview;
    final seasonBoard = ratingService.seasonBoard;
    final schoolBoard = ratingService.schoolBoard;
    final hasSchool =
        overview?.schoolGroupId != null || schoolBoard?.inGroup == true;

    _syncTabController(hasSchool: hasSchool);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        title: Text(
          appL10n.ratingTitle,
          style: TextStyle(
            fontFamily: 'Onest',
            fontWeight: FontWeight.w800,
            color: colors.primaryText,
          ),
        ),
        actions: [
          IconButton(
            tooltip: appL10n.ratingHowItWorks,
            icon: Icon(Icons.help_outline_rounded, color: colors.secondaryText),
            onPressed: _showRulesDialog,
          ),
        ],
        bottom: user == null
            ? null
            : TabBar(
                controller: _tabController,
                labelColor: colors.accent,
                unselectedLabelColor: colors.secondaryText,
                indicatorColor: colors.accent,
                labelStyle: const TextStyle(
                  fontFamily: 'Onest',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                tabs: [
                  Tab(text: appL10n.ratingTabLeague),
                  Tab(text: appL10n.ratingTabSeason),
                  if (hasSchool) Tab(text: appL10n.ratingTabSchool),
                ],
              ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: user == null
                ? _GuestView(onRules: _showRulesDialog)
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _LeagueTab(
                        overview: overview,
                        loading: _loadingOverview,
                        onRefresh: _refreshOverview,
                      ),
                      _SeasonTab(
                        overview: overview,
                        board: seasonBoard,
                        loading: _loadingSeason,
                        onRefresh: _refreshSeason,
                      ),
                      if (hasSchool)
                        _SchoolTab(
                          board: schoolBoard,
                          mode: _schoolMode,
                          loading: _loadingSchool,
                          onModeChanged: (mode) {
                            setState(() => _schoolMode = mode);
                            unawaited(_refreshSchool());
                          },
                          onRefresh: _refreshSchool,
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _GuestView extends StatelessWidget {
  const _GuestView({required this.onRules});

  final VoidCallback onRules;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: LeagueEmblem(tier: 3, size: 68)),
            const SizedBox(height: 18),
            Text(
              appL10n.ratingGuestTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Onest',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              appL10n.ratingGuestHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: colors.secondaryText,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () => AuthModalSheet.show(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusMedium,
                  ),
                ),
              ),
              child: Text(
                appL10n.ratingSignInAction,
                style: const TextStyle(
                  fontFamily: 'Onest',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: onRules,
              child: Text(appL10n.ratingHowItWorks),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeagueTab extends StatelessWidget {
  const _LeagueTab({
    required this.overview,
    required this.loading,
    required this.onRefresh,
  });

  final RatingOverview? overview;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final data = overview;
    if (data == null && loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (data == null) {
      return _EmptyStateCard(
        icon: Icons.wifi_off_rounded,
        message: appL10n.gameRatingUnavailable,
        actionLabel: appL10n.gameRatingReload,
        onAction: onRefresh,
      );
    }

    final locale = Localizations.localeOf(context).toLanguageTag();
    final fmt = NumberFormat.decimalPattern(locale);
    final cohort = data.cohort;
    final items = _buildCohortRows(colors, data);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.screenPadding,
          AppDimensions.spacingM,
          AppDimensions.screenPadding,
          AppDimensions.spacingXL,
        ),
        children: [
          _LeagueStepper(
            currentTier: data.league.tier,
            peakTier: data.peakLeague,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _LeagueSummaryCard(overview: data, fmt: fmt),
          const SizedBox(height: AppDimensions.spacingM),
          if (data.stale && data.fetchedAt != null) ...[
            _StaleBanner(fetchedAt: data.fetchedAt!, onReload: onRefresh),
            const SizedBox(height: AppDimensions.spacingM),
          ],
          if (cohort.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              ),
              child: Row(
                children: [
                  LeagueEmblem(tier: data.league.tier, size: 40),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      appL10n.ratingCohortJoinHint,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: colors.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...items,
        ],
      ),
    );
  }

  List<Widget> _buildCohortRows(
    AppThemeColors colors,
    RatingOverview data,
  ) {
    final cohort = data.cohort;
    final promoteCount = cohort.zones.promoteCount;
    final demoteCount = cohort.zones.demoteCount;
    final demoteStartIdx = demoteCount > 0 && cohort.total > demoteCount
        ? cohort.total - demoteCount
        : -1;
    final out = <Widget>[];

    for (var i = 0; i < cohort.top.length; i++) {
      if (i == 0 && promoteCount > 0) {
        out.add(
          _ZoneDivider(
            label: appL10n.ratingZonePromote,
            color: colors.green,
            icon: Icons.arrow_upward_rounded,
          ),
        );
      } else if (i == promoteCount && promoteCount > 0) {
        out.add(
          _ZoneDivider(
            label: appL10n.ratingZoneStay,
            color: colors.secondaryText,
            icon: Icons.horizontal_rule_rounded,
          ),
        );
      }
      if (demoteStartIdx >= 0 && i == demoteStartIdx) {
        out.add(
          _ZoneDivider(
            label: appL10n.ratingZoneDemote,
            color: colors.red,
            icon: Icons.arrow_downward_rounded,
          ),
        );
      }
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _RatingEntryTile(entry: cohort.top[i]),
        ),
      );
    }
    return out;
  }
}

class _LeagueStepper extends StatelessWidget {
  const _LeagueStepper({required this.currentTier, required this.peakTier});

  final int currentTier;
  final int peakTier;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var index = 0; index < RatingLeague.all.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Builder(
              builder: (context) {
                final league = RatingLeague.all[index];
                final isCurrent = league.tier == currentTier;
                final unlocked = league.tier <= peakTier;
                final style = LeagueStyle.of(league.tier);
                return Container(
                  width: 88,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? style.softBackground(isDark)
                        : colors.cardBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isCurrent
                          ? style.primary
                          : colors.divider.withValues(alpha: 0.6),
                      width: isCurrent ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LeagueEmblem(
                        tier: league.tier,
                        size: isCurrent ? 34 : 30,
                        active: unlocked,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        LeagueStyle.localizedName(league.tier),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 11.5,
                          fontWeight: isCurrent
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isCurrent
                              ? style.primary
                              : unlocked
                              ? colors.primaryText
                              : colors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _LeagueSummaryCard extends StatelessWidget {
  const _LeagueSummaryCard({required this.overview, required this.fmt});

  final RatingOverview overview;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = LeagueStyle.of(overview.league.tier);
    final daily = overview.daily;
    final end = overview.cohort.endsAt ?? overview.weekEndsAt;
    final remaining = end?.difference(DateTime.now());
    final hoursLeft = remaining == null
        ? null
        : remaining <= Duration.zero
        ? 0
        : ((remaining.inMinutes + 59) ~/ 60).clamp(1, 168);
    final capTotal = (daily.gameDailyCap + daily.studyDailyCap).clamp(1, 20000);
    final dailyFraction = ((daily.gamePoints + daily.studyPoints) / capTotal)
        .clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LeagueEmblem(tier: overview.league.tier, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LeagueStyle.localizedName(overview.league.tier),
                      style: TextStyle(
                        fontFamily: 'Onest',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: colors.primaryText,
                      ),
                    ),
                    if (hoursLeft != null)
                      Text(
                        appL10n.gameRatingResultsIn(
                          hoursLeft ~/ 24,
                          hoursLeft % 24,
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.secondaryText,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: style.softBackground(
                    Theme.of(context).brightness == Brightness.dark,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  fmt.format(overview.weekScore),
                  style: TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: style.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: dailyFraction,
              minHeight: 6,
              color: style.primary,
              backgroundColor: colors.searchFieldFill,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            appL10n.ratingDailyProgress(
              fmt.format(daily.totalPoints),
              daily.gameRunsToday.clamp(0, 4),
              daily.currentRunPercent,
            ),
            style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _InfoChip(
                icon: daily.comboDone
                    ? Icons.check_circle_rounded
                    : Icons.bolt_rounded,
                label: daily.comboDone
                    ? appL10n.ratingComboDone
                    : appL10n.ratingComboPending,
                color: daily.comboDone ? colors.green : style.primary,
              ),
              if (overview.fuelBoostUntil case final boostUntil?)
                if (boostUntil.isAfter(DateTime.now()))
                  _InfoChip(
                    icon: Icons.local_gas_station_rounded,
                    label: appL10n.ratingFuelBoostBadge(
                      boostUntil
                          .difference(DateTime.now())
                          .inHours
                          .clamp(1, 999),
                    ),
                    color: colors.gold,
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneDivider extends StatelessWidget {
  const _ZoneDivider({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Onest',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Divider(
              height: 1,
              thickness: 1,
              color: color.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeasonTab extends StatelessWidget {
  const _SeasonTab({
    required this.overview,
    required this.board,
    required this.loading,
    required this.onRefresh,
  });

  final RatingOverview? overview;
  final RatingSeasonBoard? board;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (board == null && loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (board == null) {
      return _EmptyStateCard(
        icon: Icons.wifi_off_rounded,
        message: appL10n.gameRatingUnavailable,
        actionLabel: appL10n.gameRatingReload,
        onAction: onRefresh,
      );
    }

    final fmt = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final seasonScore = overview?.seasonScore ?? board!.me?.score ?? 0;
    final pinnedMe =
        board!.me != null && board!.me!.rank > board!.top.length
        ? board!.me
        : null;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                AppDimensions.spacingM,
                AppDimensions.screenPadding,
                AppDimensions.spacingXL,
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.cardRadius,
                    ),
                  ),
                  child: Row(
                    children: [
                      LeagueEmblem(
                        tier: overview?.league.tier ?? 1,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appL10n.ratingSeasonTitle(board!.season),
                              style: TextStyle(
                                fontFamily: 'Onest',
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: colors.primaryText,
                              ),
                            ),
                            if (overview?.bestSeasonRank case final best?)
                              Text(
                                appL10n.ratingBestSeasonRank(best),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colors.secondaryText,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        fmt.format(seasonScore),
                        style: TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: colors.primaryText,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingM),
                const _SeasonRewardsCard(),
                const SizedBox(height: AppDimensions.spacingM),
                _HallOfFameCard(entries: board!.hallOfFame, fmt: fmt),
                const SizedBox(height: AppDimensions.spacingM),
                if (board!.top.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        appL10n.gameRatingEmpty,
                        style: TextStyle(color: colors.secondaryText),
                      ),
                    ),
                  )
                else
                  for (final row in board!.top)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _RatingEntryTile(
                        entry: row,
                        showLeagueEmblem: true,
                      ),
                    ),
              ],
            ),
          ),
        ),
        if (pinnedMe != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              4,
              AppDimensions.screenPadding,
              12,
            ),
            child: _RatingEntryTile(entry: pinnedMe, showLeagueEmblem: true),
          ),
      ],
    );
  }
}

class _SeasonRewardsCard extends StatelessWidget {
  const _SeasonRewardsCard();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.card_giftcard_rounded, color: colors.gold, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appL10n.ratingSeasonRewardsTitle,
                  style: TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            appL10n.ratingSeasonRewardsSubtitle,
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              color: colors.secondaryText,
            ),
          ),
          const SizedBox(height: 8),
          _SeasonRewardTierTile(
            places: appL10n.ratingSeasonRewardsTop3Places,
            description: appL10n.ratingSeasonRewardsTop3Desc,
            paints: const ['gold_metallic', 'carbon', 'ruby'],
            accent: colors.gold,
          ),
          const SizedBox(height: 6),
          _SeasonRewardTierTile(
            places: appL10n.ratingSeasonRewardsTop5Places,
            description: appL10n.ratingSeasonRewardsTop5Desc,
            paints: const ['gold_metallic', 'carbon'],
            accent: colors.accent,
          ),
        ],
      ),
    );
  }
}

class _SeasonRewardTierTile extends StatelessWidget {
  const _SeasonRewardTierTile({
    required this.places,
    required this.description,
    required this.paints,
    required this.accent,
  });

  final String places;
  final String description;
  final List<String> paints;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  places,
                  style: TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              for (final paint in paints)
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(
                      GameGarageService.ratingPaintHex[paint] ??
                          accent.toARGB32(),
                    ),
                    border: Border.all(
                      color: colors.divider,
                      width: 1,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.3,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _HallOfFameCard extends StatelessWidget {
  const _HallOfFameCard({required this.entries, required this.fmt});

  final List<RatingHallOfFameEntry> entries;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: colors.gold, size: 20),
              const SizedBox(width: 8),
              Text(
                appL10n.ratingHallOfFame,
                style: TextStyle(
                  fontFamily: 'Onest',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Text(
              appL10n.ratingHallOfFameEmpty,
              style: TextStyle(fontSize: 13, color: colors.secondaryText),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < entries.length; index++) ...[
                      if (index > 0) const SizedBox(width: 10),
                      Container(
                        width: 210,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              entries[index].season,
                              style: TextStyle(
                                fontFamily: 'Onest',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: colors.accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            for (final p in entries[index].podium.take(3))
                              Text(
                                '${p.rank}. ${p.name} · ${fmt.format(p.score)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.primaryText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SchoolTab extends StatelessWidget {
  const _SchoolTab({
    required this.board,
    required this.mode,
    required this.loading,
    required this.onModeChanged,
    required this.onRefresh,
  });

  final RatingSchoolBoard? board;
  final String mode;
  final bool loading;
  final ValueChanged<String> onModeChanged;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (board == null && loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (board == null) {
      return _EmptyStateCard(
        icon: Icons.wifi_off_rounded,
        message: appL10n.gameRatingUnavailable,
        actionLabel: appL10n.gameRatingReload,
        onAction: onRefresh,
      );
    }

    final group = board!.group;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.screenPadding,
          AppDimensions.spacingM,
          AppDimensions.screenPadding,
          AppDimensions.spacingXL,
        ),
        children: [
          if (group != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (group.school.isNotEmpty)
                    Text(
                      group.school,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.secondaryText,
                      ),
                    ),
                  Text(
                    group.name,
                    style: TextStyle(
                      fontFamily: 'Onest',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'week',
                        label: Text(appL10n.ratingModeWeek),
                      ),
                      ButtonSegment(
                        value: 'season',
                        label: Text(appL10n.ratingModeMonth),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (sel) {
                      if (sel.isNotEmpty) onModeChanged(sel.first);
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppDimensions.spacingM),
          if (board!.top.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              ),
              child: Text(
                appL10n.ratingSchoolEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.secondaryText),
              ),
            )
          else
            for (final row in board!.top)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _RatingEntryTile(entry: row, showLeagueEmblem: true),
              ),
        ],
      ),
    );
  }
}

class _RatingEntryTile extends StatelessWidget {
  const _RatingEntryTile({
    required this.entry,
    this.showLeagueEmblem = false,
  });

  final RatingEntry entry;
  final bool showLeagueEmblem;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fmt = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final medal = switch (entry.rank) {
      1 => colors.gold,
      2 => const Color(0xFFA7B1BC),
      3 => const Color(0xFFC98A5A),
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isMe ? colors.accentSurface10 : colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: entry.isMe
            ? Border.all(color: colors.accent.withValues(alpha: 0.45))
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              entry.rank > 0 ? '${entry.rank}' : '—',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Onest',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: medal ?? colors.primaryText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          UserAvatar(
            url: entry.avatarUrl,
            size: 38,
            leagueTier: entry.league,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 14,
                          fontWeight: entry.isMe
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                    if (entry.isPremium) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.verified_rounded,
                        color: colors.gold,
                        size: 15,
                      ),
                    ],
                  ],
                ),
                if (entry.isMe || showLeagueEmblem)
                  Text(
                    entry.isMe
                        ? appL10n.gameRatingYou
                        : LeagueStyle.localizedName(entry.league),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.secondaryText,
                    ),
                  ),
              ],
            ),
          ),
          if (showLeagueEmblem) ...[
            const SizedBox(width: 6),
            LeagueEmblem(tier: entry.league, size: 22),
          ],
          const SizedBox(width: 10),
          Text(
            fmt.format(entry.score),
            style: TextStyle(
              fontFamily: 'Onest',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: colors.primaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.fetchedAt, required this.onReload});

  final DateTime fetchedAt;
  final Future<void> Function() onReload;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final now = DateTime.now();
    final today =
        fetchedAt.year == now.year &&
        fetchedAt.month == now.month &&
        fetchedAt.day == now.day;
    final stamp = today
        ? DateFormat.Hm(appL10n.localeName).format(fetchedAt)
        : DateFormat.MMMd(appL10n.localeName).add_Hm().format(fetchedAt);

    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        onTap: onReload,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 16,
                color: colors.secondaryText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appL10n.gameRatingStaleAt(stamp),
                  style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                ),
              ),
              Text(
                appL10n.gameRatingReload,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: colors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final Future<void> Function() onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: colors.secondaryText),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.secondaryText, fontSize: 14.5),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
