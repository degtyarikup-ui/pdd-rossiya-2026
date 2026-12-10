import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';

/// Единый экран рейтинга: недельная лига, месячный сезон (Топ-100, награды,
/// Зал славы) и таблица группы автошколы.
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
      oldController.removeListener(_onTabChanged);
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
    final cachedGroupId = ref
        .read(ratingServiceProvider)
        .overview
        ?.schoolGroupId;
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

  void _showRulesSheet() {
    HapticFeedbackHelper.tap();
    final colors = AppColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            4,
            AppDimensions.screenPadding,
            AppDimensions.spacingXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                appL10n.ratingRulesTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 18),
              _RulesSectionLabel(appL10n.ratingRuleStudyTitle),
              _RulesTableCard(
                rows: [
                  (
                    label: appL10n.ratingRuleNewQuestions,
                    value: '+15',
                    accent: colors.accent,
                  ),
                  (
                    label: appL10n.ratingRuleTicketsPass,
                    value: '+120 / +250',
                    accent: colors.accent,
                  ),
                  (
                    label: appL10n.ratingRuleMistakeFix,
                    value: '+30',
                    accent: colors.accent,
                  ),
                  (
                    label: appL10n.ratingRuleExamPass,
                    value: '+250 / +400',
                    accent: colors.accent,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _RulesSectionLabel(appL10n.ratingRuleGamesAndBonuses),
              _RulesTableCard(
                rows: [
                  (
                    label: appL10n.ratingRuleGamesTitle,
                    value: appL10n.ratingRuleGamesCap,
                    accent: colors.green,
                  ),
                  (
                    label: appL10n.ratingRuleComboLabel,
                    value: '+150',
                    accent: colors.gold,
                  ),
                  (
                    label: appL10n.ratingRuleStreakLabel,
                    value: appL10n.ratingRuleStreakValue,
                    accent: colors.gold,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _RulesSectionLabel(appL10n.ratingRuleLeaguesTitle),
              _RulesTableCard(
                rows: [
                  (
                    label: appL10n.ratingRuleLeaguesWeekly,
                    value: appL10n.ratingRuleLeaguesWeeklyValue,
                    accent: colors.primaryText,
                  ),
                  (
                    label: appL10n.ratingRuleSeasonTop5,
                    value: appL10n.ratingRuleSeasonTop5Value,
                    accent: colors.primaryText,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                child: Text(appL10n.done),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
    final tabController = _tabController!;

    return AppContentFrame(
      maxWidth: AppContentFrame.readingWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: colors.cardBackground,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    AppDimensions.spacingL,
                    AppDimensions.screenPadding,
                    AppDimensions.spacingM,
                  ),
                  child: Row(
                    children: [
                      AppChromeIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () {
                          HapticFeedbackHelper.tap();
                          Navigator.maybePop(context);
                        },
                      ),
                      const SizedBox(width: AppDimensions.spacingM),
                      Expanded(
                        child: Text(
                          appL10n.ratingTitle,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                      ),
                      Tooltip(
                        message: appL10n.ratingHowItWorks,
                        child: AppChromeIconButton(
                          icon: Icons.help_outline_rounded,
                          onTap: _showRulesSheet,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (user != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    0,
                    AppDimensions.screenPadding,
                    AppDimensions.spacingM,
                  ),
                  child: AnimatedBuilder(
                    animation: tabController,
                    builder: (context, _) => _RatingSegmentedBar(
                      labels: [
                        appL10n.ratingTabLeague,
                        appL10n.ratingTabSeason,
                        if (hasSchool) appL10n.ratingTabSchool,
                      ],
                      selectedIndex: tabController.index,
                      trackColor: colors.cardBackground,
                      onSelected: (index) {
                        HapticFeedbackHelper.select();
                        _userChangedTab = true;
                        tabController.animateTo(index);
                      },
                    ),
                  ),
                ),
              Expanded(
                child: user == null
                    ? const _GuestView()
                    : TabBarView(
                        controller: tabController,
                        children: [
                          _LeagueTab(
                            overview: overview,
                            loading: _loadingOverview,
                            onRefresh: _refreshOverview,
                            onRules: _showRulesSheet,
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
                                HapticFeedbackHelper.select();
                                setState(() => _schoolMode = mode);
                                unawaited(_refreshSchool());
                              },
                              onRefresh: _refreshSchool,
                            ),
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

class _RatingSegmentedBar extends StatelessWidget {
  const _RatingSegmentedBar({
    required this.labels,
    required this.selectedIndex,
    required this.trackColor,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final Color trackColor;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? colors.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: i == selectedIndex
                            ? AppColors.white
                            : colors.secondaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RulesSectionLabel extends StatelessWidget {
  const _RulesSectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        left: AppDimensions.spacingXS,
        bottom: AppDimensions.spacingS,
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.secondaryText,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _RulesTableCard extends StatelessWidget {
  const _RulesTableCard({required this.rows});

  final List<({String label, String value, Color accent})> rows;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: colors.divider,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].label,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: colors.primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    rows[i].value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: rows[i].accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestView extends StatelessWidget {
  const _GuestView();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.screenPadding,
          AppDimensions.spacingM,
          AppDimensions.screenPadding,
          AppDimensions.spacingXXL,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Image.asset(
                  'assets/images/achievements/rank_3.webp',
                  width: 128,
                  height: 128,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                appL10n.ratingGuestTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () => AuthModalSheet.show(context),
                child: Text(appL10n.ratingSignInAction),
              ),
            ],
          ),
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
    required this.onRules,
  });

  final RatingOverview? overview;
  final bool loading;
  final Future<void> Function() onRefresh;
  final VoidCallback onRules;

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

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppDimensions.screenPadding,
          0,
          AppDimensions.screenPadding,
          AppDimensions.spacingXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _LeagueHeroCard(overview: data, fmt: fmt, onRules: onRules),
          if (data.stale && data.fetchedAt != null) ...[
            const SizedBox(height: AppDimensions.spacingM),
            _StaleBanner(fetchedAt: data.fetchedAt!, onReload: onRefresh),
          ],
          const SizedBox(height: AppDimensions.spacingM),
          if (cohort.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LeagueEmblem(tier: data.league.tier, size: 48),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: Text(
                      appL10n.ratingCohortJoinHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: colors.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            _CohortLeaderboardCard(cohort: cohort),
        ],
      ),
    );
  }
}

class _LeagueHeroCard extends StatefulWidget {
  const _LeagueHeroCard({
    required this.overview,
    required this.fmt,
    required this.onRules,
  });

  final RatingOverview overview;
  final NumberFormat fmt;
  final VoidCallback onRules;

  @override
  State<_LeagueHeroCard> createState() => _LeagueHeroCardState();
}

class _LeagueHeroCardState extends State<_LeagueHeroCard> {
  int? _inspectedTier;

  @override
  void didUpdateWidget(covariant _LeagueHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overview.league.tier != widget.overview.league.tier) {
      _inspectedTier = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overview = widget.overview;
    final fmt = widget.fmt;
    final currentTier = overview.league.tier;
    final shownTier = _inspectedTier ?? currentTier;
    final shownStyle = LeagueStyle.of(shownTier);
    final daily = overview.daily;

    final end = overview.cohort.endsAt ?? overview.weekEndsAt;
    final remaining = end?.difference(DateTime.now());
    final hoursLeft = remaining == null
        ? null
        : remaining <= Duration.zero
        ? 0
        : ((remaining.inMinutes + 59) ~/ 60).clamp(1, 168);

    final String? countdown = hoursLeft == null
        ? null
        : hoursLeft >= 24
        ? appL10n.ratingEndsInDaysHours(hoursLeft ~/ 24, hoursLeft % 24)
        : appL10n.ratingEndsInHours(hoursLeft);

    final activeBoostHours =
        overview.fuelBoostUntil != null &&
            overview.fuelBoostUntil!.isAfter(DateTime.now())
        ? overview.fuelBoostUntil!
              .difference(DateTime.now())
              .inHours
              .clamp(1, 999)
        : null;

    final cohort = overview.cohort;
    final myRank =
        cohort.me?.rank ?? cohort.top.where((e) => e.isMe).firstOrNull?.rank;
    final inPromote =
        myRank != null && myRank > 0 && myRank <= cohort.zones.promoteCount;
    final inDemote =
        myRank != null &&
        myRank > 0 &&
        cohort.zones.demoteCount > 0 &&
        cohort.total > cohort.zones.demoteCount &&
        myRank > cohort.total - cohort.zones.demoteCount;
    final Color rankColor = inPromote
        ? colors.green
        : inDemote
        ? colors.red
        : colors.primaryText;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 6 лиг по возрастанию: активная (или выбранная) выделена мягкой подложкой.
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 310;
              final activeSize = compact ? 34.0 : 40.0;
              final otherSize = compact ? 24.0 : 28.0;
              final pad = compact ? 4.0 : 5.0;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (final league in RatingLeague.all)
                    Semantics(
                      button: true,
                      selected: league.tier == shownTier,
                      label: LeagueStyle.localizedName(league.tier),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedbackHelper.select();
                          setState(() {
                            if (league.tier == currentTier ||
                                _inspectedTier == league.tier) {
                              _inspectedTier = null;
                            } else {
                              _inspectedTier = league.tier;
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.all(
                            league.tier == shownTier ? pad : 0,
                          ),
                          decoration: BoxDecoration(
                            color: league.tier == shownTier
                                ? shownStyle.softBackground(isDark)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: LeagueEmblem(
                            tier: league.tier,
                            size: league.tier == shownTier
                                ? activeSize
                                : otherSize,
                            active:
                                league.tier <= overview.peakLeague ||
                                league.tier == _inspectedTier,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LeagueStyle.localizedName(shownTier),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (_inspectedTier != null && _inspectedTier != currentTier)
                      Text(
                        appL10n.ratingLeagueOfTotal(
                          _inspectedTier!,
                          RatingLeague.all.length,
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: shownStyle.ink(isDark),
                        ),
                      )
                    else if (countdown != null)
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: colors.secondaryText,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              countdown,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.secondaryText,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    fmt.format(overview.weekScore),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      color: colors.primaryText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    appL10n.ratingWeekScoreLabel,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.1,
                      color: colors.secondaryText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingL),
          Divider(height: 1, thickness: 1, color: colors.divider),
          const SizedBox(height: AppDimensions.spacingM),
          Row(
            children: [
              _MetricTile(
                value: myRank != null && myRank > 0 ? '#$myRank' : '—',
                label: appL10n.ratingMetricPlace,
                color: rankColor,
              ),
              const _MetricDivider(),
              _MetricTile(
                value: '+${fmt.format(daily.totalPoints)}',
                label: appL10n.streakCalendarToday,
              ),
              const _MetricDivider(),
              _MetricTile(
                value: daily.comboDone ? '✓' : '+150',
                label: appL10n.ratingMetricCombo,
                color: daily.comboDone ? colors.green : colors.gold,
                onTap: widget.onRules,
              ),
              if (activeBoostHours != null) ...[
                const _MetricDivider(),
                _MetricTile(
                  value: appL10n.ratingFuelBoostShort(activeBoostHours),
                  label: appL10n.ratingMetricFuel,
                  color: colors.accent,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CohortLeaderboardCard extends StatelessWidget {
  const _CohortLeaderboardCard({required this.cohort});

  final RatingCohort cohort;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final top = cohort.top;
    final promoteCount = cohort.zones.promoteCount.clamp(0, top.length);
    final demoteCount = cohort.zones.demoteCount;
    final demoteStart = demoteCount > 0 && cohort.total > demoteCount
        ? (cohort.total - demoteCount).clamp(promoteCount, top.length)
        : top.length;

    final children = <Widget>[];
    if (promoteCount == top.length && promoteCount > 0) {
      children.add(
        _ZoneThresholdRow(
          label: appL10n.ratingZonePromote,
          color: colors.green,
          icon: Icons.arrow_upward_rounded,
        ),
      );
    }

    for (var i = 0; i < top.length; i++) {
      final hasPromoteLine =
          i > 0 && i == promoteCount && promoteCount < top.length;
      final hasDemoteLine = i == demoteStart && demoteStart < top.length;
      if (hasPromoteLine) {
        children.add(
          _ZoneThresholdRow(
            label: appL10n.ratingZonePromote,
            color: colors.green,
            icon: Icons.arrow_upward_rounded,
          ),
        );
      }
      if (hasDemoteLine) {
        children.add(
          _ZoneThresholdRow(
            label: appL10n.ratingZoneDemote,
            color: colors.red,
            icon: Icons.arrow_downward_rounded,
          ),
        );
      }
      if (!hasPromoteLine &&
          !hasDemoteLine &&
          i > 0 &&
          !top[i].isMe &&
          !top[i - 1].isMe) {
        children.add(
          Divider(height: 1, thickness: 1, indent: 56, color: colors.divider),
        );
      }

      final Color? rankColorOverride = i < promoteCount
          ? colors.green
          : i >= demoteStart
          ? colors.red
          : null;

      children.add(
        _RatingRow(entry: top[i], rankColorOverride: rankColorOverride),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ZoneThresholdRow extends StatelessWidget {
  const _ZoneThresholdRow({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final lineColor = color.withValues(alpha: 0.25);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Container(height: 1, color: lineColor),
          Container(
            color: colors.cardBackground,
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    this.color,
    this.onTap,
  });

  final String value;
  final String label;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.2,
              color: color ?? colors.primaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            height: 1.1,
            color: colors.secondaryText,
          ),
        ),
      ],
    );
    return Expanded(
      child: onTap == null
          ? body
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: body,
            ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(width: 1, height: 26, color: colors.divider);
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

  void _showRewardsSheet(BuildContext context) {
    HapticFeedbackHelper.tap();
    final colors = AppColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            4,
            AppDimensions.screenPadding,
            AppDimensions.spacingXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Image.asset(
                  'assets/images/achievements/rank_4.webp',
                  width: 84,
                  height: 84,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                appL10n.ratingSeasonRewardsTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 18),
              _SeasonRewardRow(
                places: appL10n.ratingSeasonRewardsTop3Places,
                badgeLabel: appL10n.ratingRewardTop3Badge,
                paints: const ['gold_metallic', 'carbon', 'ruby'],
                accent: colors.gold,
              ),
              const SizedBox(height: 10),
              _SeasonRewardRow(
                places: appL10n.ratingSeasonRewardsTop5Places,
                badgeLabel: appL10n.ratingRewardTop5Badge,
                paints: const ['gold_metallic', 'carbon'],
                accent: colors.accent,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                child: Text(appL10n.done),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHallOfFameSheet(
    BuildContext context,
    List<RatingHallOfFameEntry> entries,
    NumberFormat fmt,
    String locale,
  ) {
    HapticFeedbackHelper.tap();
    final colors = AppColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            4,
            AppDimensions.screenPadding,
            AppDimensions.spacingXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                appL10n.ratingHallOfFame,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.searchFieldFill,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatSeasonLabel(entries[i].season, locale),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final p in entries[i].podium.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text(
                                  '${p.rank}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _rankColor(p.rank, colors),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryText,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                fmt.format(p.score),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.secondaryText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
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
    );
  }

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

    final locale = Localizations.localeOf(context).toLanguageTag();
    final fmt = NumberFormat.decimalPattern(locale);
    final seasonScore = overview?.seasonScore ?? board!.me?.score ?? 0;
    final myRank = board!.me?.rank;
    final bestRank = overview?.bestSeasonRank;
    final seasonEnd = overview?.seasonEndsAt;
    final seasonRemaining = seasonEnd?.difference(DateTime.now());
    final String? seasonTimeLeft = seasonRemaining == null
        ? null
        : seasonRemaining <= Duration.zero
        ? null
        : seasonRemaining.inDays >= 1
        ? appL10n.ratingEndsInDays(seasonRemaining.inDays)
        : appL10n.ratingEndsInHours(seasonRemaining.inHours.clamp(1, 24));

    final hasMetrics =
        (myRank != null && myRank > 0) ||
        bestRank != null ||
        seasonTimeLeft != null;

    final pinnedMe = board!.me != null && board!.me!.rank > board!.top.length
        ? board!.me
        : null;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    final showPodium = board!.top.length >= 3 && !largeText;
    final listEntries = showPodium ? board!.top.sublist(3) : board!.top;
    final latestChampion =
        board!.hallOfFame.isNotEmpty &&
            board!.hallOfFame.first.podium.isNotEmpty
        ? board!.hallOfFame.first.podium.first.name
        : null;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                0,
                AppDimensions.screenPadding,
                AppDimensions.spacingXL +
                    (pinnedMe == null
                        ? MediaQuery.paddingOf(context).bottom
                        : 0),
              ),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.cardRadius,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppDimensions.spacingL),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                _formatSeasonLabel(board!.season, locale),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  height: 1.15,
                                  color: colors.primaryText,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  fmt.format(seasonScore),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    height: 1.1,
                                    color: colors.primaryText,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  appL10n.ratingSeasonScoreLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.1,
                                    color: colors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (hasMetrics) ...[
                        Divider(height: 1, thickness: 1, color: colors.divider),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spacingL,
                            vertical: AppDimensions.spacingM,
                          ),
                          child: Row(
                            children: [
                              if (myRank != null && myRank > 0) ...[
                                _MetricTile(
                                  value: '#$myRank',
                                  label: appL10n.ratingMetricPlace,
                                ),
                                if (bestRank != null || seasonTimeLeft != null)
                                  const _MetricDivider(),
                              ],
                              if (bestRank != null) ...[
                                _MetricTile(
                                  value: '#$bestRank',
                                  label: appL10n.gameLobbyRecord,
                                  color: bestRank <= 5 ? colors.gold : null,
                                ),
                                if (seasonTimeLeft != null)
                                  const _MetricDivider(),
                              ],
                              if (seasonTimeLeft != null)
                                _MetricTile(
                                  value: seasonTimeLeft,
                                  label: appL10n.ratingMetricTimeLeft,
                                ),
                            ],
                          ),
                        ),
                      ],
                      Divider(height: 1, thickness: 1, color: colors.divider),
                      InkWell(
                        key: const ValueKey('season-rewards-row'),
                        onTap: () => _showRewardsSheet(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spacingL,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const _PaintDots(
                                paints: ['gold_metallic', 'carbon', 'ruby'],
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  appL10n.ratingTop5Prizes,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryText,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: colors.secondaryText,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (board!.hallOfFame.isNotEmpty) ...[
                        Divider(height: 1, thickness: 1, color: colors.divider),
                        InkWell(
                          key: const ValueKey('season-hall-of-fame-row'),
                          onTap: () => _showHallOfFameSheet(
                            context,
                            board!.hallOfFame,
                            fmt,
                            locale,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.spacingL,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.emoji_events_rounded,
                                  size: 18,
                                  color: colors.gold,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  appL10n.ratingHallOfFame,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryText,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: latestChampion != null
                                      ? Text(
                                          latestChampion,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: colors.secondaryText,
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: colors.secondaryText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingM),
                if (board!.top.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colors.cardBackground,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.cardRadius,
                      ),
                    ),
                    child: Text(
                      appL10n.gameRatingEmpty,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.secondaryText),
                    ),
                  )
                else ...[
                  if (showPodium) ...[
                    _SeasonPodium(
                      entries: board!.top.take(3).toList(),
                      fmt: fmt,
                    ),
                    if (listEntries.isNotEmpty)
                      const SizedBox(height: AppDimensions.spacingM),
                  ],
                  if (listEntries.isNotEmpty)
                    _LeaderboardGroupCard(
                      entries: listEntries,
                      showLeagueEmblem: true,
                    ),
                ],
              ],
            ),
          ),
        ),
        if (pinnedMe != null)
          Container(
            color: colors.cardBackground,
            padding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              8,
              AppDimensions.screenPadding,
              8 + MediaQuery.paddingOf(context).bottom,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              child: _RatingRow(entry: pinnedMe, showLeagueEmblem: true),
            ),
          ),
      ],
    );
  }
}

class _SeasonPodium extends StatelessWidget {
  const _SeasonPodium({required this.entries, required this.fmt});

  final List<RatingEntry> entries;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    // Пьедестал: 2-е слева, 1-е в центре выше, 3-е справа.
    final order = [entries[1], entries[0], entries[2]];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < order.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _PodiumCard(entry: order[i], isFirst: i == 1, fmt: fmt),
          ),
        ],
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.entry,
    required this.isFirst,
    required this.fmt,
  });

  final RatingEntry entry;
  final bool isFirst;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rankColor = _rankColor(entry.rank, colors);
    final cardColor = entry.isMe
        ? colors.accentSurface10
        : isFirst
        ? colors.goldLightSurface
        : colors.cardBackground;

    return Container(
      padding: EdgeInsets.fromLTRB(8, isFirst ? 16 : 12, 8, isFirst ? 16 : 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${entry.rank}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: rankColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 5),
              LeagueEmblem(tier: entry.league, size: 18),
            ],
          ),
          SizedBox(height: isFirst ? 10 : 8),
          UserAvatar(url: entry.avatarUrl, size: isFirst ? 56 : 44),
          SizedBox(height: isFirst ? 10 : 8),
          Text(
            entry.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: entry.isMe ? FontWeight.w700 : FontWeight.w600,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            fmt.format(entry.score),
            maxLines: 1,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isFirst ? colors.gold : colors.secondaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaintDots extends StatelessWidget {
  const _PaintDots({required this.paints});

  final List<String> paints;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < paints.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(
                GameGarageService.ratingPaintHex[paints[i]] ??
                    colors.gold.toARGB32(),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SeasonRewardRow extends StatelessWidget {
  const _SeasonRewardRow({
    required this.places,
    required this.badgeLabel,
    required this.paints,
    required this.accent,
  });

  final String places;
  final String badgeLabel;
  final List<String> paints;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                places,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
              const Spacer(),
              Icon(Icons.workspace_premium_rounded, size: 16, color: accent),
              const SizedBox(width: 4),
              Text(
                badgeLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final paint in paints)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(
                          GameGarageService.ratingPaintHex[paint] ??
                              colors.gold.toARGB32(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      gamePaintName(paint),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.secondaryText,
                      ),
                    ),
                  ],
                ),
            ],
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
        padding: EdgeInsets.fromLTRB(
          AppDimensions.screenPadding,
          0,
          AppDimensions.screenPadding,
          AppDimensions.spacingXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (group != null)
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingL),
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
                        fontSize: 13,
                        color: colors.secondaryText,
                      ),
                    ),
                  Text(
                    group.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _RatingSegmentedBar(
                    labels: [appL10n.ratingModeWeek, appL10n.ratingModeMonth],
                    selectedIndex: mode == 'season' ? 1 : 0,
                    trackColor: colors.searchFieldFill,
                    onSelected: (index) =>
                        onModeChanged(index == 1 ? 'season' : 'week'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppDimensions.spacingM),
          if (board!.top.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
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
            _LeaderboardGroupCard(entries: board!.top, showLeagueEmblem: true),
        ],
      ),
    );
  }
}

class _LeaderboardGroupCard extends StatelessWidget {
  const _LeaderboardGroupCard({
    required this.entries,
    this.showLeagueEmblem = false,
  });

  final List<RatingEntry> entries;
  final bool showLeagueEmblem;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0 && !entries[i].isMe && !entries[i - 1].isMe)
              Divider(
                height: 1,
                thickness: 1,
                indent: 56,
                color: colors.divider,
              ),
            _RatingRow(entry: entries[i], showLeagueEmblem: showLeagueEmblem),
          ],
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.entry,
    this.showLeagueEmblem = false,
    this.rankColorOverride,
  });

  final RatingEntry entry;
  final bool showLeagueEmblem;
  final Color? rankColorOverride;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fmt = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final rankColor =
        rankColorOverride ??
        (showLeagueEmblem
            ? _rankColor(entry.rank, colors)
            : (entry.isMe ? colors.accent : colors.secondaryText));

    return Container(
      color: entry.isMe ? colors.accentSurface10 : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              entry.rank > 0 ? '${entry.rank}' : '—',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: rankColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          UserAvatar(url: entry.avatarUrl, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: entry.isMe ? FontWeight.w700 : FontWeight.w500,
                color: colors.primaryText,
              ),
            ),
          ),
          if (showLeagueEmblem) ...[
            const SizedBox(width: 8),
            LeagueEmblem(tier: entry.league, size: 22),
          ],
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: showLeagueEmblem ? 54 : 0),
            child: Text(
              fmt.format(entry.score),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color _rankColor(int rank, AppThemeColors colors) => switch (rank) {
  1 => colors.gold,
  2 => const Color(0xFF8594A8),
  3 => const Color(0xFFC9834F),
  _ => colors.secondaryText,
};

String _formatSeasonLabel(String raw, String locale) {
  final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(raw.trim());
  if (match == null) return appL10n.ratingSeasonTitle(raw);
  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  if (year == null || month == null || month < 1 || month > 12) {
    return appL10n.ratingSeasonTitle(raw);
  }
  try {
    final formatted = DateFormat.yMMMM(
      locale,
    ).format(DateTime(year, month)).replaceFirst(RegExp(r'\s*г\.$'), '');
    if (formatted.isEmpty) return appL10n.ratingSeasonTitle(raw);
    return formatted[0].toUpperCase() + formatted.substring(1);
  } catch (_) {
    return appL10n.ratingSeasonTitle(raw);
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                  style: TextStyle(fontSize: 13, color: colors.secondaryText),
                ),
              ),
              Text(
                appL10n.gameRatingReload,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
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
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
