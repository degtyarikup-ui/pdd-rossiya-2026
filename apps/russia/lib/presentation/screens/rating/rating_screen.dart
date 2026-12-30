import 'package:pdd_app/data/services/game_score_outbox.dart';
import 'package:pdd_app/data/services/game_leaderboard_service.dart';
import 'package:pdd_app/core/config/school_pilot.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_screen.dart';
import 'package:pdd_app/presentation/screens/rating/leagues_screen.dart';
import 'package:pdd_app/presentation/screens/tickets/tickets_screen.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/result_share.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';
import 'package:share_plus/share_plus.dart';

/// Единая таблица мест за неделю. Вкладка «Моя группа» есть только у
/// учеников автошколы, переход в лиги — только из общего рейтинга.
class RatingScreen extends ConsumerStatefulWidget {
  const RatingScreen({
    super.key,
    this.initialTab = 0,
    this.onOpenTickets,
    this.onOpenGames,
  });

  final int initialTab;
  final VoidCallback? onOpenTickets;
  final VoidCallback? onOpenGames;

  static Future<void> show(
    BuildContext context, {
    int initialTab = 0,
    VoidCallback? onOpenTickets,
    VoidCallback? onOpenGames,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RatingScreen(
          initialTab: initialTab,
          onOpenTickets: onOpenTickets,
          onOpenGames: onOpenGames,
        ),
      ),
    );
  }

  @override
  ConsumerState<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends ConsumerState<RatingScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  int _tabCount = 1;
  bool _userChangedTab = false;
  bool _loadingOverview = false;
  bool _loadingSchool = false;
  String? _loadedForUserId;
  bool _refreshScheduled = false;
  Timer? _weekTimer;
  DateTime? _weekEnd;

  @override
  void initState() {
    super.initState();
    _loadedForUserId = ref.read(currentUserProvider)?.id;
    final service = ref.read(ratingServiceProvider);
    final hasSchool =
        schoolPilotEnabled &&
        (service.overview?.schoolGroupId != null ||
            service.schoolBoard?.inGroup == true);
    _syncTabController(hasSchool: hasSchool, initialIndex: widget.initialTab);
    if (_loadedForUserId != null) _scheduleRefresh();
  }

  void _scheduleRefresh() {
    if (_refreshScheduled) return;
    _refreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshScheduled = false;
      unawaited(_refreshAll());
    });
  }

  // Update the rounded countdown when the displayed hour changes. At rollover
  // never leave the previous week's positions on screen as current results.
  void _watchWeekEnd(DateTime? end) {
    if (end == _weekEnd) return;
    _weekEnd = end;
    _weekTimer?.cancel();
    if (end == null) return;
    final remaining = end.difference(DateTime.now());
    if (remaining <= Duration.zero) return;
    final hours =
        (remaining.inMicroseconds - 1) ~/ Duration.microsecondsPerHour;
    _weekTimer = Timer(remaining - Duration(hours: hours), () {
      if (!mounted) return;
      setState(() => _weekEnd = null);
      if (!end.isAfter(DateTime.now())) unawaited(_refreshAll());
    });
  }

  @override
  void dispose() {
    _weekTimer?.cancel();
    _tabController?.dispose();
    super.dispose();
  }

  void _syncTabController({required bool hasSchool, int initialIndex = 0}) {
    final targetCount = hasSchool ? 2 : 1;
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
    final service = ref.read(ratingServiceProvider);
    if (_tabController!.index == 1 && service.schoolBoard == null) {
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

  Future<void> _refreshSchool() async {
    if (!schoolPilotEnabled || _loadingSchool) return;
    setState(() => _loadingSchool = true);
    try {
      await ref.read(ratingServiceProvider).fetchSchool(mode: 'week');
    } finally {
      if (mounted) setState(() => _loadingSchool = false);
    }
  }

  void _openTickets() {
    HapticFeedbackHelper.tap();
    final nav = Navigator.of(context);
    if (widget.onOpenTickets != null) {
      if (nav.canPop()) nav.pop();
      widget.onOpenTickets!();
      return;
    }
    final route = MaterialPageRoute<void>(
      builder: (_) => const TicketsScreen(),
    );
    if (nav.canPop()) {
      unawaited(nav.pushReplacement(route));
    } else {
      unawaited(nav.push(route));
    }
  }

  void _openGames() {
    HapticFeedbackHelper.tap();
    final nav = Navigator.of(context);
    if (widget.onOpenGames != null) {
      if (nav.canPop()) nav.pop();
      widget.onOpenGames!();
      return;
    }
    final route = MaterialPageRoute<void>(
      builder: (_) => const GamesHubScreen(),
    );
    if (nav.canPop()) {
      unawaited(nav.pushReplacement(route));
    } else {
      unawaited(nav.push(route));
    }
  }

  Future<void> _shareRating(RatingOverview overview) async {
    HapticFeedbackHelper.tap();
    final leagueName = LeagueStyle.localizedName(overview.league.tier);
    final rank = _leagueMe(overview.cohort)?.rank;
    final url = CountryConfig.current.shareUrl;
    final text = rank != null && rank > 0
        ? appL10n.ratingShareRankText(rank, leagueName, appL10n.appName, url)
        : appL10n.ratingShareLeagueText(leagueName, appL10n.appName, url);
    final origin = sharePositionOrigin(context);
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: origin),
      );
      if (result.status != ShareResultStatus.unavailable) return;
    } catch (_) {
      // Fallback to clipboard below.
    }
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(appL10n.copiedToClipboard)));
  }

  void _showLeaguesScreen(RatingOverview overview) {
    HapticFeedbackHelper.tap();
    unawaited(LeaguesScreen.show(context, overview: overview));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(currentUserProvider);
    if (user?.id != _loadedForUserId) {
      _loadedForUserId = user?.id;
      if (user != null) _scheduleRefresh();
    }
    final ratingService = ref.watch(ratingServiceProvider);
    final overview = ratingService.overview;
    final schoolBoard = ratingService.schoolBoard;
    final hasSchool =
        schoolPilotEnabled &&
        (overview?.schoolGroupId != null || schoolBoard?.inGroup == true);

    _syncTabController(hasSchool: hasSchool);
    final tabController = _tabController!;
    final end = overview?.cohort.endsAt ?? overview?.weekEndsAt;
    _watchWeekEnd(user == null ? null : end);
    final now = DateTime.now();
    final currentWeek =
        overview != null &&
        !overview.cohort.finalized &&
        overview.isCurrentAt(now) &&
        (end == null || end.isAfter(now)) &&
        (overview.cohort.isEmpty ||
            overview.cohort.league == overview.league.tier) &&
        (overview.cohort.week.isEmpty || overview.cohort.week == overview.week);
    final leagueBoard = _leagueBoard(overview, currentWeek: currentWeek);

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
          child: AppHeaderColumn(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    AppDimensions.spacingM,
                    AppDimensions.screenPadding,
                    AppDimensions.spacingM,
                  ),
                  child: Row(
                    children: [
                      Tooltip(
                        message: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        child: AppChromeIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () {
                            HapticFeedbackHelper.tap();
                            Navigator.maybePop(context);
                          },
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Expanded(
                        child: Text(
                          appL10n.ratingTitle,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      SizedBox.square(
                        dimension: AppChromeIconButton.size,
                        child: user != null && currentWeek && !overview.stale
                            ? AnimatedBuilder(
                                animation: tabController,
                                builder: (_, share) => tabController.index == 0
                                    ? share!
                                    : const SizedBox.shrink(),
                                child: Tooltip(
                                  message: appL10n.share,
                                  child: AppChromeIconButton(
                                    key: const ValueKey('rating-share-button'),
                                    icon: Icons.ios_share_rounded,
                                    onTap: () =>
                                        unawaited(_shareRating(overview)),
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              if (user != null)
                if (GameLeaderboardService.instance.delivery
                    case final delivery?)
                  ValueListenableBuilder<GameScoreDelivery>(
                    valueListenable: delivery,
                    builder: (context, state, _) {
                      if (state == GameScoreDelivery.confirmed) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.screenPadding,
                          vertical: AppDimensions.spacingS,
                        ),
                        child: Text(
                          state == GameScoreDelivery.pending
                              ? appL10n.gameRankPending
                              : appL10n.gameRankUnverified,
                          style: TextStyle(
                            color: colors.secondaryText,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      );
                    },
                  ),
              if (user != null && hasSchool)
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
                        appL10n.ratingTabSchool,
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
                    : hasSchool
                    ? TabBarView(
                        clipBehavior: Clip.none,
                        controller: tabController,
                        children: [
                          leagueBoard,
                          _schoolBoard(schoolBoard, overview),
                        ],
                      )
                    : leagueBoard,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _leagueBoard(RatingOverview? data, {required bool currentWeek}) {
    final loading = _loadingOverview || _refreshScheduled;
    final unavailable = _LoadState(loading: loading, onRetry: _refreshOverview);
    if (data == null) return unavailable;
    // A previous week's scores are no longer actionable, but league details
    // and lifetime rewards remain available from the cached snapshot.
    final cohort = currentWeek ? data.cohort : const RatingCohort();
    final me = _leagueMe(cohort);
    final hasScores =
        data.weekScore > 0 ||
        me != null ||
        cohort.top.any((entry) => entry.score > 0);
    final joining =
        currentWeek && !hasScores && (cohort.isEmpty || cohort.top.isNotEmpty);
    return _RankedBoard(
      key: ValueKey(data.week),
      onRefresh: _refreshOverview,
      header: _LeagueHeader(
        overview: data,
        showStanding: currentWeek && !data.stale,
        me: me,
        onTap: () => _showLeaguesScreen(data),
      ),
      overview: data,
      entries: joining ? const [] : cohort.top,
      me: me,
      staleAt:
          currentWeek &&
              data.stale &&
              (cohort.top.isNotEmpty || me != null || joining)
          ? data.fetchedAt
          : null,
      // Fast responses can already have a score but no group. Don't ask an
      // active player to earn their "first points" while fetching that group.
      empty: joining
          ? _StartWeekCard(onOpenTickets: _openTickets, onOpenGames: _openGames)
          : unavailable,
    );
  }

  Widget _schoolBoard(RatingSchoolBoard? school, RatingOverview? overview) {
    final unavailable = _LoadState(
      loading: _loadingSchool || _refreshScheduled,
      onRetry: _refreshSchool,
    );
    final group = school?.group;
    if (school == null || !school.inGroup || group == null) return unavailable;

    // The server uses sortable YYYY-Www keys. Either response may arrive
    // first at rollover; older clients may not provide the school week at all.
    final week = school.week;
    final previousWeek =
        week != null &&
        week.isNotEmpty &&
        overview != null &&
        overview.week.isNotEmpty &&
        (week.compareTo(overview.week) < 0 ||
            (week == overview.week && !overview.isCurrentAt(DateTime.now())));
    return _RankedBoard(
      key: ValueKey(group.id),
      onRefresh: _refreshSchool,
      header: _SchoolHeader(group: group),
      entries: previousWeek ? const [] : school.top,
      me: previousWeek
          ? null
          : school.me ?? school.top.where((e) => e.isMe).firstOrNull,
      staleAt: !previousWeek && school.stale ? school.fetchedAt : null,
      empty: previousWeek
          ? unavailable
          : Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingXL),
              child: Text(
                appL10n.ratingSchoolEmpty,
                textAlign: TextAlign.center,
              ),
            ),
    );
  }
}

RatingEntry? _leagueMe(RatingCohort cohort) {
  bool ranked(RatingEntry row) =>
      row.rank > 0 &&
      row.score > 0 &&
      (cohort.total == 0 || row.rank <= cohort.total);
  final me = cohort.me;
  if (me != null && ranked(me)) return me;
  return cohort.top.where((row) => row.isMe && ranked(row)).firstOrNull;
}

// Keep the app accent, with a small local adjustment for 14–16 px labels.
// White on the raw dark-theme blue is only 3.4:1.
extension _RatingContrast on AppThemeColors {
  Color get ratingFill => Color.lerp(accent, black, isDark ? .2 : .08)!;
  Color get ratingInk => Color.lerp(accent, primaryText, isDark ? .16 : .10)!;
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
              child: Semantics(
                selected: i == selectedIndex,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: i == selectedIndex
                          ? colors.ratingFill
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
                              : colors.primaryText.withValues(alpha: .68),
                        ),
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

class _GuestView extends StatelessWidget {
  const _GuestView();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        clipBehavior: Clip.none,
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
              const Center(
                child: LeagueEmblem(tier: 1, size: 112, highQuality: true),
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
              const SizedBox(height: 8),
              Text(
                appL10n.ratingGuestHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: colors.primaryText.withValues(alpha: .68),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.ratingFill,
                ),
                onPressed: () => AuthModalSheet.show(context),
                child: Text(appL10n.ratingSignInAction),
              ),
            ],
          ),
        ),
      ).withScrollFade(underHeader: true),
    );
  }
}

/// Сводка отвечает только на вопрос «где я сейчас?». Все правила и
/// вознаграждения открываются одним нажатием на эту же карточку.
class _LeagueHeader extends StatelessWidget {
  const _LeagueHeader({
    required this.overview,
    required this.showStanding,
    required this.me,
    required this.onTap,
  });

  final RatingOverview overview;
  final bool showStanding;
  final RatingEntry? me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tier = overview.league.tier;
    final rank = me?.rank;
    final total = overview.cohort.total;
    final standing = showStanding && rank != null && rank <= total
        ? appL10n.ratingResultPlace(rank, total)
        : showStanding && overview.weekScore > 0
        ? appL10n.gamesWeeklyScore(overview.weekScore)
        : appL10n.ratingLeagueStepOfTotal(tier, RatingLeague.all.length);

    final action = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            appL10n.ratingLeaguesAction,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.ratingInk,
            ),
          ),
        ),
        Icon(Icons.chevron_right_rounded, size: 20, color: colors.ratingInk),
      ],
    );
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: const ValueKey('rating-leagues-card'),
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stackAction =
                constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(15) > 18;
            return Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  LeagueEmblem(
                    tier: tier,
                    size: stackAction ? 56 : 64,
                    highQuality: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LeagueStyle.localizedName(tier),
                          style: TextStyle(
                            fontSize: 20,
                            height: 1.18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.35,
                            color: colors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          standing,
                          style: TextStyle(
                            color: colors.primaryText.withValues(alpha: .68),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                        if (stackAction) ...[const SizedBox(height: 8), action],
                      ],
                    ),
                  ),
                  if (!stackAction) ...[const SizedBox(width: 8), action],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SchoolHeader extends StatelessWidget {
  const _SchoolHeader({required this.group});
  final RatingSchoolGroupMeta group;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.groups_rounded, size: 28, color: colors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name.isEmpty ? appL10n.ratingTabSchool : group.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (group.school.isNotEmpty)
                  Text(
                    group.school,
                    style: TextStyle(
                      color: colors.primaryText.withValues(alpha: .68),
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

class _RankedBoard extends StatefulWidget {
  const _RankedBoard({
    super.key,
    required this.header,
    required this.entries,
    required this.me,
    required this.empty,
    required this.onRefresh,
    this.overview,
    this.staleAt,
  });

  final Widget header;
  final List<RatingEntry> entries;
  final RatingEntry? me;
  final Widget empty;
  final Future<void> Function() onRefresh;
  final RatingOverview? overview;
  final DateTime? staleAt;

  @override
  State<_RankedBoard> createState() => _RankedBoardState();
}

class _RankedBoardState extends State<_RankedBoard> {
  final _viewport = GlobalKey();
  final _myRow = GlobalKey();
  AxisDirection? _direction;
  bool _checkScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleCheck();
  }

  @override
  void didUpdateWidget(covariant _RankedBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleCheck();
  }

  void _scheduleCheck() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (!mounted) return;
      final row = _myRow.currentContext?.findRenderObject() as RenderBox?;
      final viewport =
          _viewport.currentContext?.findRenderObject() as RenderBox?;
      AxisDirection? next;
      if (row != null && viewport != null && row.hasSize && viewport.hasSize) {
        final middle = row
            .localToGlobal(row.size.center(Offset.zero), ancestor: viewport)
            .dy;
        if (middle < 0) next = AxisDirection.up;
        if (middle > viewport.size.height) next = AxisDirection.down;
      }
      if (_direction != next) setState(() => _direction = next);
    });
  }

  void _jumpToMe() {
    final row = _myRow.currentContext;
    if (row == null) return;
    HapticFeedbackHelper.tap();
    unawaited(
      Scrollable.ensureVisible(
        row,
        alignment: .45,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final fmt = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final inTable = me != null && widget.entries.any((e) => e.rank == me.rank);
    final staleAt = widget.staleAt;
    final inset = MediaQuery.paddingOf(context).bottom;
    final direction = _direction;
    return Stack(
      key: _viewport,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            _scheduleCheck();
            return false;
          },
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (_) {
              _scheduleCheck();
              return false;
            },
            child: RefreshIndicator(
              onRefresh: widget.onRefresh,
              // One finite board keeps the first three in the same scrollable
              // as everyone else. Jumping to rank 1 also works from the end.
              child: SingleChildScrollView(
                clipBehavior: Clip.none,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  0,
                  AppDimensions.screenPadding,
                  inset + (inTable ? 88 : AppDimensions.spacingXL),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    widget.header,
                    if (staleAt != null) ...[
                      const SizedBox(height: AppDimensions.spacingM),
                      _StaleBanner(
                        fetchedAt: staleAt,
                        onReload: widget.onRefresh,
                      ),
                    ],
                    const SizedBox(height: AppDimensions.spacingM),
                    if (widget.entries.isNotEmpty)
                      _Leaderboard(
                        overview: widget.overview,
                        entries: widget.entries,
                        myRank: me?.rank,
                        myRowKey: _myRow,
                        fmt: fmt,
                      ),
                    // Partial responses sometimes include only a separate
                    // personal result. Show it as information, not a dead link.
                    if (me != null && !inTable) ...[
                      if (widget.entries.isNotEmpty)
                        const SizedBox(height: AppDimensions.spacingM),
                      _RatingRow(key: _myRow, entry: me, fmt: fmt, isMe: true),
                    ],
                    if (widget.entries.isEmpty && me == null) widget.empty,
                  ],
                ),
              ).withScrollFade(underHeader: true),
            ),
          ),
        ),
        if (me != null && inTable && direction != null)
          Positioned(
            bottom: inset + 12,
            left: AppDimensions.screenPadding,
            right: AppDimensions.screenPadding,
            child: Material(
              color: context.colors.ratingFill,
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              child: InkWell(
                key: const ValueKey('rating-floating-me'),
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                onTap: _jumpToMe,
                child: _RatingRow(
                  entry: me,
                  fmt: fmt,
                  isMe: true,
                  jumpDirection: direction,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Leaderboard extends StatelessWidget {
  const _Leaderboard({
    required this.overview,
    required this.entries,
    required this.myRank,
    required this.myRowKey,
    required this.fmt,
  });

  final RatingOverview? overview;
  final List<RatingEntry> entries;
  final int? myRank;
  final GlobalKey myRowKey;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final data = overview;
    final tier = data?.league.tier ?? 0;
    final size = data?.cohort.total ?? 0;
    final total = size < 0 ? 0 : size;
    // Only the live cohort defines the boundaries. In a small group the
    // cutoff may be *inside* the first three, or there may be no changes.
    final zones = data != null && !data.stale
        ? data.cohort.zones
        : const RatingZones();
    final promote = tier < RatingLeague.all.length && zones.promoteCount < total
        ? zones.promoteCount.clamp(0, total)
        : 0;
    final demote =
        data != null &&
            !data.league.safe &&
            tier > 1 &&
            zones.demoteCount < total
        ? zones.demoteCount.clamp(0, total - promote)
        : 0;
    final dropFrom = total - demote + 1;
    final end = data?.cohort.endsAt ?? data?.weekEndsAt;
    final left = end?.difference(DateTime.now());
    final headerStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: colors.primaryText.withValues(alpha: .65),
    );
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 4,
              spacing: 12,
              children: [
                Text(
                  left != null && left > Duration.zero
                      ? '${appL10n.ratingMetricTimeLeft}: ${_formatTimeLeft(left)}'
                      : appL10n.ratingMetricPlace,
                  style: headerStyle,
                ),
                Text(appL10n.ratingWeeklyPointsHeader, style: headerStyle),
              ],
            ),
          ),
          Divider(height: 1, thickness: .7, color: colors.divider),
          for (final entry in entries) ...[
            if (demote > 0 && entry.rank == dropFrom && entry.score > 0)
              _ZoneDivider(
                label: appL10n.ratingDemoteToLeague(
                  LeagueStyle.localizedName(tier - 1),
                ),
                first: dropFrom,
                last: total,
                promote: false,
              ),
            _RatingRow(
              key: entry.rank == myRank ? myRowKey : null,
              entry: entry,
              fmt: fmt,
              isMe: entry.rank == myRank,
            ),
            if (promote > 0 && entry.rank == promote && entry.score > 0)
              _ZoneDivider(
                label: appL10n.ratingPromoteToLeague(
                  LeagueStyle.localizedName(tier + 1),
                ),
                first: 1,
                last: promote,
                promote: true,
              ),
          ],
        ],
      ),
    );
  }
}

