import 'package:pdd_app/data/services/paywall_buttons.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/paywall_notice_button.dart';
import 'package:pdd_app/presentation/widgets/premium_plan_card.dart';
import 'package:flutter/services.dart';
import 'package:pdd_app/l10n/l10n.dart';

import 'dart:async';
import 'package:pdd_app/data/services/lava_subscription.dart';
import 'package:pdd_app/data/services/mobile_checkout.dart';
import 'package:pdd_app/presentation/widgets/mobile_checkout_sheet.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdd_app/presentation/widgets/inline_load_error.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/services/analytics/analytics_service.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/payment_mode.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/presentation/widgets/app_toast.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/promo_code_sheet.dart';
import 'package:pdd_app/presentation/widgets/web_payment_dialog.dart';
import 'package:pdd_app/presentation/widgets/premium_motion.dart';
import 'package:url_launcher/url_launcher.dart';

enum PremiumPlansResult { purchased, webPayment, referral }

class PremiumPlansSheet extends StatefulWidget {
  const PremiumPlansSheet({
    super.key,
    this.source = 'general',
    this.fromOnboarding = false,
  });

  final bool fromOnboarding;

  final String source;

  static Future<PremiumPlansResult?> openLava(
    BuildContext context, {
    String source = 'general',
  }) async {
    if (!kIsWeb && !MobileCheckout.enabled) return null;
    if (!context.mounted) return null;
    final auth = AuthService.instance;
    try {
      if (!auth.hasServerSession) {
        final signedIn = await AuthModalSheet.show(context);
        if (!context.mounted || signedIn != true) return null;
      }
      final user = auth.currentUser;
      if (user == null || !auth.hasServerSession) {
        AppToast.show(
          context,
          appL10n.webPayNeedsAccount,
          type: AppToastType.error,
        );
        return null;
      }
      if (MobileCheckout.enabled) {
        final checkout = MobileCheckout();
        AnalyticsService.instance.trackPaywallPlansOpened(source: source);
        return await _showSheet(
          context,
          (sheet) => MobileCheckoutSheet(
            checkout: checkout,
            onPaid: () => Navigator.of(sheet).pop(PremiumPlansResult.purchased),
          ),
        );
      }
      final opened = await launchUrl(
        LavaSubscription.checkout(user.id, origin: LavaOrigin.web),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_self',
      );
      if (!opened) throw StateError('open');
    } catch (_) {
      if (context.mounted) {
        AppToast.show(
          context,
          appL10n.payErrorUnexpected,
          type: AppToastType.error,
        );
      }
    }
    return null;
  }

  static Future<PremiumPlansResult?> show(
    BuildContext context, {
    String source = 'general',
    bool fromOnboarding = false,
  }) => _showSheet(
    context,
    (_) => PremiumPlansSheet(source: source, fromOnboarding: fromOnboarding),
  );

  static Future<PremiumPlansResult?> _showSheet(
    BuildContext context,
    WidgetBuilder builder,
  ) {
    HapticFeedbackHelper.tap();
    return showModalBottomSheet<PremiumPlansResult>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: PremiumMotion.sheetOpen,
              reverseDuration: PremiumMotion.sheetClose,
            ),
      useSafeArea: true,
      // Native drag dismissal calls Navigator.pop directly and bypasses
      // PopScope. The handle below permits dismissal only while idle.
      enableDrag: false,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(
        maxWidth: 600,
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      builder: builder,
    );
  }

  /// Google Play не провёл оплату, а СБП есть среди способов этого человека
  /// (их выбирает `currentAndroidPaymentModes`, не IP) и уже подключена.
  @visibleForTesting
  static bool offerSbpAfterStoreFailure({
    required List<PaymentMode> modes,
    required PaymentMode? mode,
    required bool sbpLive,
    required PurchaseResult result,
    required PurchaseFailure failure,
  }) =>
      sbpLive &&
      mode == PaymentMode.storeBilling &&
      modes.contains(PaymentMode.sbp) &&
      (result == PurchaseResult.productNotFound ||
          result == PurchaseResult.storeUnavailable ||
          (result == PurchaseResult.error &&
              failure == PurchaseFailure.storeRefused));

  @override
  State<PremiumPlansSheet> createState() => _PremiumPlansSheetState();
}

