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
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_screen.dart';
import 'package:pdd_app/presentation/screens/tickets/tickets_screen.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/result_share.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';
import 'package:share_plus/share_plus.dart';

/// Экран рейтинга: единая лестница из 6 недельных лиг с пьедесталом Топ-3,
/// списком группы и плавающей плашкой игрока. Вкладка «Моя группа» появляется
/// только у учеников автошколы.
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
    if (_loadingSchool) return;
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
    final rank =
        overview.cohort.me?.rank ??
        overview.cohort.top.where((e) => e.isMe).firstOrNull?.rank;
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

  void _showLeaguesSheet(RatingOverview overview) {
    HapticFeedbackHelper.tap();
    final colors = AppColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LeaguesSheet(overview: overview),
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
                    AppDimensions.spacingM,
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
                      if (user != null && overview != null)
                        Tooltip(
                          message: appL10n.share,
                          child: AppChromeIconButton(
                            key: const ValueKey('rating-share-button'),
                            icon: Icons.ios_share_rounded,
                            onTap: () => unawaited(_shareRating(overview)),
                          ),
                        )
                      else
                        const SizedBox(width: 40, height: 40),
                    ],
                  ),
                ),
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
                        controller: tabController,
                        children: [
                          _LeagueBoardView(
                            overview: overview,
                            loading: _loadingOverview,
                            onRefresh: _refreshOverview,
                            onShowLeagues: () {
                              if (overview != null) _showLeaguesSheet(overview);
                            },
                            onOpenTickets: _openTickets,
                            onOpenGames: _openGames,
                          ),
                          _SchoolBoardView(
                            board: schoolBoard,
                            loading: _loadingSchool,
                            onRefresh: _refreshSchool,
                          ),
                        ],
                      )
                    : _LeagueBoardView(
                        overview: overview,
                        loading: _loadingOverview,
                        onRefresh: _refreshOverview,
                        onShowLeagues: () {
                          if (overview != null) _showLeaguesSheet(overview);
                        },
                        onOpenTickets: _openTickets,
                        onOpenGames: _openGames,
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
              const SizedBox(height: 8),
              Text(
                appL10n.ratingGuestHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: colors.secondaryText,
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

class _LeagueBoardView extends StatefulWidget {
  const _LeagueBoardView({
    required this.overview,
    required this.loading,
    required this.onRefresh,
    required this.onShowLeagues,
    required this.onOpenTickets,
    required this.onOpenGames,
  });

  final RatingOverview? overview;
  final bool loading;
  final Future<void> Function() onRefresh;
  final VoidCallback onShowLeagues;
  final VoidCallback onOpenTickets;
  final VoidCallback onOpenGames;

  @override
  State<_LeagueBoardView> createState() => _LeagueBoardViewState();
}

class _LeagueBoardViewState extends State<_LeagueBoardView> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey _myRowKey = GlobalKey();
  bool _showFloatingMe = false;
  bool _visibilityCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scheduleVisibilityCheck);
    _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(covariant _LeagueBoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overview != widget.overview) {
      _scheduleVisibilityCheck();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scheduleVisibilityCheck);
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleVisibilityCheck() {
    if (_visibilityCheckScheduled) return;
    _visibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityCheckScheduled = false;
      if (mounted) _updateFloatingMeVisibility();
    });
  }

  void _updateFloatingMeVisibility() {
    final cohort = widget.overview?.cohort;
    final me = _resolveMe(cohort?.top ?? const [], cohort?.me);
    if (me == null) {
      _setFloatingVisible(false);
      return;
    }
    final inList = cohort?.top.any((e) => e.isMe) == true;
    if (!inList) {
      _setFloatingVisible(true);
      return;
    }
    final rowCtx = _myRowKey.currentContext;
    final vpCtx = _viewportKey.currentContext;
    if (rowCtx == null || vpCtx == null) {
      _setFloatingVisible(true);
      return;
    }
    final rowBox = rowCtx.findRenderObject() as RenderBox?;
    final vpBox = vpCtx.findRenderObject() as RenderBox?;
    if (rowBox == null || vpBox == null || !rowBox.hasSize || !vpBox.hasSize) {
      return;
    }
    final topInVp = rowBox.localToGlobal(Offset.zero, ancestor: vpBox).dy;
    final bottomInVp = topInVp + rowBox.size.height;
    final safeBottom = vpBox.size.height - 76;
    final visible = bottomInVp > 24 && topInVp < safeBottom;
    _setFloatingVisible(!visible);
  }

  void _setFloatingVisible(bool next) {
    if (_showFloatingMe == next || !mounted) return;
    setState(() => _showFloatingMe = next);
  }

  Future<void> _scrollToMe() async {
    HapticFeedbackHelper.tap();
    final ctx = _myRowKey.currentContext;
    if (ctx == null) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await Scrollable.ensureVisible(
      ctx,
      alignment: 0.45,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    _scheduleVisibilityCheck();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.overview;
    if (data == null && widget.loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (data == null) {
      return _EmptyStateCard(
        icon: Icons.wifi_off_rounded,
        message: appL10n.gameRatingUnavailable,
        actionLabel: appL10n.gameRatingReload,
        onAction: widget.onRefresh,
      );
    }

    final locale = Localizations.localeOf(context).toLanguageTag();
    final fmt = NumberFormat.decimalPattern(locale);
    final cohort = data.cohort;
    final tier = data.league.tier;
    final me = _resolveMe(cohort.top, cohort.me);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    final promoteCount = tier < RatingLeague.all.length
        ? cohort.zones.promoteCount.clamp(0, cohort.top.length)
        : 0;
    final demoteCount = tier > 1 ? cohort.zones.demoteCount : 0;
    final demoteStart = demoteCount > 0 && cohort.total > demoteCount
        ? (cohort.total - demoteCount).clamp(promoteCount, cohort.top.length)
        : cohort.top.length;

    // Показываем пьедестал, когда в таблице минимум 3 участника и линия
    // повышения не проходит внутри Топ-3 (в полных когортах порог >= 3).
    final showPodium =
        cohort.top.length >= 3 &&
        !largeText &&
        (promoteCount == 0 || promoteCount >= 3);
    final listEntries = showPodium ? cohort.top.sublist(3) : cohort.top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      key: _viewportKey,
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: ListView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              0,
              AppDimensions.screenPadding,
              (me != null ? 92.0 : AppDimensions.spacingXL) + bottomInset,
            ),
            children: [
              _LeagueBannerCard(overview: data, onTap: widget.onShowLeagues),
              if (data.stale && data.fetchedAt != null) ...[
                const SizedBox(height: AppDimensions.spacingM),
                _StaleBanner(
                  fetchedAt: data.fetchedAt!,
                  onReload: widget.onRefresh,
                ),
              ],
              const SizedBox(height: AppDimensions.spacingM),
              if (cohort.isEmpty)
                _StartWeekCard(
                  tier: tier,
                  onOpenTickets: widget.onOpenTickets,
                  onOpenGames: widget.onOpenGames,
                )
              else ...[
                if (showPodium) ...[
                  _RatingPodium(
                    entries: cohort.top.take(3).toList(),
                    fmt: fmt,
                    myRowKey: _myRowKey,
                  ),
                  if (listEntries.isNotEmpty)
                    const SizedBox(height: AppDimensions.spacingM),
                ],
                if (listEntries.isNotEmpty)
                  _LeaderboardCard(
                    entries: listEntries,
                    fmt: fmt,
                    myRowKey: _myRowKey,
                    promoteCount: promoteCount,
                    demoteStart: demoteStart,
                    promoteLabel: tier < RatingLeague.all.length
                        ? appL10n.ratingPromoteToLeague(
                            LeagueStyle.localizedName(tier + 1),
                          )
                        : null,
                    demoteLabel: tier > 1
                        ? appL10n.ratingDemoteToLeague(
                            LeagueStyle.localizedName(tier - 1),
                          )
                        : null,
                    podiumOffset: showPodium ? 3 : 0,
                  ),
              ],
            ],
          ),
        ),
        if (me != null)
          _FloatingMePill(
            entry: me,
            fmt: fmt,
            visible: _showFloatingMe,
            onTap: _scrollToMe,
          ),
      ],
    );
  }
}

