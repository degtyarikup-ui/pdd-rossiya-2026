import 'package:pdd_app/data/services/game_leaderboard_service.dart';
import 'package:pdd_app/core/config/school_pilot.dart';
import 'package:pdd_app/data/services/school_login_route.dart';
import 'package:pdd_app/data/services/school_group_route.dart';
import 'package:pdd_app/presentation/screens/school_group_screen.dart';
import 'package:pdd_app/presentation/screens/school_login_screen.dart';
import 'package:pdd_app/data/services/web_checkout_route.dart';
import 'package:pdd_app/presentation/screens/premium_web_checkout_screen.dart';
import 'package:pdd_app/data/services/notification_inbox_service.dart';
import 'package:pdd_app/data/services/onboarding_service.dart';
import 'package:pdd_app/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:pdd_app/data/services/referral_service.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';

import 'dart:async';
import 'package:pdd_app/data/services/streak_widget_service.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/core/layout/app_max_width_frame.dart';
import 'package:pdd_app/core/navigation/route_observer.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/acquisition_service.dart';
import 'package:pdd_app/data/services/analytics/analytics_service.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:pdd_app/data/services/diagnostic_context.dart';
import 'package:pdd_app/data/services/support_inbox.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/presentation/widgets/support_reply_banner.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/install_reporter.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/notification_service.dart';
import 'package:pdd_app/data/services/remote_notifications_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/progress_sync_service.dart';
import 'package:pdd_app/data/services/rating_service.dart';
import 'package:pdd_app/data/services/sound_effects_service.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/home/home_screen.dart';
import 'package:pdd_app/presentation/screens/games/games_hub_screen.dart';
import 'package:pdd_app/presentation/screens/tickets/tickets_screen.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/promo_code_sheet.dart';
import 'package:pdd_app/data/services/browser_info_stub.dart'
    if (dart.library.js_interop) 'package:pdd_app/data/services/browser_info_web.dart';
import 'package:pdd_app/presentation/widgets/app_startup_gate.dart';
import 'package:pdd_app/data/services/web_oauth_redirect_stub.dart'
    if (dart.library.js_interop) 'package:pdd_app/data/services/web_oauth_redirect.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initAppDateFormatting();
  final webAuthReturn = takeWebOAuthReturn();

  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (previousFlutterError != null) {
      previousFlutterError(details);
    } else {
      FlutterError.presentError(details);
    }
    final stage = DiagnosticContext.frameworkStage(details.library);
    ErrorReporter.report(
      ErrorCategory.app,
      'flutter.framework',
      code: details.exception is TypeError ? 'type_error' : null,
      error: details.exception,
      stack: details.stack,
      context: {'stage': stage},
    );
    AnalyticsService.instance.reportUnhandledError(
      groupId: 'flutter.framework',
      error: details.exception,
      stack: details.stack,
      stage: stage,
    );
  };
  final previousPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    ErrorReporter.report(
      ErrorCategory.app,
      'dart.unhandled',
      code: error is TypeError ? 'type_error' : null,
      error: error,
      stack: stack,
      context: {'stage': 'unhandled'},
    );
    AnalyticsService.instance.reportUnhandledError(
      groupId: 'dart.unhandled',
      error: error,
      stack: stack,
      stage: 'unhandled',
    );
    return previousPlatformError?.call(error, stack) ?? false;
  };

  try {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  } catch (e) {
    debugPrint('SystemChrome config error: $e');
  }

  // Register before the loading MaterialApp, including in store builds where
  // no school route is enabled. A native callback must not push a new page.
  final startupInvite = kIsWeb ? null : StartupSchoolInvite();
  runApp(
    AppStartupGate(
      initialize: () => _initializeApplication(webAuthReturn, startupInvite),
    ),
  );
}