class _PremiumPlansSheetState extends State<PremiumPlansSheet> {
  PremiumTier _selectedTier = PremiumTier.threeMonths;
  bool _isLoading = false;
  int? _awaitingPurchaseRevision;
  // Подключена ли оплата СБП на сервере (спрашиваем при открытии).
  bool _sbpLive = false;
  bool _lavaLive = false;
  PremiumCatalog? _catalog;
  bool _loadingCatalog = false;
  // Android: как платить — СБП или магазин. null — ещё определяем.
  PaymentMode? _androidMode;
  // Способы, между которыми можно выбирать (российское устройство в Play).
  List<PaymentMode> _androidModes = const [];

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.trackPaywallPlansOpened(source: widget.source);
    IapService.instance.addListener(_onIapChanged);
    PremiumService.instance.addListener(_finishPendingPurchase);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      _loadStorePrices();
    }
    if (kIsWeb) {
      _loadSbpAvailability();
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      _resolveAndroidMode();
    }
  }

  /// Android: СБП для российских устройств в Google Play и для всех в
  /// RuStore; остальные покупают через Play (см. payment_mode.dart).
  Future<void> _resolveAndroidMode() async {
    final modes = await currentAndroidPaymentModes();
    if (!mounted) return;
    setState(() {
      _androidModes = modes;
      _androidMode = modes.first;
    });
    if (modes.contains(PaymentMode.sbp)) _loadSbpAvailability();
    if (_androidMode == PaymentMode.storeBilling) {
      _loadStorePrices();
    }
  }

  Timer? _priceRetry;
  Duration _priceRetryDelay = const Duration(seconds: 20);
  bool _pricesLoading = false;
  bool _pricesIncomplete = false;

  bool get _storeShown =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          _androidMode == PaymentMode.storeBilling);

  Future<void> _loadStorePrices() async {
    _priceRetry?.cancel();
    if (!_storeShown || _pricesLoading) return;
    setState(() => _pricesLoading = true);
    try {
      await IapService.instance.loadProducts(phase: ProductLoadPhase.paywall);
    } finally {
      if (mounted) {
        setState(() {
          _pricesLoading = false;
          _pricesIncomplete = !IapService.instance.hasCompleteStoreProducts;
        });
        if (_pricesIncomplete && _storeShown) {
          _priceRetry = Timer(_priceRetryDelay, _loadStorePrices);
          _priceRetryDelay = Duration(
            seconds: (_priceRetryDelay.inSeconds * 2).clamp(20, 120),
          );
        } else {
          _priceRetryDelay = const Duration(seconds: 20);
        }
      }
    }
  }

  Future<void> _loadSbpAvailability() async {
    if (!CountryConfig.current.hasWebPayments || _loadingCatalog) return;
    setState(() => _loadingCatalog = true);
    // Never make Platega wait for a second provider.
    if (!PaywallButtons.managed) {
      unawaited(
        LavaSubscription.available().then((live) {
          if (mounted && _lavaLive != live) setState(() => _lavaLive = live);
        }),
      );
    }
    final premium = PremiumService.instance;
    final (live, catalog) = await (
      premium.webPaymentsAvailable(),
      premium.loadPremiumCatalog(),
    ).wait;
    if (mounted) {
      setState(() {
        _sbpLive = live;
        _catalog = catalog;
        _loadingCatalog = false;
      });
    }
  }

  /// Android платит через СБП (не через магазин).
  bool get _androidSbp =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      _androidMode == PaymentMode.sbp;

  /// Способ определяется — кнопку можно нажимать (Android ждёт ответа).
  bool get _androidUnresolved =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      _androidMode == null;

  @override
  void dispose() {
    _priceRetry?.cancel();
    IapService.instance.removeListener(_onIapChanged);
    PremiumService.instance.removeListener(_finishPendingPurchase);
    super.dispose();
  }

  bool _finishPendingPurchase() {
    if (_isLoading ||
        _awaitingPurchaseRevision != AuthService.instance.accountRevision ||
        !PremiumService.instance.isPremium ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    _awaitingPurchaseRevision = null;
    Navigator.of(context).pop(PremiumPlansResult.purchased);
    return true;
  }

  void _onIapChanged() {
    if (!mounted) return;
    final complete = IapService.instance.hasCompleteStoreProducts;
    if (complete) {
      // The native store may finish after our bounded loading state ended.
      // Its late success must also stop the scheduled recovery query.
      _priceRetry?.cancel();
      _priceRetryDelay = const Duration(seconds: 20);
    }
    setState(() => _pricesIncomplete = !complete);
  }

  /// Понятный текст при неудачной покупке. Сырой текст магазина не показываем:
  /// он бывает на чужом языке и ничего не говорит о том, что делать дальше.
  String _purchaseErrorText(PurchaseResult result) {
    final store = defaultTargetPlatform == TargetPlatform.iOS
        ? 'App Store'
        : 'Google Play';
    if (result == PurchaseResult.storeUnavailable) {
      return appL10n.payErrorStoreUnavailable(store);
    }
    return switch (IapService.instance.lastFailure) {
      PurchaseFailure.verificationPending =>
        appL10n.purchaseVerificationPending,
      PurchaseFailure.storeRefused => appL10n.payErrorStoreRefused(store),
      PurchaseFailure.legacyOwnerRequired =>
        appL10n.purchaseLegacyOwnerRequired,
      PurchaseFailure.accountMismatch => appL10n.purchaseAccountMismatch,
      PurchaseFailure.paymentPending => appL10n.purchaseStorePending,
      PurchaseFailure.other => appL10n.payErrorGeneric,
    };
  }

  Future<void> _handlePurchase(IapOffer? expected) async {
    if (_isLoading) return;
    HapticFeedbackHelper.select();
    final tier = _selectedTier;
    setState(() => _isLoading = true);

    try {
      if (!AuthService.instance.hasServerSession) {
        final signedIn = await AuthModalSheet.show(context);
        if (!mounted) return;
        if (signedIn != true) {
          setState(() => _isLoading = false);
          return;
        }
      }
      if (PremiumService.instance.isPremium &&
          !IapService.instance.hasDeliveredProduct(tier)) {
        Navigator.of(context).pop(PremiumPlansResult.purchased);
        return;
      }
      _awaitingPurchaseRevision = null;
      final revision = AuthService.instance.accountRevision;
      final wasPremium = PremiumService.instance.isPremium;
      final storeMethod = defaultTargetPlatform == TargetPlatform.iOS
          ? 'appstore'
          : 'googleplay';
      AnalyticsService.instance.trackPurchaseStarted(
        tier: tier.name,
        method: storeMethod,
        source: widget.source,
      );
      final result = await IapService.instance.buyProduct(
        tier,
        expectedOffer: expected,
        fromOnboarding: widget.fromOnboarding,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        final failure = IapService.instance.lastFailure;
        if (result == PurchaseResult.error &&
            !wasPremium &&
            (failure == PurchaseFailure.verificationPending ||
                failure == PurchaseFailure.paymentPending)) {
          // The receipt retry or account sync can finish after buyProduct.
          _awaitingPurchaseRevision = revision;
          if (_finishPendingPurchase()) return;
        }
        if (result == PurchaseResult.success) {
          // The benefits screen shows the Premium celebration.
          Navigator.of(context).pop(PremiumPlansResult.purchased);
        } else if (result == PurchaseResult.canceled) {
          AnalyticsService.instance.trackPurchaseCanceled(
            tier: tier.name,
            method: storeMethod,
          );
          // Пользователь закрыл окно оплаты Apple/Google — ошибку не показываем
        } else if (result == PurchaseResult.offerChanged) {
          AnalyticsService.instance.trackPurchaseFailed(
            tier: tier.name,
            method: storeMethod,
            reason: 'offer_changed',
          );
          AppToast.show(context, appL10n.premiumOfferChanged);
        } else if (PremiumPlansSheet.offerSbpAfterStoreFailure(
          modes: _androidModes,
          mode: _androidMode,
          sbpLive: _sbpLive,
          result: result,
          failure: IapService.instance.lastFailure,
        )) {
          AnalyticsService.instance.trackPurchaseFailed(
            tier: tier.name,
            method: storeMethod,
            reason: 'switched_to_sbp',
          );
          // Российская карта в Google Play часто не проходит, а СБП этому
          // человеку уже предложена на выбор: следующее нажатие сработает.
          setState(() => _androidMode = PaymentMode.sbp);
          AppToast.show(
            context,
            appL10n.payErrorSwitchedToSbp,
            type: AppToastType.error,
          );
        } else if (result == PurchaseResult.productNotFound) {
          AnalyticsService.instance.trackPurchaseFailed(
            tier: tier.name,
            method: storeMethod,
            reason: 'product_not_found',
          );
          // Тарифы уже запрошены заново (с повторами): «подождите» не поможет.
          AppToast.show(
            context,
            _purchaseErrorText(PurchaseResult.storeUnavailable),
            type: AppToastType.error,
          );
        } else {
          AnalyticsService.instance.trackPurchaseFailed(
            tier: tier.name,
            method: storeMethod,
            reason: result == PurchaseResult.storeUnavailable
                ? 'store_unavailable'
                : failure.name,
          );
          AppToast.show(
            context,
            _purchaseErrorText(result),
            type: AppToastType.error,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.show(
          context,
          appL10n.payErrorUnexpected,
          type: AppToastType.error,
        );
      }
    }
  }

  Future<void> _openLava() async {
    if (_isLoading || !_lavaLive || (!kIsWeb && !_androidSbp)) return;
    setState(() => _isLoading = true);
    try {
      final result = await PremiumPlansSheet.openLava(context);
      if (mounted && result != null) Navigator.of(context).pop(result);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Оплата через СБП — на сайте и в Android-приложении. Нужен вход: покупка
  /// привязывается к аккаунту и работает на всех устройствах. Пока платёжка
  /// не подключена — заглушка: почта для письма о запуске оплаты.
  Future<void> _handleSbpPayment() async {
    final catalog = _catalog;
    if (catalog == null || _isLoading || (!kIsWeb && !_androidSbp)) return;
    HapticFeedbackHelper.select();
    final tier = _selectedTier;
    setState(() => _isLoading = true);
    try {
      if (!AuthService.instance.hasServerSession) {
        final signedIn = await AuthModalSheet.show(context);
        if (!mounted || signedIn != true) return;
      }
      // The test sign-in has no server session: payment needs a real account.
      if (!AuthService.instance.hasServerSession) {
        AppToast.show(
          context,
          appL10n.webPayNeedsAccount,
          type: AppToastType.error,
        );
        return;
      }
      AnalyticsService.instance.trackPurchaseStarted(
        tier: tier.name,
        method: 'sbp',
        source: widget.source,
      );
      final result = await showWebPaymentDialog(
        context: context,
        tier: tier,
        live: _sbpLive,
        fromOnboarding: widget.fromOnboarding,
        expectedPriceRub: catalog.amount(tier),
      );
      if (!mounted || result == null) return;
      if (result.priceChanged) {
        setState(() => _catalog = null);
        await _loadSbpAvailability();
        if (mounted) AppToast.show(context, appL10n.premiumOfferChanged);
        return;
      }
      if (result.opened) {
        AnalyticsService.instance.trackSbpCheckoutOpened(
          tier: tier.name,
          priceRub: catalog.amount(tier),
        );
        // Android checks the pending order when returning from the browser.
        if (!kIsWeb) Navigator.of(context).pop(PremiumPlansResult.webPayment);
        return;
      }
      AppToast.show(
        context,
        appL10n.webPaySaved(result.email),
        type: AppToastType.success,
      );
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          appL10n.payErrorUnexpected,
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleRestore() async {
    if (_isLoading) return;
    HapticFeedbackHelper.tap();
    setState(() => _isLoading = true);
    try {
      if (!AuthService.instance.hasServerSession) {
        final signedIn = await AuthModalSheet.show(context);
        if (!mounted || signedIn != true) return;
      }
      final restored = await IapService.instance.restorePurchases();
      AnalyticsService.instance.trackPurchaseRestored(success: restored);
      if (!mounted) return;
      if (restored) {
        Navigator.of(context).pop(PremiumPlansResult.purchased);
      } else {
        AppToast.show(
          context,
          IapService.instance.restoreFailureMessage,
          type: AppToastType.normal,
        );
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          appL10n.payErrorUnexpected,
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _getPrice(PremiumTier tier) {
    // Через СБП (сайт и Android) — рубли. В магазине — цена магазина
    // (валюта покупателя); пока её нет — заглушка на месте цены (null).
    if (kIsWeb || _androidSbp) {
      final catalog = _catalog;
      return catalog == null ? null : '${catalog.amount(tier)} ₽';
    }
    return IapService.instance.storePrice(tier);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final sbpPay = kIsWeb ? CountryConfig.current.hasWebPayments : _androidSbp;
    final store = isIOS
        ? appL10n.paywallStoreApple
        : appL10n.paywallStoreGoogle;
    final detailColor = colors.primaryText.withValues(alpha: 0.7);
    final trial = _storeShown
        ? IapService.instance.storeOffer(_selectedTier)
        : null;
    final trialPrice = trial?.hasTrial == true ? trial!.renewalPrice : null;
    final missingPrice =
        _storeShown &&
        !IapService.instance.hasProductFor(_selectedTier) &&
        !IapService.instance.hasDeliveredProduct(_selectedTier);
    final loadingPrice =
        (sbpPay && _loadingCatalog) ||
        (missingPrice &&
            (_pricesLoading || IapService.instance.loadingProducts));
    final reloadPrice =
        (sbpPay && _catalog == null) || (missingPrice && _pricesIncomplete);
    final buttonLabel = loadingPrice
        ? appL10n.paywallLoadingPrice
        : reloadPrice
        ? appL10n.paywallReloadPrice
        : _androidMode == PaymentMode.unavailable
        ? appL10n.paymentRegionUnavailable
        : sbpPay
        ? appL10n.webPayButton
        : kIsWeb
        ? appL10n.webPaymentSoon
        : trialPrice != null
        ? appL10n.premiumTrialButton
        : appL10n.paywallSubscribe;

    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    final title = Semantics(
      header: true,
      child: Text(
        appL10n.premiumPlansTitle,
        style: TextStyle(
          fontFamily: 'Onest',
          fontSize: largeText ? 22 : 26,
          height: 1.15,
          fontWeight: FontWeight.w700,
          color: colors.primaryText,
        ),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(
          LogicalKeyboardKey.escape,
          includeRepeats: false,
        ): () {
          if (!_isLoading && ModalRoute.of(context)?.isCurrent != false) {
            Navigator.of(context).maybePop();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: PopScope<PremiumPlansResult>(
          canPop: !_isLoading,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.sizeOf(context).height * 0.92,
            ),
            child: Material(
              color: colors.cardBackground,
              clipBehavior: Clip.antiAlias,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppDimensions.radiusExtraLarge),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    4,
                    AppDimensions.screenPadding,
                    AppDimensions.spacingXXL,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragEnd: _isLoading
                            ? null
                            : (details) {
                                if ((details.primaryVelocity ?? 0) > 250) {
                                  Navigator.of(context).maybePop();
                                }
                              },
                        child: SizedBox(
                          height: 28,
                          child: Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: colors.primaryText.withValues(
                                  alpha: 0.18,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                      title,
                      const SizedBox(height: AppDimensions.spacingXXL),
                      if (_androidModes.length > 1) ...[
                        _buildMethodSelector(colors),
                        const SizedBox(height: AppDimensions.spacingL),
                      ],
                      _buildTierCard(
                        tier: PremiumTier.threeMonths,
                        title: kIsWeb || _androidSbp
                            ? appL10n.webQuarter
                            : appL10n.paywallPlanQuarter,
                        price: _getPrice(PremiumTier.threeMonths),
                        period: kIsWeb || _androidSbp
                            ? null
                            : appL10n.paywallEveryQuarter,
                        badge: appL10n.paywallBadgeBest,
                        colors: colors,
                      ),
                      if (!kIsWeb || sbpPay) ...[
                        const SizedBox(height: AppDimensions.spacingM),
                        _buildTierCard(
                          tier: PremiumTier.weekly,
                          title: kIsWeb || _androidSbp
                              ? appL10n.webWeek
                              : appL10n.paywallPlanWeek,
                          price: _getPrice(PremiumTier.weekly),
                          period: kIsWeb || _androidSbp
                              ? null
                              : appL10n.paywallEveryWeek,
                          colors: colors,
                        ),
                      ],
                      const SizedBox(height: AppDimensions.spacingM),
                      _buildReferralCard(colors),
                      const SizedBox(height: AppDimensions.spacingXXL),
                      if (reloadPrice && !loadingPrice && !_isLoading) ...[
                        InlineLoadError(
                          key: const ValueKey('premium-price-load-error'),
                          message: appL10n.paywallPriceUnavailable,
                        ),
                        const SizedBox(height: AppDimensions.spacingM),
                      ],
                      if (!PaywallButtons.managed)
                        PaywallNoticeButton(enabled: !_isLoading),
                      PremiumPressFeedback(
                        enabled:
                            !_isLoading &&
                            !loadingPrice &&
                            !_androidUnresolved &&
                            _androidMode != PaymentMode.unavailable &&
                            !(kIsWeb && !sbpPay),
                        child: ElevatedButton(
                          key: const ValueKey('premium-plans-purchase'),
                          onPressed:
                              _isLoading ||
                                  loadingPrice ||
                                  _androidUnresolved ||
                                  _androidMode == PaymentMode.unavailable ||
                                  (kIsWeb && !sbpPay)
                              ? null
                              : reloadPrice
                              ? (sbpPay
                                    ? _loadSbpAvailability
                                    : _loadStorePrices)
                              : sbpPay
                              ? _handleSbpPayment
                              : () => _handlePurchase(trial),
                          style: paywallButtonStyle(
                            background: colors.accent,
                            foreground: AppColors.white,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : Text(
                                  buttonLabel,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Onest',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingL),
                      // Renewal or a one-off payment is visible alongside the CTA.
                      Text(
                        trialPrice != null
                            ? appL10n.premiumTrialTerms(trialPrice, store)
                            : kIsWeb
                            ? (sbpPay
                                  ? appL10n.webPayInfo
                                  : appL10n.webPaymentInfo)
                            : (sbpPay
                                  ? appL10n.sbpPayInfoApp
                                  : appL10n.paywallRenewal(store)),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: detailColor,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingS),
                      if (!PaywallButtons.managed && sbpPay && _lavaLive)
                        _buildLink(appL10n.lavaSubscribe, _openLava, colors),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppDimensions.spacingXS,
                        children: [
                          if (sbpPay)
                            _buildLink(
                              appL10n.webPayTariffs,
                              () => _open(CountryConfig.current.tariffsUrl),
                              colors,
                            ),
                          if (CountryConfig.current.termsUrl.isNotEmpty)
                            _buildLink(
                              appL10n.paywallTerms,
                              () => _open(CountryConfig.current.termsUrl),
                              colors,
                            ),
                          if (CountryConfig.current.privacyUrl.isNotEmpty)
                            _buildLink(
                              appL10n.paywallPrivacy,
                              () => _open(CountryConfig.current.privacyUrl),
                              colors,
                            ),
                          if (!kIsWeb && !sbpPay)
                            _buildLink(
                              appL10n.paywallRestore,
                              _handleRestore,
                              colors,
                            ),
                        ],
                      ),
                    ],
                  ),
                ).withScrollFade(backgroundColor: colors.cardBackground),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Widget _buildLink(String label, VoidCallback onTap, AppThemeColors colors) {
    return PremiumPressFeedback(
      enabled: !_isLoading,
      child: TextButton(
        onPressed: _isLoading ? null : onTap,
        style: TextButton.styleFrom(
          foregroundColor: colors.primaryText.withValues(alpha: 0.7),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          textStyle: const TextStyle(fontFamily: 'Onest', fontSize: 13),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  /// Russian Google Play builds offer SBP and Play; the resolver owns eligibility.
  Widget _buildMethodSelector(AppThemeColors colors) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.gray,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final mode in _androidModes)
              Expanded(
                child: Semantics(
                  selected: _androidMode == mode,
                  child: PremiumPressFeedback(
                    enabled: !_isLoading,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              HapticFeedbackHelper.tap();
                              setState(() => _androidMode = mode);
                              if (mode == PaymentMode.storeBilling) {
                                _loadStorePrices();
                              }
                            },
                      style: TextButton.styleFrom(
                        foregroundColor: _androidMode == mode
                            ? colors.accent
                            : colors.primaryText.withValues(alpha: 0.7),
                        backgroundColor: _androidMode == mode
                            ? colors.cardBackground
                            : Colors.transparent,
                        minimumSize: const Size.fromHeight(48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.buttonRadius,
                          ),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(
                        mode == PaymentMode.sbp
                            ? appL10n.paywallMethodSbp
                            : appL10n.paywallStoreGoogle,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTierCard({
    required PremiumTier tier,
    required String title,
    required String? price,
    String? period,
    String? badge,
    required AppThemeColors colors,
  }) => PremiumPlanCard(
    key: ValueKey('premium-plan-${tier.name}'),
    title: title,
    price: price,
    period: period,
    badge: badge,
    selected: _selectedTier == tier,
    onTap: _isLoading
        ? null
        : () {
            HapticFeedbackHelper.tap();
            setState(() => _selectedTier = tier);
          },
  );

  Widget _buildReferralCard(AppThemeColors colors) {
    final l10n = appL10n;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.cardBackground,
      elevation: 0,
      child: ListTile(
        key: const ValueKey('premium-plans-referral-button'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          side: BorderSide(color: colors.divider),
        ),
        leading: Icon(Icons.card_giftcard_rounded, color: colors.accent),
        title: Text(l10n.referralPlansTitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: _isLoading
            ? null
            : () async {
                final premium = PremiumService.instance;
                final wasPremium = premium.isPremium;
                final claimed = await PromoCodeSheet.show(context);
                if (mounted &&
                    premium.isPremium &&
                    (claimed == true || !wasPremium)) {
                  Navigator.of(context).pop(PremiumPlansResult.referral);
                }
              },
      ),
    );
  }
}