String _formatTimeLeft(Duration left) {
  final hours = ((left.inMicroseconds - 1) ~/ Duration.microsecondsPerHour) + 1;
  if (hours < 24) return appL10n.ratingEndsInHours(hours);
  if (hours % 24 == 0) return appL10n.ratingEndsInDays(hours ~/ 24);
  return appL10n.ratingEndsInDaysHours(hours ~/ 24, hours % 24);
}

class _ZoneDivider extends StatelessWidget {
  const _ZoneDivider({
    required this.label,
    required this.first,
    required this.last,
    required this.promote,
  });
  final String label;
  final int first;
  final int last;
  final bool promote;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = promote ? colors.green : colors.red;
    final ink = Color.lerp(
      tint,
      colors.primaryText,
      colors.isDark ? .18 : .37,
    )!;
    final style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: ink,
      height: 1.3,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ColoredBox(
        color: tint.withValues(alpha: .08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Icon(
                  promote
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 17,
                  color: ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(label, style: style),
                    Text(
                      first == last ? '#$first' : '$first–$last',
                      style: style,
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

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    super.key,
    required this.entry,
    required this.fmt,
    required this.isMe,
    this.jumpDirection,
  });

  final RatingEntry entry;
  final NumberFormat fmt;
  final bool isMe;
  final AxisDirection? jumpDirection;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pinned = jumpDirection != null;
    final ink = pinned ? colors.white : colors.primaryText;
    final medal = pinned || entry.score <= 0
        ? null
        : switch (entry.rank) {
            1 => colors.gold,
            2 => colors.secondaryText,
            3 => LeagueStyle.of(1).primary,
            _ => null,
          };
    final score = fmt.format(entry.score);
    final name = isMe ? appL10n.gameRatingYou : entry.name;
    final rank = entry.rank > 0 ? '${entry.rank}' : '—';
    final scoreStyle = TextStyle(
      color: ink,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${appL10n.ratingMetricPlace}: $rank, $name, ${appL10n.ratingWeeklyPointsHeader}: $score',
      child: ColoredBox(
        color: !pinned && isMe ? colors.accentSurface10 : Colors.transparent,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(15);
            final compact = scale > 20 || constraints.maxWidth < 275;
            final rankSize = compact ? 36.0 : 28.0;
            final nameText = Text(
              name,
              maxLines: compact && !pinned ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                height: 1.28,
                fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                color: ink,
              ),
            );
            final points = Text(score, style: scoreStyle, maxLines: 1);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: rankSize,
                    height: rankSize,
                    alignment: Alignment.center,
                    decoration: medal == null
                        ? null
                        : BoxDecoration(
                            color: medal.withValues(
                              alpha: colors.isDark ? .28 : .24,
                            ),
                            shape: BoxShape.circle,
                          ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        rank,
                        style: scoreStyle.copyWith(
                          color: medal != null
                              ? Color.lerp(
                                  medal,
                                  colors.primaryText,
                                  colors.isDark ? .32 : .60,
                                )
                              : !isMe
                              ? colors.primaryText.withValues(alpha: .65)
                              : ink,
                          fontWeight: medal != null
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (!compact) ...[
                    if (isMe && AuthService.instance.currentUser != null)
                      UserAvatar.profile(
                        AuthService.instance.currentUser!,
                        size: 34,
                      )
                    else
                      UserAvatar(url: entry.avatarUrl, size: 34),
                    const SizedBox(width: 10),
                  ],
                  if (compact)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          nameText,
                          FittedBox(fit: BoxFit.scaleDown, child: points),
                        ],
                      ),
                    )
                  else ...[
                    Expanded(child: nameText),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * .32,
                      ),
                      child: FittedBox(fit: BoxFit.scaleDown, child: points),
                    ),
                  ],
                  if (pinned) ...[
                    const SizedBox(width: 8),
                    Icon(
                      jumpDirection == AxisDirection.up
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: 18,
                      color: ink,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StartWeekCard extends StatelessWidget {
  const _StartWeekCard({
    required this.onOpenTickets,
    required this.onOpenGames,
  });

  final VoidCallback onOpenTickets;
  final VoidCallback onOpenGames;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(AppDimensions.spacingXL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            appL10n.ratingStartWeekTitle,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            appL10n.ratingCohortJoinHint,
            style: TextStyle(
              color: colors.primaryText.withValues(alpha: .7),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colors.ratingFill,
            ),
            key: const ValueKey('rating-start-tickets'),
            onPressed: onOpenTickets,
            child: Text(
              appL10n.ratingActionSolveTicket,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.ratingInk),
            key: const ValueKey('rating-start-games'),
            onPressed: onOpenGames,
            child: Text(appL10n.ratingActionPlay, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _LoadState extends StatelessWidget {
  const _LoadState({required this.loading, required this.onRetry});

  final bool loading;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: AppLoadingIndicator());
    return Center(
      child: SingleChildScrollView(
        clipBehavior: Clip.none,
        padding: const EdgeInsets.all(AppDimensions.spacingXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(appL10n.gameRatingUnavailable, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.ratingFill,
              ),
              onPressed: onRetry,
              child: Text(appL10n.gameRatingReload),
            ),
          ],
        ),
      ).withScrollFade(underHeader: true),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.fetchedAt, required this.onReload});

  final DateTime fetchedAt;
  final Future<void> Function() onReload;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final time = fetchedAt.toLocal();
    final now = DateTime.now();
    final today = DateUtils.isSameDay(time, now);
    final stamp = today
        ? DateFormat.Hm(appL10n.localeName).format(time)
        : DateFormat.MMMd(appL10n.localeName).add_Hm().format(time);
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: onReload,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(appL10n.gameRatingStaleAt(stamp)),
              Text(
                appL10n.gameRatingReload,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colors.ratingInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