Future<Widget> _initializeApplication(
  Map<String, String>? webAuthReturn,
  StartupSchoolInvite? startupInvite,
) async {
  // До инициализации сервисов: они пишут в настройки, и свежая установка
  // иначе выглядит как обновление.
  await InstallReporter.captureLaunchState();
  // Активация AppMetrica до первых событий; не блокирует запуск.
  await AnalyticsService.instance
      .init(firstActivationAsUpdate: InstallReporter.isExistingInstallation)
      .timeout(const Duration(seconds: 1), onTimeout: () {});
  // До первых запросов: начинать с адреса сервера, сработавшего в прошлый раз.
  await NotifierRoute.restore().timeout(
    const Duration(seconds: 1),
    onTimeout: () {},
  );
  // Snapshot acquisition before OAuth can replace the current URL. Keep this
  // after the install/update classification snapshot and off the startup path.
  unawaited(AcquisitionService.fields());

  final progressDataSource = ProgressDataSource(
    homeWidgetUpdater: StreakWidgetService.update,
  );
  try {
    await progressDataSource.init().timeout(const Duration(seconds: 4));
  } catch (e) {
    debugPrint('ProgressDataSource init error: $e');
    ErrorReporter.report(ErrorCategory.app, 'startup.progress', error: e);
  }

  // SharedPreferences на слабом Android (Xiaomi, TECNO) может не уложиться
  // в 2 с на холодном старте. Старт этого не ждёт: init доработает в фоне.
  final premiumInit = PremiumService.instance.init();
  try {
    await premiumInit.timeout(const Duration(seconds: 2));
  } catch (e) {
    debugPrint('PremiumService init is slow or failed: $e');
    if (e is TimeoutException) {
      unawaited(
        premiumInit
            .timeout(const Duration(seconds: 8))
            .catchError(
              (Object late) => ErrorReporter.report(
                ErrorCategory.app,
                'startup.premium',
                error: late,
              ),
            ),
      );
    } else {
      ErrorReporter.report(ErrorCategory.app, 'startup.premium', error: e);
    }
  }

  // Восстановление входа на слабом Android (защищённое хранилище сессии) может
  // занять больше 2 с. Старт этого не ждёт: init доработает в фоне. Ошибкой это
  // считаем только если init завис совсем.
  final authInit = AuthService.instance.init();
  try {
    await authInit.timeout(const Duration(seconds: 2));
  } catch (e) {
    debugPrint('AuthService init is slow or failed: $e');
    if (e is TimeoutException) {
      unawaited(
        authInit
            .timeout(const Duration(seconds: 13))
            .catchError(
              (Object late) => ErrorReporter.report(
                ErrorCategory.app,
                'startup.auth',
                error: late,
              ),
            ),
      );
    } else {
      ErrorReporter.report(ErrorCategory.app, 'startup.auth', error: e);
    }
  }

  await OnboardingService.instance
      .init(
        isAuthenticated: AuthService.instance.isAuthenticated,
        existingAtLaunch: InstallReporter.isExistingInstallation,
      )
      .timeout(const Duration(seconds: 2), onTimeout: () {});

  // Инициализация облачной синхронизации прогресса и системы рейтинга.
  ProgressSyncService.instance.init(progressDataSource);
  unawaited(
    RatingService.instance.init().then((_) {
      if (AuthService.instance.isAuthenticated) {
        unawaited(RatingService.instance.fetchOverview());
      }
    }),
  );
  if (AuthService.instance.isAuthenticated) {
    unawaited(ProgressSyncService.instance.syncWithServer());
  } else {
    // Вход восстановился уже после старта: подтянуть прогресс с сервера.
    unawaited(
      authInit.then((_) async {
        if (AuthService.instance.isAuthenticated) {
          await ProgressSyncService.instance.syncWithServer();
          unawaited(RatingService.instance.fetchOverview());
          unawaited(_syncAnalyticsProfile(progressDataSource));
        }
      }),
    );
  }

  unawaited(IapService.instance.init());
  final incomingReferral = normalizeReferralCode(takeReferralParam());
  final referralInit = ReferralService.instance.init(
    incomingCode: incomingReferral,
  );
  // Ящик уведомлений (колокольчик в профиле): новости и сообщения о подписке.
  unawaited(
    NotificationInboxService.instance.init().catchError(
      (Object e) =>
          ErrorReporter.report(ErrorCategory.app, 'startup.inbox', error: e),
    ),
  );

  // Локальные напоминания о серии (fire-and-forget, не блокируют старт).
  unawaited(_initStreakNotifications(progressDataSource));

  // Уведомление о новой установке в Telegram (fire-and-forget, не блокирует старт).
  unawaited(InstallReporter.reportIfNeeded());
  UsageReporter.track(UsageFeature.appOpen);
  unawaited(ErrorReporter.instance.flush());
  unawaited(_syncAnalyticsProfile(progressDataSource));

  // Инициализация сервиса звуковых эффектов (правильный/неправильный ответ)
  unawaited(SoundEffectsService.instance.init());

  return ProviderScope(
    overrides: [
      progressDataSourceProvider.overrideWithValue(progressDataSource),
    ],
    child: PddApp(
      webAuthReturn: webAuthReturn,
      startupInvite: startupInvite,
      referralPrompt: incomingReferral != null || webAuthReturn != null
          ? referralInit.then(
              (_) => ReferralService.instance.pendingCode != null,
            )
          : null,
    ),
  );
}