class _SchoolBoardView extends StatefulWidget {
  const _SchoolBoardView({
    required this.board,
    required this.loading,
    required this.onRefresh,
  });

  final RatingSchoolBoard? board;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  State<_SchoolBoardView> createState() => _SchoolBoardViewState();
}

class _SchoolBoardViewState extends State<_SchoolBoardView> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey _myRowKey = GlobalKey();
  bool _showFloatingMe = false;
  bool _visibilityCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scheduleVisibilityCheck);
    _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(covariant _SchoolBoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.board != widget.board) {
      _scheduleVisibilityCheck();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scheduleVisibilityCheck);
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleVisibilityCheck() {
    if (_visibilityCheckScheduled) return;
    _visibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityCheckScheduled = false;
      if (mounted) _updateFloatingMeVisibility();
    });
  }

  void _updateFloatingMeVisibility() {
    final board = widget.board;
    final me = _resolveMe(board?.top ?? const [], board?.me);
    if (me == null) {
      _setFloatingVisible(false);
      return;
    }
    final inList = board?.top.any((e) => e.isMe) == true;
    if (!inList) {
      _setFloatingVisible(true);
      return;
    }
    final rowCtx = _myRowKey.currentContext;
    final vpCtx = _viewportKey.currentContext;
    if (rowCtx == null || vpCtx == null) {
      _setFloatingVisible(true);
      return;
    }
    final rowBox = rowCtx.findRenderObject() as RenderBox?;
    final vpBox = vpCtx.findRenderObject() as RenderBox?;
    if (rowBox == null || vpBox == null || !rowBox.hasSize || !vpBox.hasSize) {
      return;
    }
    final topInVp = rowBox.localToGlobal(Offset.zero, ancestor: vpBox).dy;
    final bottomInVp = topInVp + rowBox.size.height;
    final safeBottom = vpBox.size.height - 76;
    final visible = bottomInVp > 24 && topInVp < safeBottom;
    _setFloatingVisible(!visible);
  }

  void _setFloatingVisible(bool next) {
    if (_showFloatingMe == next || !mounted) return;
    setState(() => _showFloatingMe = next);
  }

  Future<void> _scrollToMe() async {
    HapticFeedbackHelper.tap();
    final ctx = _myRowKey.currentContext;
    if (ctx == null) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await Scrollable.ensureVisible(
      ctx,
      alignment: 0.45,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    _scheduleVisibilityCheck();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final board = widget.board;
    if (board == null && widget.loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (board == null) {
      return _EmptyStateCard(
        icon: Icons.wifi_off_rounded,
        message: appL10n.gameRatingUnavailable,
        actionLabel: appL10n.gameRatingReload,
        onAction: widget.onRefresh,
      );
    }

    final locale = Localizations.localeOf(context).toLanguageTag();
    final fmt = NumberFormat.decimalPattern(locale);
    final group = board.group;
    final me = _resolveMe(board.top, board.me);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    final showPodium = board.top.length >= 3 && !largeText;
    final listEntries = showPodium ? board.top.sublist(3) : board.top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      key: _viewportKey,
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: ListView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              0,
              AppDimensions.screenPadding,
              (me != null ? 92.0 : AppDimensions.spacingXL) + bottomInset,
            ),
            children: [
              if (group != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.accentSurface10,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.groups_rounded,
                          size: 22,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (group.school.isNotEmpty)
                              Text(
                                group.school,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.secondaryText,
                                ),
                              ),
                            Text(
                              group.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: colors.primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.searchFieldFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          appL10n.ratingModeWeek,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: colors.secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingM),
              ],
              if (board.top.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    appL10n.ratingSchoolEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.secondaryText, fontSize: 14),
                  ),
                )
              else ...[
                if (showPodium) ...[
                  _RatingPodium(
                    entries: board.top.take(3).toList(),
                    fmt: fmt,
                    myRowKey: _myRowKey,
                  ),
                  if (listEntries.isNotEmpty)
                    const SizedBox(height: AppDimensions.spacingM),
                ],
                if (listEntries.isNotEmpty)
                  _LeaderboardCard(
                    entries: listEntries,
                    fmt: fmt,
                    myRowKey: _myRowKey,
                    podiumOffset: showPodium ? 3 : 0,
                  ),
              ],
            ],
          ),
        ),
        if (me != null)
          _FloatingMePill(
            entry: me,
            fmt: fmt,
            visible: _showFloatingMe,
            onTap: _scrollToMe,
          ),
      ],
    );
  }
}

