import 'package:pdd_app/presentation/screens/settings/settings_screen.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/presentation/screens/home/desktop_study_dashboard.dart';
import 'package:pdd_app/presentation/widgets/notifications_bell_button.dart';
import 'package:pdd_app/presentation/widgets/app_navigation_shell.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';

import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_app/core/config/store_config.dart';
import 'package:pdd_app/data/services/store_review_link.dart';
import 'package:pdd_app/presentation/screens/training/marathon_entry.dart';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdd_app/presentation/widgets/notification_prompt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/navigation/route_observer.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/notification_inbox_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/rating_service.dart';
import 'package:pdd_app/data/services/app_update_service.dart';
import 'package:pdd_app/presentation/screens/rating/rating_results_sheet.dart';
import 'package:pdd_app/presentation/screens/rating/rating_screen.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_tab_header.dart';
import 'package:pdd_app/presentation/widgets/app_update_dialog.dart';
import 'package:pdd_app/data/services/remote_notifications_service.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/data/services/notification_service.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/exam/exam_screen.dart';
import 'package:pdd_app/presentation/screens/favorites/favorites_screen.dart';
import 'package:pdd_app/presentation/screens/mistakes/mistakes_screen.dart';
import 'package:pdd_app/presentation/screens/feed/feed_screen.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_screen.dart';
import 'package:pdd_app/presentation/screens/profile/profile_screen.dart';
import 'package:pdd_app/presentation/screens/statistics/statistics_screen.dart';
import 'package:pdd_app/presentation/screens/tickets/tickets_screen.dart';
import 'package:pdd_app/presentation/screens/topics/topics_screen.dart';
import 'package:pdd_app/presentation/widgets/app_notice_widgets.dart';
import 'package:pdd_app/presentation/widgets/premium_celebration_screen.dart';
import 'package:pdd_app/presentation/widgets/premium_paywall_sheet.dart';
import 'package:pdd_app/presentation/widgets/web_payment_return.dart';
import 'package:pdd_app/presentation/widgets/pending_payment_recovery.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdd_app/presentation/widgets/sign_in_required_view.dart';
import 'package:pdd_app/presentation/widgets/continue_session_card.dart';
import 'package:pdd_app/presentation/widgets/exam_hero_card.dart';
import 'package:pdd_app/presentation/widgets/home_card_badge.dart';
import 'package:pdd_app/presentation/widgets/progress_panel_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final int initialIndex;
  const HomeScreen({super.key, this.initialIndex = 0});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