Future<void> _syncAnalyticsProfile(ProgressDataSource ds) async {
  try {
    final settings = await ds.loadAppSettings();
    final user = AuthService.instance.currentUser;
    AnalyticsService.instance.syncUser(
      userId: AuthService.instance.hasServerSession ? user?.id : null,
      authProvider: user?.provider.name ?? 'guest',
      isPremium: PremiumService.instance.isPremium,
      ticketCategory: settings.ticketCategory.name,
      appLanguage: settings.effectiveLanguageCode,
    );
  } catch (_) {}
}

/// Инициализация напоминаний о серии + первичное планирование под текущее
/// состояние стрика. Ошибки глушим — фича необязательна для работы приложения.
Future<void> _initStreakNotifications(ProgressDataSource ds) async {
  if (kIsWeb) return;
  try {
    await StreakNotifier.instance.init();
    await RemoteNotificationsService.instance.init();
    final appSettings = await ds.loadAppSettings();
    await RemoteNotificationsService.instance.setPushConsent(
      appSettings.pushMessagesEnabled,
      requestPermission: false,
    );
    await StreakNotifier.instance.setUserStreakEnabled(
      appSettings.notificationsEnabled,
    );
    await StreakNotifier.instance.setUserRatingEnabled(
      appSettings.ratingRemindersEnabled,
    );
    // The system dialog follows our opt-in sheet on the home screen.
    await StreakNotifier.instance.refreshStreakReminder(await ds.loadStreak());
    await StreakNotifier.instance.refreshRatingReminder(
      RatingService.instance.overview,
    );
    // Тестовый показ уведомления через несколько секунд после запуска.
    // Включается только сборкой с --dart-define=NOTIF_TEST=true; в прод нет.
    if (kDebugMode && const bool.fromEnvironment('NOTIF_TEST')) {
      unawaited(StreakNotifier.instance.showTestReminder());
    }
  } catch (e) {
    debugPrint('streak notifications init failed: $e');
  }
}

class PddApp extends ConsumerStatefulWidget {
  const PddApp({
    super.key,
    this.webAuthReturn,
    this.referralPrompt,
    this.startupInvite,
  });
  final Map<String, String>? webAuthReturn;
  final Future<bool>? referralPrompt;
  final StartupSchoolInvite? startupInvite;

  @override
  ConsumerState<PddApp> createState() => _PddAppState();
}