/// Компактная карточка текущей лиги вверху экрана (без повторения счёта и места).
/// Тап открывает лист всех 6 лиг и наград в 1 клик.
class _LeagueBannerCard extends StatelessWidget {
  const _LeagueBannerCard({required this.overview, required this.onTap});

  final RatingOverview overview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tier = overview.league.tier;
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
    final meta = countdown != null
        ? appL10n.ratingLeagueBannerMeta(
            tier,
            RatingLeague.all.length,
            countdown,
          )
        : appL10n.ratingLeagueOfTotal(tier, RatingLeague.all.length);

    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: const ValueKey('rating-leagues-card'),
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              LeagueEmblem(tier: tier, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      LeagueStyle.localizedName(tier),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: colors.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.searchFieldFill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      appL10n.ratingLeaguesAction,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: colors.secondaryText,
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

/// Пьедестал Топ-3: 2-е слева (белая карточка), 1-е в центре выше (золотая с
/// векторной короной), 3-е справа (белая карточка).
class _RatingPodium extends StatelessWidget {
  const _RatingPodium({
    required this.entries,
    required this.fmt,
    required this.myRowKey,
  });

  final List<RatingEntry> entries;
  final NumberFormat fmt;
  final GlobalKey myRowKey;

  @override
  Widget build(BuildContext context) {
    final order = [entries[1], entries[0], entries[2]];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < order.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _PodiumCard(
              key: order[i].isMe ? myRowKey : null,
              entry: order[i],
              isFirst: i == 1,
              fmt: fmt,
            ),
          ),
        ],
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    super.key,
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
    final bgColor = isFirst ? colors.gold : colors.cardBackground;
    final textColor = isFirst ? AppColors.white : colors.primaryText;

    return Container(
      constraints: BoxConstraints(minHeight: isFirst ? 178 : 158),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: !isFirst && entry.isMe
            ? Border.all(color: colors.accent, width: 2)
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          if (isFirst)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 92,
              child: CustomPaint(painter: _FirstPlaceCrownPainter()),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              isFirst ? 20 : 16,
              8,
              isFirst ? 16 : 14,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                UserAvatar(url: entry.avatarUrl, size: isFirst ? 56 : 48),
                const SizedBox(height: 10),
                SizedBox(
                  height: 34,
                  child: Center(
                    child: Text(
                      entry.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    fmt.format(entry.score),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: isFirst ? 16 : 15,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (entry.isMe) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isFirst
                          ? AppColors.white.withValues(alpha: 0.24)
                          : colors.accentSurface10,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      appL10n.gameRatingYou,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isFirst ? AppColors.white : colors.accent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Тонкий линейный декор (лента и корона) на карточке 1-го места — визуально
/// выделяет лидера без лишних надписей.
class _FirstPlaceCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Левая мягкая волна за аватаром.
    final leftRibbon = Path()
      ..moveTo(-4, h * 0.68)
      ..cubicTo(w * 0.10, h * 0.52, w * 0.18, h * 0.72, w * 0.30, h * 0.58);
    canvas.drawPath(leftRibbon, paint);

    // Правая короткая линия к краю карточки.
    final rightRibbon = Path()
      ..moveTo(w * 0.74, h * 0.48)
      ..quadraticBezierTo(w * 0.88, h * 0.42, w + 4, h * 0.34);
    canvas.drawPath(rightRibbon, paint);

    // Аккуратная корона справа сверху от аватара.
    final crown = Path()
      ..moveTo(w * 0.72, h * 0.20)
      ..lineTo(w * 0.78, h * 0.32)
      ..lineTo(w * 0.88, h * 0.21)
      ..lineTo(w * 0.87, h * 0.39)
      ..lineTo(w * 0.71, h * 0.40)
      ..close();
    canvas.drawPath(crown, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LeaderboardCard extends StatelessWidget {
  const _LeaderboardCard({
    required this.entries,
    required this.fmt,
    required this.myRowKey,
    this.promoteCount = 0,
    this.demoteStart = 999,
    this.promoteLabel,
    this.demoteLabel,
    this.podiumOffset = 0,
  });

  final List<RatingEntry> entries;
  final NumberFormat fmt;
  final GlobalKey myRowKey;
  final int promoteCount;
  final int demoteStart;
  final String? promoteLabel;
  final String? demoteLabel;
  final int podiumOffset;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final totalDisplayed = podiumOffset + entries.length;
    final children = <Widget>[];

    if (promoteLabel != null &&
        promoteCount > 0 &&
        promoteCount == podiumOffset) {
      children.add(
        _ZoneThresholdRow(
          label: promoteLabel!,
          color: colors.green,
          icon: Icons.arrow_upward_rounded,
        ),
      );
    }

    for (var i = 0; i < entries.length; i++) {
      final globalIndex = podiumOffset + i;
      if (promoteLabel != null &&
          promoteCount > podiumOffset &&
          globalIndex == promoteCount &&
          promoteCount < totalDisplayed) {
        children.add(
          _ZoneThresholdRow(
            label: promoteLabel!,
            color: colors.green,
            icon: Icons.arrow_upward_rounded,
          ),
        );
      }
      if (demoteLabel != null &&
          globalIndex == demoteStart &&
          demoteStart < totalDisplayed) {
        children.add(
          _ZoneThresholdRow(
            label: demoteLabel!,
            color: colors.red,
            icon: Icons.arrow_downward_rounded,
          ),
        );
      }

      final entry = entries[i];
      final Color? rankColorOverride = globalIndex < promoteCount
          ? colors.green
          : globalIndex >= demoteStart
          ? colors.red
          : null;

      children.add(
        _RatingRow(
          key: entry.isMe ? myRowKey : null,
          entry: entry,
          fmt: fmt,
          rankColorOverride: rankColorOverride,
        ),
      );
    }

    if (promoteLabel != null &&
        promoteCount >= totalDisplayed &&
        promoteCount > 0) {
      children.add(
        _ZoneThresholdRow(
          label: promoteLabel!,
          color: colors.green,
          icon: Icons.arrow_upward_rounded,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    super.key,
    required this.entry,
    required this.fmt,
    this.rankColorOverride,
  });

  final RatingEntry entry;
  final NumberFormat fmt;
  final Color? rankColorOverride;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rankColor = entry.isMe
        ? colors.accent
        : (rankColorOverride ?? colors.secondaryText);

    return Container(
      color: entry.isMe ? colors.accentSurface10 : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              entry.rank > 0 ? '${entry.rank}' : '—',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: rankColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          UserAvatar(url: entry.avatarUrl, size: 38),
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
          const SizedBox(width: 10),
          Text(
            fmt.format(entry.score),
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.primaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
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
    final lineColor = color.withValues(alpha: 0.28);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: lineColor)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: Container(height: 1, color: lineColor)),
        ],
      ),
    );
  }
}

/// Плавающая фирменная синяя плашка игрока: появляется, только когда его
/// строка скрыта за границами экрана, и плавно прокручивает к нему по тапу.
class _FloatingMePill extends StatelessWidget {
  const _FloatingMePill({
    required this.entry,
    required this.fmt,
    required this.visible,
    required this.onTap,
  });

  final RatingEntry entry;
  final NumberFormat fmt;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 0.35),
          duration: duration,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: duration,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 8, 14, 12 + bottomInset),
              child: Material(
                key: const ValueKey('rating-floating-me'),
                color: colors.accent,
                borderRadius: BorderRadius.circular(28),
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 30,
                          child: Text(
                            entry.rank > 0 ? '${entry.rank}' : '—',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        UserAvatar(url: entry.avatarUrl, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          fmt.format(entry.score),
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Экран при 0 очках на этой неделе: вместо тупиковой заглушки — сразу два
/// действия в 1 клик (билеты или игры).
class _StartWeekCard extends StatelessWidget {
  const _StartWeekCard({
    required this.tier,
    required this.onOpenTickets,
    required this.onOpenGames,
  });

  final int tier;
  final VoidCallback onOpenTickets;
  final VoidCallback onOpenGames;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    final ticketBtn = ElevatedButton(
      key: const ValueKey('rating-start-tickets'),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: onOpenTickets,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          appL10n.ratingActionSolveTicket,
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      ),
    );
    final gamesBtn = Material(
      key: const ValueKey('rating-start-games'),
      color: colors.searchFieldFill,
      borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        onTap: onOpenGames,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              appL10n.ratingActionPlay,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LeagueEmblem(tier: tier, size: 56),
          const SizedBox(height: 16),
          Text(
            appL10n.ratingStartWeekTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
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
          const SizedBox(height: 20),
          if (largeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [ticketBtn, const SizedBox(height: 10), gamesBtn],
            )
          else
            Row(
              children: [
                Expanded(child: ticketBtn),
                const SizedBox(width: 10),
                Expanded(child: gamesBtn),
              ],
            ),
        ],
      ),
    );
  }
}

/// Лист всех 6 лиг (сверху вниз — к вершине) и покрасок Гаража за лиги 4–6.
class _LeaguesSheet extends StatelessWidget {
  const _LeaguesSheet({required this.overview});

  final RatingOverview overview;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currentTier = overview.league.tier;
    final peakLeague = overview.peakLeague;
    final unlocked = overview.unlockedPaints.toSet();
    final tiers = RatingLeague.all.reversed.toList(growable: false);

    return SafeArea(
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
              appL10n.ratingLeaguesSheetTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < tiers.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _LeagueLadderRow(
                league: tiers[i],
                isCurrent: tiers[i].tier == currentTier,
                isReached: tiers[i].tier <= peakLeague,
                paintId: GameGarageService.paintForLeagueTier(tiers[i].tier),
                paintUnlocked: _isPaintUnlocked(
                  tiers[i].tier,
                  peakLeague,
                  unlocked,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              appL10n.ratingLeaguesResetNote,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }

  bool _isPaintUnlocked(int tier, int peakLeague, Set<String> unlocked) {
    final paint = GameGarageService.paintForLeagueTier(tier);
    if (paint == null) return false;
    return peakLeague >= tier || unlocked.contains(paint);
  }
}

class _LeagueLadderRow extends StatelessWidget {
  const _LeagueLadderRow({
    required this.league,
    required this.isCurrent,
    required this.isReached,
    this.paintId,
    this.paintUnlocked = false,
  });

  final RatingLeague league;
  final bool isCurrent;
  final bool isReached;
  final String? paintId;
  final bool paintUnlocked;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final paintColor = paintId == null
        ? null
        : Color(
            GameGarageService.ratingPaintHex[paintId] ?? colors.gold.toARGB32(),
          );
    final Widget? paintPill = paintId != null && paintColor != null
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: paintColor,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _capitalizeLabel(gamePaintName(paintId!)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                ),
                if (paintUnlocked) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.check_rounded, size: 14, color: colors.green),
                ],
              ],
            ),
          )
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isCurrent ? colors.accentSurface10 : colors.searchFieldFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Opacity(
                opacity: isReached ? 1.0 : 0.45,
                child: LeagueEmblem(tier: league.tier, size: 36),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            LeagueStyle.localizedName(league.tier),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colors.primaryText,
                            ),
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              appL10n.ratingLeagueCurrentBadge,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      appL10n.ratingLeagueStep(league.tier),
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              if (!largeText && paintPill != null) ...[
                const SizedBox(width: 8),
                Flexible(flex: 0, child: paintPill),
              ] else if (paintPill == null && isReached && !isCurrent) ...[
                const SizedBox(width: 8),
                Icon(Icons.check_rounded, size: 18, color: colors.green),
              ],
            ],
          ),
          if (largeText && paintPill != null) ...[
            const SizedBox(height: 8),
            Padding(padding: const EdgeInsets.only(left: 48), child: paintPill),
          ],
        ],
      ),
    );
  }
}

String _capitalizeLabel(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}

RatingEntry? _resolveMe(List<RatingEntry> top, RatingEntry? me) {
  if (me != null) return me;
  return top.where((e) => e.isMe).firstOrNull;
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