const _notificationPromptKey = 'notification_prompt_shown';

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver, RouteAware {
  late int _currentIndex;
  StreamSubscription<DateTime?>? _premiumGrantSub;
  Timer? _grantPoll;
  bool _noticeOpen = false;
  bool _updateChecking = false;
  bool _updateCheckQueued = false;
  bool _routeSubscribed = false;
  StreamSubscription<void>? _updateSub;
  StreamSubscription<NoticeTap>? _tapSub;
  int _lastAwardSeq = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _lastAwardSeq = RatingService.instance.recentAward.value?.seq ?? 0;
    RatingService.instance.addListener(_onRatingChanged);
    RatingService.instance.recentAward.addListener(_onRecentAward);
    _updateSub = ref.read(appUpdateServiceProvider).changes.listen((_) {
      if (_updateChecking || _noticeOpen) {
        _updateCheckQueued = true;
      } else {
        unawaited(_checkNotices());
      }
    });
    _subscribePremiumGrant();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkNotices());
      unawaited(_checkPendingPayment());
      // Веб: возврат с формы оплаты (?pay=done&order=…).
      if (mounted) unawaited(handleWebPaymentReturn(context));
    });
    WidgetsBinding.instance.addObserver(this);
    _tapSub = RemoteNotificationsService.instance.taps.listen(
      (tap) => unawaited(_runNoticeTap(tap)),
    );
    // A Premium granted from the admin panel shows up while the app is open
    // (a read-only check, no write on the server).
    _grantPoll = Timer.periodic(const Duration(minutes: 5), (_) {
      unawaited(PremiumService.instance.refreshDailyLimits());
      unawaited(PremiumService.instance.checkForGrant());
      unawaited(_checkNotices());
      unawaited(_checkPendingPayment());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(PremiumService.instance.checkForGrant());
      unawaited(RatingService.instance.fetchOverview());
      unawaited(_checkNotices());
      unawaited(_checkPendingPayment());
    }
  }

  /// Android: оплата СБП, которую человек начал в браузере. Когда он вернулся
  /// в приложение, сервер перепроверяет заказ у Platega и начисляет срок.
  Future<void> _checkPendingPayment() =>
      PendingPaymentRecovery.instance.recover(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!_routeSubscribed && route is PageRoute) {
      appRouteObserver.subscribe(this, route);
      _routeSubscribed = true;
    }
  }

  @override
  void didPopNext() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_checkNotices());
    });
  }

  bool get _canShowNotice {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return mounted &&
        !_noticeOpen &&
        _currentIndex == 0 &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        ModalRoute.of(context)?.isCurrent == true &&
        !PremiumService.instance.hasPendingGrant;
  }

  Future<bool> _checkUpdate() async {
    if (_updateChecking) return false;
    _updateChecking = true;
    var ownsModal = false;
    try {
      final service = ref.read(appUpdateServiceProvider);
      final offer = await service.check();
      if (offer == null ||
          !_canShowNotice ||
          !await service.shouldShow(offer) ||
          !_canShowNotice ||
          !mounted) {
        return false;
      }
      _noticeOpen = true;
      ownsModal = true;
      // Show synchronously after checking route/lifecycle. Record presentation,
      // including swipe/back dismissal, without delaying the dialog on disk I/O.
      final result = AppUpdateDialog.show(context, offer);
      unawaited(service.markShown(offer));
      final accepted = await result;
      if (accepted && mounted) {
        final opened = await service.update(offer);
        if (!opened && mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(appL10n.appUpdateOpenFailed)));
        }
      }
      return true;
    } catch (_) {
      return false; // Update checks must not prevent offline training.
    } finally {
      if (ownsModal) _noticeOpen = false;
      _updateChecking = false;
      _retryQueuedUpdate();
    }
  }

  void _retryQueuedUpdate() {
    if (!mounted || _noticeOpen || _updateChecking || !_updateCheckQueued) {
      return;
    }
    _updateCheckQueued = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_checkNotices());
    });
  }

  Future<void> _checkNotices() async {
    if (!mounted || _updateChecking || _noticeOpen) return;
    final service = RemoteNotificationsService.instance;
    final launchTap = service.takePendingTap();
    if (launchTap != null) {
      await _runNoticeTap(launchTap);
      return;
    }
    if (await _checkUpdate()) return;
    await service.refresh();
    final pending = service.takePendingTap();
    if (pending != null && mounted) {
      await _runNoticeTap(pending);
      return;
    }
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!mounted ||
        _noticeOpen ||
        _currentIndex != 0 ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        ModalRoute.of(context)?.isCurrent != true ||
        PremiumService.instance.hasPendingGrant) {
      return;
    }
    if (await _askNotificationsOnce() || !mounted || _noticeOpen) return;
    if (await _checkPendingRatingResults() || !mounted || _noticeOpen) return;
    _noticeOpen = true;
    try {
      final notice = await service.takeNextNotice();
      if (notice == null ||
          !mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          _currentIndex != 0) {
        return;
      }
      unawaited(service.recordNoticeEvent(notice.id, 'view'));
      final accepted = await AppNoticeDialog.show(context, notice);
      final tap = notice.tap;
      if (accepted && tap != null && mounted) {
        unawaited(service.recordNoticeEvent(notice.id, 'click'));
        await _runNoticeTap(tap);
      }
    } finally {
      _noticeOpen = false;
      _retryQueuedUpdate();
    }
  }

  /// Asks once for notifications. iOS: our own sheet first, the system dialog
  /// only after an explicit "enable" (App Store 4.5.4). Android: the system
  /// dialog directly. Returns true when the sheet was shown.
  Future<bool> _askNotificationsOnce() async {
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_notificationPromptKey) == true || !mounted) return false;
    await prefs.setBool(_notificationPromptKey, true);
    if (!mounted) return false;
    final settings = ref.read(appSettingsProvider.notifier);
    // Android: the system dialog is consent enough; allowing it enables news.
    if (defaultTargetPlatform == TargetPlatform.android) {
      if (await StreakNotifier.instance.requestAndroidPermission()) {
        await settings.setNotificationsEnabled(true);
        await settings.setPushMessagesEnabled(true);
      }
      return false;
    }
    _noticeOpen = true;
    try {
      if (!await NotificationPromptSheet.show(context)) return true;
      await settings.setNotificationsEnabled(true);
      await settings.setPushMessagesEnabled(true);
    } finally {
      _noticeOpen = false;
    }
    return true;
  }

  int _noticeSequence = 0;

  /// Executes the action attached to a popup / banner / push.
  Future<void> _runNoticeTap(NoticeTap tap) async {
    if (!mounted) return;
    final sequence = ++_noticeSequence;
    bool tab(int index) {
      // Never bypass the exam/training exit handler. Wait until the user
      // leaves the protected route and its progress has been saved.
      Route<dynamic>? blocked;
      Navigator.of(context).popUntil((route) {
        if (route.isFirst) return true;
        if (route.popDisposition != RoutePopDisposition.doNotPop &&
            route is! PopupRoute) {
          return false;
        }
        blocked = route;
        return true;
      });
      final active = blocked;
      if (active != null) {
        final revision = AuthService.instance.accountRevision;
        unawaited(
          active.popped.then((_) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted &&
                  sequence == _noticeSequence &&
                  revision == AuthService.instance.accountRevision) {
                unawaited(_runNoticeTap(tap));
              }
            });
          }),
        );
        return false;
      }
      setState(() => _currentIndex = index);
      return true;
    }

    switch (tap.action) {
      case NoticeAction.none:
        return;
      case NoticeAction.url:
        try {
          await launchUrl(
            Uri.parse(tap.url),
            mode: LaunchMode.externalApplication,
          );
        } catch (_) {
          /* ignore unlaunchable external links */
        }
      case NoticeAction.game:
        tab(1);
      case NoticeAction.feed:
        tab(2);
      case NoticeAction.settings:
        if (!tab(3)) return;
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
        );
      case NoticeAction.premium:
        await PremiumPaywallSheet.show(context, source: 'notice_banner');
      case NoticeAction.support:
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SupportChatScreen()),
        );
      case NoticeAction.tickets || NoticeAction.topics:
        if (!tab(0)) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => tap.action == NoticeAction.tickets
                ? const TicketsScreen()
                : const TopicsScreen(),
          ),
        );
    }
  }

  void _subscribePremiumGrant() {
    _premiumGrantSub = PremiumService.instance.onPremiumGrantedStream.listen((
      expiresAt,
    ) {
      if (!mounted || !PremiumService.instance.hasPendingGrant) return;
      _showPremiumGrantedDialog(expiresAt);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (PremiumService.instance.hasPendingGrant) {
        final pendingExp =
            PremiumService.instance.pendingGrantNotificationExpiresAt;
        PremiumService.instance.consumePendingGrantNotification();
        _showPremiumGrantedDialog(pendingExp);
      }
    });
  }

  void _showPremiumGrantedDialog(DateTime? expiresAt) {
    PremiumService.instance.consumePendingGrantNotification();
    PremiumCelebrationScreen.show(
      context,
      reason: PremiumCelebrationReason.granted,
      expiresAt: expiresAt,
      message: PremiumService.instance.grantMessage,
    );
  }

  void _onRatingChanged() {
    if (!mounted) return;
    if (RatingService.instance.overview?.pendingResults.isNotEmpty == true) {
      unawaited(_checkNotices());
    }
  }

  void _onRecentAward() {
    final award = RatingService.instance.recentAward.value;
    if (!mounted || award == null || award.seq <= _lastAwardSeq) return;
    _lastAwardSeq = award.seq;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if ((lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        ModalRoute.of(context)?.isCurrent != true ||
        _currentIndex != 0) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(appL10n.ratingPointsToast(award.points)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<bool> _checkPendingRatingResults() async {
    final pending = RatingService.instance.overview?.pendingResults ?? const [];
    if (pending.isEmpty || !_canShowNotice) return false;
    _noticeOpen = true;
    try {
      await RatingResultsSheet.show(context, pending);
      return true;
    } finally {
      _noticeOpen = false;
      _retryQueuedUpdate();
    }
  }

  @override
  void dispose() {
    RatingService.instance.removeListener(_onRatingChanged);
    RatingService.instance.recentAward.removeListener(_onRecentAward);
    _premiumGrantSub?.cancel();
    _grantPoll?.cancel();
    _tapSub?.cancel();
    _updateSub?.cancel();
    if (_routeSubscribed) appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Keep the games catalogue and its fuel timer across tab switches.
  // Other tabs rebuild on demand so their audio and autoplay stop when hidden.
  static const _gameTab = 1;
  static const _profileTab = 3;
  bool _gameVisited = false;

  List<Widget> get _screens => [
    _HomeTab(
      onNoticeTap: _runNoticeTap,
      onOpenGames: () => _selectTab(_gameTab),
    ),
    const GamesHubScreen(),
    if (ref.watch(isAuthenticatedProvider))
      const SafeArea(top: false, child: FeedScreen())
    else
      SignInRequiredView(
        icon: Icons.style_rounded,
        title: appL10n.feedLockedTitle,
        body: appL10n.feedLockedBody,
      ),
    const ProfileScreen(),
  ];

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    TtsService.instance.stop();
    HapticFeedbackHelper.select();
    setState(() => _currentIndex = index);
    if (index == 0) unawaited(_checkNotices());
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: AppNavigationShell(
        backgroundColor:
            _currentIndex == _gameTab || _currentIndex == _profileTab
            ? colors.background
            : colors.homeScreenBackground,
        selectedIndex: _currentIndex,
        onSelected: _selectTab,
        fullscreen: ref.watch(fullscreenProvider),
        desktopFooterBuilder: (extended) =>
            NotificationsBellButton(showLabel: extended),
        items: mainNavigationItems,
        child: Builder(
          builder: (context) {
            if (_currentIndex == _gameTab) _gameVisited = true;
            final screens = _screens;
            return IndexedStack(
              index: _currentIndex,
              children: [
                for (var i = 0; i < screens.length; i++)
                  i == _currentIndex || (i == _gameTab && _gameVisited)
                      ? screens[i]
                      : const SizedBox.shrink(),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Карточка «Продолжить» — возврат к незаконченной тренировке одним нажатием.
///
/// Раньше вернуться к недорешанному билету стоило четырёх шагов: главная →
/// Билеты → прокрутка списка → свайпы до нужного вопроса. Основной сценарий
/// приложения — короткие сессии в транспорте, и каждый лишний шаг на возврате
/// стоит самого возврата.
class _HomeTab extends ConsumerStatefulWidget {
  final Future<void> Function(NoticeTap tap) onNoticeTap;
  final VoidCallback onOpenGames;
  const _HomeTab({required this.onNoticeTap, required this.onOpenGames});

  @override
  ConsumerState<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<_HomeTab> with RouteAware {
  bool _routeSubscribed = false;
  final _inbox = NotificationInboxService.instance;
  bool _openingMarathon = false;
  bool _openingStore = false;

  Future<void> _openMarathon() async {
    if (_openingMarathon) return;
    HapticFeedbackHelper.tap();
    setState(() => _openingMarathon = true);
    try {
      await openMarathon(context, ref);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(appL10n.marathonOpenFailed)));
      }
    } finally {
      if (mounted) {
        setState(() => _openingMarathon = false);
        ref.read(appDataRefreshProvider.notifier).state++;
      }
    }
  }

  Future<void> _rateApp() async {
    if (_openingStore) return;
    HapticFeedbackHelper.tap();
    _openingStore = true;
    final opened = await StoreReviewLink(
      platform: defaultTargetPlatform,
      store: StoreConfig.current,
      isWeb: kIsWeb,
    ).open();
    _openingStore = false;
    if (!opened && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(appL10n.rateUsOpenFailed)));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic>) {
      appRouteObserver.subscribe(this, route);
      _routeSubscribed = true;
    }
  }

  @override
  void dispose() {
    if (_routeSubscribed) {
      appRouteObserver.unsubscribe(this);
    }
    super.dispose();
  }

  /// В том числе после занятия из статистики обновляем прогресс, счётчики
  /// и карточку «Продолжить» по возвращении на главную.
  @override
  void didPopNext() {
    ref.read(appDataRefreshProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stats = ref.watch(statsProvider).valueOrNull ?? const <String, int>{};
    final mistakeCount = stats['wrongQuestions'] ?? 0;
    final favoriteIds =
        ref.watch(favoriteQuestionsProvider).asData?.value.toSet() ??
        const <String>{};
    final tickets = favoriteIds.isEmpty
        ? null
        : ref.watch(ticketsProvider).asData?.value;
    final favoriteCount =
        tickets
            ?.expand((ticket) => (ticket['questions'] as List).cast<Question>())
            .where((question) => favoriteIds.contains(question.id))
            .length ??
        0;
    final unfinishedSession = ref.watch(unfinishedSessionProvider);
    final sessionData = unfinishedSession.valueOrNull;
    final hasContinueCard = sessionData != null;
    final size = MediaQuery.sizeOf(context);
    final desktop = kIsWeb && size.width >= 1100 && size.height >= 500;

    final ratingOverview = ref.watch(ratingOverviewProvider);
    final ratingUser = ref.watch(currentUserProvider);
    final category = ref.watch(
      appSettingsProvider.select((s) => s.ticketCategory),
    );
    final categoryLabel = category == TicketCategory.cd ? 'C/D' : 'A/B';

    Widget layout(List<AppNotice> banners) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final insets = MediaQuery.paddingOf(context);
          final totalH = constraints.maxHeight - insets.vertical;
          final textScaler = MediaQuery.textScalerOf(context);
          final topPanelHeight = banners.isEmpty
              ? ProgressPanelCard.heightFor(textScaler)
              : AppNoticeBannerSlot.textHeightFor(textScaler);
          final room = totalH - AppChromeIconButton.size - topPanelHeight;
          final largeText = textScaler.scale(_homeNavLabelFontSize) > 24;
          final compactResume =
              !desktop &&
              hasContinueCard &&
              room - ContinueSessionCard.heightFor(compact: false) <
                  3 * 64 + 90 + 7 * AppDimensions.spacingS;
          final remaining =
              room -
              (hasContinueCard
                  ? ContinueSessionCard.heightFor(compact: compactResume)
                  : 0);
          // Keep the usual proportions until the three rows and the exam no
          // longer fit. Prefer tighter gaps over hiding the last row.
          const regularSpace =
              AppDimensions.spacingL * 3 +
              AppDimensions.spacingM * 4 +
              AppDimensions.topicButtonHeight * 3 +
              124;
          final compact = remaining < regularSpace;
          final edge = compact
              ? AppDimensions.spacingS
              : AppDimensions.spacingL;
          final gap = compact ? AppDimensions.spacingS : AppDimensions.spacingM;
          final availableH = remaining - 3 * edge - 4 * gap;

          final topRowHeight = math.max(
            AppDimensions.iconSize,
            textScaler.scale(HomeCardBadge.textStyle.fontSize!) * 1.45 +
                HomeCardBadge.padding.vertical,
          );
          final minButtonHeight = compact && !largeText
              ? kMinInteractiveDimension
              : topRowHeight +
                    2 * AppDimensions.spacingL +
                    AppDimensions.spacingM +
                    textScaler.scale(_homeNavLabelFontSize) * 1.1;
          final double examHeight;
          final double buttonHeight;
          final wide =
              constraints.maxWidth >= 720 && textScaler.scale(18) <= 27;

          if (wide && totalH >= 550) {
            examHeight = 220;
            buttonHeight = math.max(minButtonHeight, 128);
          } else {
            final minExam = largeText ? 140.0 : 90.0;
            examHeight = math
                .min(availableH * .31, availableH - 3 * minButtonHeight)
                .clamp(minExam, 220.0);
            buttonHeight = math.max(
              minButtonHeight,
              (availableH - examHeight) / 3,
            );
          }

          final progressCard = ProgressPanelCard(
            stats: stats,
            onTap: () => _openSection(const StatisticsScreen()),
          );
          final progressSection = banners.isEmpty
              ? progressCard
              : _noticeSlot(banners.first, progressCard);
          final rank = ratingOverview?.cohort.me?.rank;
          final ratingLabel = ratingUser != null && rank != null && rank > 0
              ? '${appL10n.ratingTitle}, #$rank'
              : appL10n.ratingTitle;
          void openRating() {
            HapticFeedbackHelper.tap();
            unawaited(
              RatingScreen.show(context, onOpenGames: widget.onOpenGames),
            );
          }

          final header = AppTabHeader(
            title: appL10n.training,
            actions: [
              if (!desktop) const NotificationsBellButton(),
              const SupportChatChromeButton(),
              RatingChromeButton(
                key: const ValueKey('home-rating-button'),
                semanticsLabel: ratingLabel,
                onTap: openRating,
              ),
            ],
          );
          final resume = sessionData == null
              ? null
              : ContinueSessionCard(
                  key: ValueKey(sessionData['questions'].hashCode),
                  session: sessionData,
                  compact: compactResume,
                );
          if (desktop) {
            return DesktopStudyDashboard(
              header: header,
              progress: progressSection,
              category: categoryLabel,
              resume: resume,
              onExam: _openExam,
              onTopics: () => _openSection(const TopicsScreen()),
              onTickets: () => _openSection(const TicketsScreen()),
              onMistakes: () => _openSection(const MistakesScreen()),
              onFavorites: () => _openSection(const FavoritesScreen()),
              mistakeCount: mistakeCount,
              favoriteCount: favoriteCount,
              onMarathon: _openMarathon,
              onRate: _rateApp,
              marathonBusy: _openingMarathon,
            );
          }

          final primarySections = <Widget>[
            progressSection,
            SizedBox(height: gap),
            ?resume,
            _buildExamHero(categoryLabel, height: examHeight),
          ];
          final modeSections = <Widget>[
            Row(
              children: [
                Expanded(
                  child: _buildModeCard(
                    context: context,
                    iconAsset: 'assets/images/home_icon_topics.png',
                    label: appL10n.topics,
                    height: buttonHeight,
                    onTap: () {
                      HapticFeedbackHelper.tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TopicsScreen()),
                      );
                    },
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _buildModeCard(
                    context: context,
                    iconAsset: 'assets/images/home_icon_tickets.png',
                    label: appL10n.tickets,
                    height: buttonHeight,
                    onTap: () {
                      HapticFeedbackHelper.tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TicketsScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: gap),
            Row(
              children: [
                Expanded(
                  child: _buildModeCard(
                    context: context,
                    iconAsset: 'assets/images/home_icon_errors.png',
                    label: appL10n.mistakes,
                    questionCount: mistakeCount,
                    height: buttonHeight,
                    onTap: () {
                      HapticFeedbackHelper.tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MistakesScreen(),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _buildModeCard(
                    context: context,
                    iconAsset: 'assets/images/home_icon_favorites.png',
                    label: appL10n.favorites,
                    questionCount: favoriteCount,
                    height: buttonHeight,
                    onTap: () {
                      HapticFeedbackHelper.tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FavoritesScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: gap),
            Row(
              children: [
                Expanded(
                  child: _buildModeCard(
                    context: context,
                    iconAsset: 'assets/images/home_icon_rate.svg',
                    foregroundColor: colors.gold,
                    surfaceColor: colors.gold.withValues(alpha: 0.2),
                    label: appL10n.rateUs,
                    height: buttonHeight,
                    onTap: _rateApp,
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _buildModeCard(
                    context: context,
                    iconAsset: 'assets/images/home_icon_marathon.svg',
                    label: appL10n.marathon,
                    height: buttonHeight,
                    loading: _openingMarathon,
                    onTap: _openMarathon,
                  ),
                ),
              ],
            ),
          ];
          final content = SingleChildScrollView(
            clipBehavior: Clip.none,
            padding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              0,
              AppDimensions.screenPadding,
              edge + insets.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: primarySections,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: modeSections,
                        ),
                      ),
                    ],
                  )
                else ...[
                  ...primarySections,
                  SizedBox(height: gap),
                  ...modeSections,
                ],
              ],
            ),
          );
          return AppTabBody(
            header: header,
            headerPadding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              insets.top + edge,
              AppDimensions.screenPadding,
              edge,
            ),
            backgroundColor: colors.homeScreenBackground,
            child: content,
          );
        },
      );
    }

    return AppContentFrame(
      maxWidth: desktop
          ? AppContentFrame.desktopContentWidth
          : AppContentFrame.catalogueWidth,
      child: ValueListenableBuilder<List<AppNotice>>(
        valueListenable: RemoteNotificationsService.instance.banners,
        builder: (context, banners, _) => layout(banners),
      ),
    );
  }

  Widget _noticeSlot(AppNotice banner, Widget statistics) {
    final notifications = RemoteNotificationsService.instance;
    return AppNoticeBannerSlot(
      notice: banner,
      onViewed: () {
        unawaited(notifications.recordNoticeEvent(banner.id, 'view'));
        unawaited(_inbox.markNoticeRead(banner.id));
      },
      statistics: statistics,
      onDismiss: () => notifications.dismissBanner(banner.id),
      onTap: () {
        final tap = banner.tap;
        if (tap != null) {
          unawaited(notifications.recordNoticeEvent(banner.id, 'click'));
          widget.onNoticeTap(tap);
        }
      },
    );
  }

  static const double _homeNavLabelFontSize = 18;

  Widget _buildExamHero(String categoryLabel, {required double height}) {
    return ExamHeroCard(
      height: height,
      questionsBadge: appL10n.examQuestionsBadge(
        CountryConfig.current.examRules.mainCount,
      ),
      timeBadge: appL10n.examMinutesBadge(
        CountryConfig.current.examRules.totalMinutes,
      ),
      categoryBadge: categoryLabel,
      onTap: _openExam,
    );
  }

  void _openSection(Widget screen) {
    HapticFeedbackHelper.tap();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _openExam() async {
    HapticFeedbackHelper.tap();
    final tickets = await ref.read(ticketsProvider.future);
    final allQuestions = <Map<String, dynamic>>[];

    for (final ticket in tickets) {
      final questions = ticket['questions'] as List;
      for (final q in questions) {
        allQuestions.add({
          'id': q.id,
          'question': q.question,
          'answers': q.answers
              .map((a) => {'text': a.text, 'correct': a.isCorrect})
              .toList(),
          'comment': q.comment ?? '',
          'pddPoints': q.pddPoints ?? [],
          'image': q.image,
          'topic': q.topic ?? [],
          'ticketNumber': q.ticketNumber,
        });
      }
    }

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExamScreen(allQuestions: allQuestions)),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required String iconAsset,
    bool loading = false,
    Color? foregroundColor,
    Color? surfaceColor,
    required String label,
    int questionCount = 0,
    required double height,
    required VoidCallback onTap,
  }) {
    final colors = AppColors.of(context);
    final foreground = foregroundColor ?? colors.accent;
    final scaler = MediaQuery.textScalerOf(context);
    final inline =
        height <
        math.max(
          64,
          scaler.scale(_homeNavLabelFontSize) * 1.1 +
              scaler.scale(HomeCardBadge.textStyle.fontSize!) * 1.45 +
              HomeCardBadge.padding.vertical +
              16,
        );
    final iconSize = inline
        ? AppDimensions.smallIconSize
        : AppDimensions.iconSize;
    final icon = loading
        ? SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : iconAsset.endsWith('.svg')
        ? SvgPicture.asset(
            iconAsset,
            colorFilter: foregroundColor == null
                ? null
                : ColorFilter.mode(foregroundColor, BlendMode.srcIn),
            width: iconSize,
            height: iconSize,
          )
        : Image.asset(
            iconAsset,
            width: iconSize,
            height: iconSize,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            gaplessPlayback: true,
          );
    final badge = questionCount == 0
        ? null
        : HomeCardBadge.count(
            count: questionCount,
            backgroundColor: colors.accent,
            textColor: colors.white,
          );
    final title = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: inline ? 12 : _homeNavLabelFontSize,
          fontWeight: FontWeight.w600,
          height: 1.1,
          color: foreground,
        ),
      ),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: onTap,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(
            horizontal: inline
                ? AppDimensions.spacingS
                : AppDimensions.spacingL,
            vertical: height < AppDimensions.topicButtonHeight
                ? 6
                : AppDimensions.spacingL,
          ),
          decoration: BoxDecoration(
            color: surfaceColor ?? colors.accentSurface10,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          child: inline
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppDimensions.spacingXS,
                    children: [icon, title, ?badge],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        icon,
                        if (badge != null) ...[
                          const SizedBox(width: AppDimensions.spacingS),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: badge,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    title,
                  ],
                ),
        ),
      ),
    );
  }
}