class _PddAppState extends ConsumerState<PddApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  static const _initialScreen = kDebugMode
      ? String.fromEnvironment('SCREEN', defaultValue: 'home')
      : 'home';
  late bool _showOnboarding;
  late final String? _launchInvite;
  @override
  void initState() {
    super.initState();
    _launchInvite = widget.startupInvite?.take();
    unawaited(GameLeaderboardService.instance.retryPending());
    _showOnboarding =
        _schoolLogin == null &&
        _schoolGroup == null &&
        _launchInvite == null &&
        widget.webAuthReturn == null &&
        _checkout == null &&
        (_initialScreen == 'onboarding' ||
            (_initialScreen == 'home' &&
                OnboardingService.instance.shouldShow));
    WidgetsBinding.instance.addObserver(this);
    // Operator replies while the app is open: a sound and a banner that opens the chat.
    SupportInbox.instance.onSound = () =>
        SoundEffectsService.instance.playMessage();
    SupportInbox.instance.onReply = (reply) {
      final navigator = _navigatorKey.currentState;
      final overlay = navigator?.overlay;
      if (navigator == null || overlay == null) return;
      SupportReplyBanner.show(
        overlay,
        reply,
        onTap: () => navigator.push(
          MaterialPageRoute<void>(builder: (_) => const SupportChatScreen()),
        ),
      );
    };
    // Ответы поддержки пушем: при открытом приложении — забрать сразу, а частый
    // опрос по таймеру не нужен, пока пуши доходят.
    SupportInbox.instance.pushActive = () =>
        RemoteNotificationsService.instance.accountPushActive;
    RemoteNotificationsService.instance.onSupportReply =
        SupportInbox.instance.pollNow;
    SupportInbox.instance.start();
    if (_schoolLogin == null &&
        _schoolGroup == null &&
        (widget.webAuthReturn != null ||
            (widget.referralPrompt != null && !_showOnboarding))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showStartupPrompt());
    }
  }

  void _completeOnboardingTransition() {
    if (!mounted || !_showOnboarding) return;
    setState(() => _showOnboarding = false);
    if (widget.referralPrompt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showStartupPrompt());
    }
  }

  Future<void> _showStartupPrompt() async {
    final returned = widget.webAuthReturn;
    final navigatorContext = _navigatorKey.currentContext;
    if (mounted && navigatorContext != null && returned != null) {
      await AuthModalSheet.show(
        navigatorContext,
        initialAction: () => AuthService.instance.completeWebSignIn(returned),
      );
    }
    if (await widget.referralPrompt != true || !mounted) return;
    if (_navigatorKey.currentContext case final BuildContext context
        when context.mounted) {
      await PromoCodeSheet.show(context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SupportInbox.instance.stop();
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation information) async {
    if (kIsWeb) return false;
    // WidgetsApp strips the host and pushes the path as a named route. Only
    // forward validated invites. Sign-in callbacks belong to the native SDKs,
    // and returning from a payment resumes the existing screen.
    final invite = SchoolGroupRoute.fromLink(information.uri);
    if (invite != null && mounted) {
      _navigatorKey.currentState?.pushNamed<void>('/join/$invite/');
    }
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      TtsService.instance.setAppActive(false).ignore();
    }
    // Пересчитываем напоминание при уходе в фон (учитывает сегодняшнюю
    // тренировку) и при возврате (держит расписание свежим).
    if (state == AppLifecycleState.resumed) {
      TtsService.instance.setAppActive(true).ignore();
      unawaited(PremiumService.instance.refreshDailyLimits());
      unawaited(GameLeaderboardService.instance.retryPending());
      unawaited(NotificationInboxService.instance.refresh());
      UsageReporter.track(UsageFeature.appOpen);
      unawaited(ErrorReporter.instance.flush());
      SupportInbox.instance.start();
    } else if (state == AppLifecycleState.paused) {
      SupportInbox.instance.stop();
    }
    if (kIsWeb) return;
    if (state == AppLifecycleState.resumed) {
      IapService.instance.retryPendingPurchases();
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.resumed) {
      unawaited(_refreshStreakReminder());
    }
  }

  Future<void> _refreshStreakReminder() async {
    try {
      final ds = ref.read(progressDataSourceProvider);
      await ds.refreshHomeWidget();
      final appSettings = await ds.loadAppSettings();
      await StreakNotifier.instance.setUserStreakEnabled(
        appSettings.notificationsEnabled,
      );
      await StreakNotifier.instance.setUserRatingEnabled(
        appSettings.ratingRemindersEnabled,
      );
      await StreakNotifier.instance.refreshStreakReminder(
        await ds.loadStreak(),
      );
      await StreakNotifier.instance.refreshRatingReminder(
        RatingService.instance.overview,
      );
    } catch (e) {
      debugPrint('streak reminder refresh failed: $e');
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    super.didChangeLocales(locales);
    final settings = ref.read(appSettingsProvider);
    if (settings.languageCode == 'system') {
      updateAppLocale(Locale(settings.effectiveLanguageCode));
      unawaited(ref.read(progressDataSourceProvider).refreshHomeWidget());
      setState(() {});
    }
  }

  SchoolLoginRoute? get _schoolLogin => schoolPilotEnabled && kIsWeb
      ? SchoolLoginRoute.resolve(Uri.base, widget.webAuthReturn)
      : null;

  String? get _schoolGroup => schoolPilotEnabled && kIsWeb
      ? SchoolGroupRoute.parse(
          Uri.base.queryParameters['school_group'] ??
              widget.webAuthReturn?['school_group'],
        )
      : null;

  WebCheckoutRoute? get _checkout =>
      kIsWeb ? WebCheckoutRoute.resolve(Uri.base, widget.webAuthReturn) : null;

  @override
  Widget build(BuildContext context) {
    ref.listen(progressOwnerProvider, (_, _) {
      unawaited(GameLeaderboardService.instance.retryPending());
      unawaited(_refreshStreakReminder());
    });
    final appSettings = ref.watch(appSettingsProvider);
    updateAppLocale(Locale(appSettings.effectiveLanguageCode));
    ref.watch(ttsServiceProvider);
    // Effective system language can change without replacing AppSettings.
    TtsService.instance.updateLanguage(appSettings.effectiveLanguageCode);

    Widget getInitialWidget() {
      final school = _schoolLogin;
      if (school != null) {
        return SchoolLoginScreen(
          route: school,
          authReturn: widget.webAuthReturn,
        );
      }
      if (_schoolGroup case final String invite) {
        return SchoolGroupScreen(
          invite: invite,
          authReturn: widget.webAuthReturn,
        );
      }
      final checkout = _checkout;
      if (checkout != null) {
        return PremiumWebCheckoutScreen(
          initialTier: checkout.tier,
          campaignId: checkout.campaignId,
        );
      }
      if (widget.webAuthReturn != null) {
        return const HomeScreen(initialIndex: 3);
      }
      if (_showOnboarding) {
        return OnboardingScreen(
          preview: _initialScreen == 'onboarding',
          onCompleted: _completeOnboardingTransition,
        );
      }
      switch (_initialScreen) {
        case 'game':
          return const HomeScreen(initialIndex: 1);
        case 'games':
          return const GamesHubScreen();
        case 'feed':
          return const HomeScreen(initialIndex: 2);
        case 'profile':
          return const HomeScreen(initialIndex: 3);
        case 'tickets':
          return const TicketsScreen();
        default:
          return const HomeScreen(initialIndex: 0);
      }
    }

    final launchInvite = _launchInvite;
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: appL10n.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: appSettings.themeMode,
      navigatorObservers: [appRouteObserver],
      locale: Locale(appSettings.effectiveLanguageCode),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => AppMaxWidthFrame(child: child),
      onGenerateInitialRoutes: launchInvite == null
          ? null
          : (_) => [
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: '/'),
                builder: (_) => getInitialWidget(),
              ),
              MaterialPageRoute<void>(
                settings: RouteSettings(name: '/join/$launchInvite/'),
                builder: (_) => SchoolGroupScreen(invite: launchInvite),
              ),
            ],
      onGenerateRoute: (settings) {
        if (kIsWeb || !schoolPilotEnabled) return null;
        final uri = Uri.tryParse(settings.name ?? '');
        final invite = uri == null ? null : SchoolGroupRoute.fromLink(uri);
        if (invite == null) return null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SchoolGroupScreen(invite: invite),
        );
      },
      routes: {'/': (_) => getInitialWidget()},
    );
  }
}
