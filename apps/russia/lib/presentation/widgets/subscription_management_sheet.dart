import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/lava_subscription.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/app_toast.dart';
import 'package:pdd_app/presentation/widgets/premium_banner_card.dart'
    show PremiumBannerArtwork;
import 'package:pdd_app/presentation/widgets/premium_motion.dart';
import 'package:url_launcher/url_launcher.dart';

String _formatSubscriptionDate(
  DateTime date,
  String locale, {
  bool localeReady = true,
}) {
  if (!localeReady && !DateFormat.localeExists(locale)) {
    return DateFormat('dd.MM.yyyy').format(date);
  }
  final formatted = DateFormat(
    locale == 'en' ? 'MMM d, yyyy' : 'd MMMM yyyy',
    locale,
  ).format(date);
  // Keep day and month together when wrapping inside narrow cards.
  return formatted.replaceFirst(' ', '\u00A0');
}

String _formatLavaRate(LavaPlan plan, String locale) {
  final price = NumberFormat.currency(
    locale: locale,
    symbol: plan.currency == 'USD' ? r'$' : '₽',
    decimalDigits: plan.currency == 'RUB' && plan.amount % 1 == 0 ? 0 : 2,
  ).format(plan.amount);
  return plan.period == 'MONTHLY'
      ? appL10n.lavaMonthly(price)
      : appL10n.lavaPeriod(price, plan.period == 'PERIOD_90_DAYS' ? 90 : 180);
}

AnimationStyle _sheetMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? AnimationStyle.noAnimation
    : const AnimationStyle(
        duration: PremiumMotion.sheetOpen,
        reverseDuration: PremiumMotion.sheetClose,
      );

class LavaManagement extends StatefulWidget {
  const LavaManagement({
    super.key,
    this.fallback,
    this.showRateWhenRenewing = true,
    this.showDateWhenOff = true,
    this.hasOtherStore = false,
    this.onPlanChanged,
    this.onConfirmingChanged,
    this.onCloseSheet,
    this.onOpenSupport,
  });

  // A grant or store purchase may extend access beyond a renewing contract.
  // In that case the main Premium source alone cannot tell us who bills it.
  final Widget? fallback;

  /// When embedded below the Premium pass card showing the rate, avoid
  /// repeating the tariff line inside the status card.
  final bool showRateWhenRenewing;

  /// When embedded below the Premium pass card showing the expiry date, avoid
  /// repeating the same date inside the cancelled status card.
  final bool showDateWhenOff;
  final bool hasOtherStore;

  /// Notifies an enclosing sheet when the verified Lava plan or loading state
  /// changes so the header pass stays in sync without duplicating details.
  final void Function(LavaPlan? plan, bool loading)? onPlanChanged;

  /// Notifies an enclosing sheet when the user enters or leaves the inline
  /// cancellation confirmation step.
  final ValueChanged<bool>? onConfirmingChanged;

  /// Optional close callback when embedded inside a modal bottom sheet.
  final VoidCallback? onCloseSheet;

  /// Optional override for opening Support chat when status lookup fails.
  final VoidCallback? onOpenSupport;

  @override
  State<LavaManagement> createState() => _LavaManagementState();
}

class _LavaManagementState extends State<LavaManagement> {
  final _owner = AuthService.instance.accountRevision;
  bool _loading = true;
  bool _stopping = false;
  bool _discovered = false;
  bool _confirmedAbsent = false;
  bool _unconfirmed = false;
  bool _dateLocaleReady = false;
  LavaPlan? _plan;
  LavaPlan? _confirmingPlan;

  @override
  void initState() {
    super.initState();
    _refresh(initial: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = appL10n.localeName;
    if (DateFormat.localeExists(locale)) {
      _dateLocaleReady = true;
    } else {
      initializeDateFormatting(locale).then((_) {
        if (mounted && !_dateLocaleReady) {
          setState(() => _dateLocaleReady = true);
        }
      });
    }
  }

  bool get _sameOwner => _owner == AuthService.instance.accountRevision;

  void _notifyParent() {
    widget.onPlanChanged?.call(_sameOwner ? _plan : null, _loading);
  }

  void _setConfirming(LavaPlan? plan) {
    final wasConfirming = _confirmingPlan != null;
    final isConfirming = plan != null;
    setState(() => _confirmingPlan = plan);
    if (wasConfirming != isConfirming) {
      widget.onConfirmingChanged?.call(isConfirming);
    }
  }

  Future<void> _refresh({String? cancel, bool initial = false}) async {
    if (!_sameOwner || _stopping) return;
    final wasConfirming = _confirmingPlan != null;
    if (!initial) {
      setState(() {
        _loading = true;
        _stopping = cancel != null;
        _confirmingPlan = null;
      });
      if (wasConfirming) widget.onConfirmingChanged?.call(false);
      _notifyParent();
    }
    LavaPlan? result;
    bool confirmed = false;
    try {
      result = await LavaSubscription.manage(cancel: cancel);
      confirmed = true;
    } catch (_) {
      // An ambiguous DELETE is never retried. The next action only reads.
    }
    if (!mounted) return;
    setState(() {
      final expired =
          result != null &&
          !result.renewing &&
          !result.expiresAt.isAfter(DateTime.now());
      _plan = _sameOwner && !expired ? result : null;
      _confirmedAbsent = _sameOwner && confirmed && _plan == null;
      _loading = _stopping = false;
      if (_plan != null) {
        _discovered = true;
        _unconfirmed = false;
      } else if (cancel != null) {
        _unconfirmed = true;
      }
    });
    _notifyParent();
    if (cancel != null && _plan?.renewing == false) {
      HapticFeedbackHelper.success();
    }
  }

  String _date(DateTime date) => _formatSubscriptionDate(
    date,
    appL10n.localeName,
    localeReady: _dateLocaleReady,
  );

  void _openConfirm(LavaPlan plan) {
    if (_loading || !_sameOwner) return;
    HapticFeedbackHelper.select();
    _setConfirming(plan);
  }

  void _dismissConfirm() {
    if (_confirmingPlan == null) return;
    HapticFeedbackHelper.tap();
    _setConfirming(null);
  }

  Future<void> _confirmCancel(LavaPlan plan) async {
    if (!_sameOwner || _loading || _plan != plan) {
      _setConfirming(null);
      return;
    }
    HapticFeedbackHelper.select();
    await _refresh(cancel: plan.reference);
  }

  void _openSupport() {
    HapticFeedbackHelper.tap();
    final override = widget.onOpenSupport;
    if (override != null) {
      override();
      return;
    }
    final navigator = Navigator.of(context);
    if (widget.onCloseSheet != null) {
      navigator.pop();
    }
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const SupportChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final plan = _sameOwner ? _plan : null;
    if (widget.fallback != null &&
        !_loading &&
        !_discovered &&
        _confirmedAbsent) {
      return widget.fallback!;
    }

    final confirmingPlan =
        !_loading && plan != null && _confirmingPlan == plan && plan.renewing
        ? plan
        : null;
    if (confirmingPlan != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _dismissConfirm();
        },
        child: _LavaCancelConfirmView(
          expiryDate: _date(confirmingPlan.expiresAt),
          embeddedInSheet: widget.onConfirmingChanged != null,
          onKeep: _dismissConfirm,
          onConfirm: () => _confirmCancel(confirmingPlan),
          onClose: widget.onCloseSheet ?? _dismissConfirm,
        ),
      );
    }

    final renewing = plan?.renewing == true;
    final title = _loading
        ? (_stopping ? appL10n.lavaStopping : appL10n.lavaChecking)
        : plan == null
        ? (_unconfirmed ? appL10n.lavaUnconfirmed : appL10n.lavaErrorTitle)
        : renewing
        ? appL10n.lavaOn
        : appL10n.lavaOff;

    final String? description;
    if (_loading) {
      description = null;
    } else if (plan == null) {
      description = appL10n.lavaUnknown;
    } else if (!renewing) {
      description = widget.showDateWhenOff
          ? appL10n.lavaRetain(_date(plan.expiresAt))
          : widget.hasOtherStore
          ? 'Lava.top'
          : appL10n.subscriptionNoRenewalNote;
    } else {
      final parts = <String>[
        if (widget.showRateWhenRenewing)
          _formatLavaRate(plan, appL10n.localeName),
        if (plan.expiresAt.isAfter(DateTime.now()))
          appL10n.lavaNext(_date(plan.expiresAt)),
      ];
      description = parts.isEmpty ? null : parts.join('\n');
    }

    final statusColor = plan == null && !_loading
        ? colors.red
        : renewing
        ? colors.accent
        : colors.green;

    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusSurface(
            loading: _loading,
            indicatorColor: statusColor,
            title: title,
            description: description,
          ),
          if (!_loading && (plan == null || renewing)) ...[
            const SizedBox(height: AppDimensions.spacingM),
            _SheetActionButton(
              label: plan == null ? appL10n.lavaRetry : appL10n.lavaStop,
              tone: plan == null
                  ? _SheetButtonTone.primary
                  : _SheetButtonTone.neutral,
              onPressed: !_sameOwner
                  ? null
                  : plan == null
                  ? _refresh
                  : () => _openConfirm(plan),
            ),
            if (plan == null) ...[
              const SizedBox(height: 10),
              _SheetActionButton(
                label: appL10n.subscriptionSupportAction,
                tone: _SheetButtonTone.neutral,
                onPressed: _openSupport,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class SubscriptionManagementSheet extends StatefulWidget {
  const SubscriptionManagementSheet({
    super.key,
    @visibleForTesting this.testPurchaseStore,
    @visibleForTesting this.testExpiresAt,
    @visibleForTesting this.useTestOverrides = false,
    @visibleForTesting this.launchSubscription,
  });

  final String? testPurchaseStore;
  final DateTime? testExpiresAt;
  final bool useTestOverrides;
  final Future<bool> Function(Uri, LaunchMode)? launchSubscription;

  static Future<void> show(BuildContext context) {
    HapticFeedbackHelper.tap();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.52),
      sheetAnimationStyle: _sheetMotion(context),
      constraints: BoxConstraints(
        maxWidth: 600,
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      builder: (_) => const SubscriptionManagementSheet(),
    );
  }

  @override
  State<SubscriptionManagementSheet> createState() =>
      _SubscriptionManagementSheetState();
}

class _SubscriptionManagementSheetState
    extends State<SubscriptionManagementSheet> {
  static const _lavaKey = ValueKey('subscription-lava-management');

  bool _isRestoring = false;
  bool _dateLocaleReady = false;
  LavaPlan? _lavaPlan;
  bool _lavaLoading = true;
  bool _confirmingLava = false;

  String? get _purchaseStore => widget.useTestOverrides
      ? widget.testPurchaseStore
      : PremiumService.instance.purchaseStore;

  DateTime? get _expiresAt => widget.useTestOverrides
      ? widget.testExpiresAt
      : PremiumService.instance.expiresAt;

  bool get _lava => _purchaseStore == 'lava';

  Set<String> get _stores {
    if (!widget.useTestOverrides) {
      return PremiumService.instance.subscriptionStores;
    }
    final source = _purchaseStore;
    return {if (source == 'appstore' || source == 'googleplay') source!};
  }

  void _onPremiumChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    PremiumService.instance.addListener(_onPremiumChanged);
  }

  @override
  void dispose() {
    PremiumService.instance.removeListener(_onPremiumChanged);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (DateFormat.localeExists(language)) {
      _dateLocaleReady = true;
    } else {
      initializeDateFormatting(language).then((_) {
        if (mounted && !_dateLocaleReady) {
          setState(() => _dateLocaleReady = true);
        }
      });
    }
  }

  void _onLavaStateChanged(LavaPlan? plan, bool loading) {
    if (!mounted) return;
    if (_lavaPlan == plan && _lavaLoading == loading) return;
    setState(() {
      _lavaPlan = plan;
      _lavaLoading = loading;
    });
  }

  void _onConfirmingChanged(bool confirming) {
    if (!mounted || _confirmingLava == confirming) return;
    setState(() => _confirmingLava = confirming);
  }

  Future<void> _openStoreSubscriptionSettings(String store) async {
    HapticFeedbackHelper.select();
    final apple = store == 'appstore';
    final uri = Uri.parse(
      apple
          ? 'https://apps.apple.com/account/subscriptions'
          : 'https://play.google.com/store/account/subscriptions?package=ru.pdd.pdd_app',
    );
    // The system's default browser can work even when opening an external
    // app is refused. Never send an Apple subscription to Google Play.
    for (final (target, mode) in [
      (uri, LaunchMode.externalApplication),
      (
        apple ? uri : uri.replace(queryParameters: const {}),
        LaunchMode.platformDefault,
      ),
    ]) {
      if (!mounted) return;
      try {
        final launch = widget.launchSubscription;
        if (await (launch == null
            ? launchUrl(target, mode: mode)
            : launch(target, mode))) {
          return;
        }
      } catch (_) {
        // Retry the same store and keep its manual instructions visible.
      }
    }
    if (mounted) {
      AppToast.show(
        context,
        apple
            ? appL10n.subscriptionStoreHintApple
            : appL10n.subscriptionStoreHintGoogle,
        type: AppToastType.error,
      );
    }
  }

  Future<void> _handleRestore() async {
    setState(() => _isRestoring = true);
    HapticFeedbackHelper.select();

    try {
      final restored = await IapService.instance.restorePurchases();
      if (mounted) {
        setState(() => _isRestoring = false);
        if (restored) {
          AppToast.show(
            context,
            appL10n.payRestoreSuccess,
            type: AppToastType.success,
          );
        } else {
          AppToast.show(
            context,
            IapService.instance.restoreFailureMessage,
            type: AppToastType.normal,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRestoring = false);
        AppToast.show(
          context,
          appL10n.payErrorUnexpected,
          type: AppToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final expiresAt = _expiresAt?.toLocal();
    final stores = _stores;
    final confirmed =
        widget.useTestOverrides || PremiumService.instance.storesConfirmed;

    final dateStr = expiresAt != null
        ? _formatSubscriptionDate(
            expiresAt,
            locale,
            localeReady: _dateLocaleReady,
          )
        : null;

    final activeLavaPlan = _lava && !_lavaLoading ? _lavaPlan : null;
    final lavaRenewingSameExpiry =
        activeLavaPlan != null &&
        activeLavaPlan.renewing &&
        (expiresAt == null ||
            DateUtils.isSameDay(expiresAt, activeLavaPlan.expiresAt));

    final passHeadline = lavaRenewingSameExpiry
        ? _formatLavaRate(activeLavaPlan, appL10n.localeName)
        : dateStr != null
        ? appL10n.subscriptionUntilDate(dateStr)
        : appL10n.subscriptionNoExpiry;

    final lavaWidget = LavaManagement(
      key: _lavaKey,
      showRateWhenRenewing: !lavaRenewingSameExpiry,
      showDateWhenOff: false,
      hasOtherStore: stores.isNotEmpty || !confirmed,
      onPlanChanged: _onLavaStateChanged,
      onConfirmingChanged: _onConfirmingChanged,
      onCloseSheet: () => Navigator.of(context).pop(),
      fallback: _lava
          ? null
          : stores.isNotEmpty
          ? const SizedBox.shrink()
          : _StatusSurface(
              indicatorColor: confirmed ? colors.green : colors.accent,
              title: confirmed
                  ? appL10n.subscriptionNoRenewalTitle
                  : appL10n.lavaErrorTitle,
              description: confirmed ? appL10n.subscriptionNoRenewalNote : null,
            ),
    );

    return _SheetContainer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_confirmingLava) ...[
            _SheetHeader(
              title: appL10n.premiumAccessTitle,
              onClose: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppDimensions.spacingL),
            _PremiumPassCard(headline: passHeadline),
            const SizedBox(height: AppDimensions.spacingM),
          ],
          lavaWidget,
          if (!_confirmingLava)
            for (final store in stores) ...[
              if (_lavaPlan != null || _lavaLoading || store != stores.first)
                const SizedBox(height: AppDimensions.spacingM),
              _StatusSurface(
                indicatorColor: colors.accent,
                leadingIcon: store == 'appstore'
                    ? Icons.apple_rounded
                    : Icons.shop_rounded,
                title: store == 'appstore' ? 'App Store' : 'Google Play',
                description: store == 'appstore'
                    ? appL10n.subscriptionStoreHintApple
                    : appL10n.subscriptionStoreHintGoogle,
              ),
              const SizedBox(height: AppDimensions.spacingM),
              _SheetActionButton(
                label: store == 'appstore'
                    ? appL10n.subscriptionManageAppStore
                    : appL10n.subscriptionManageGooglePlay,
                icon: store == 'appstore'
                    ? Icons.apple_rounded
                    : Icons.shop_rounded,
                tone: _SheetButtonTone.primary,
                onPressed: () => _openStoreSubscriptionSettings(store),
              ),
            ],
          if (!_confirmingLava &&
              !_lava &&
              IapService.instance.supportsStoreBilling) ...[
            const SizedBox(height: AppDimensions.spacingS),
            Center(
              child: TextButton(
                onPressed: _isRestoring ? null : _handleRestore,
                style: TextButton.styleFrom(
                  foregroundColor: colors.secondaryText,
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.buttonRadius,
                    ),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: _isRestoring
                    ? SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.secondaryText,
                        ),
                      )
                    : Text(appL10n.restorePurchases),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LavaCancelConfirmView extends StatelessWidget {
  const _LavaCancelConfirmView({
    required this.expiryDate,
    required this.embeddedInSheet,
    required this.onKeep,
    required this.onConfirm,
    required this.onClose,
  });

  final String expiryDate;
  final bool embeddedInSheet;
  final VoidCallback onKeep;
  final VoidCallback onConfirm;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (embeddedInSheet)
          _SheetHeader(title: appL10n.lavaConfirm, onClose: onClose)
        else
          Semantics(
            header: true,
            child: Text(
              appL10n.lavaConfirm,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.25,
                letterSpacing: -0.3,
                color: colors.primaryText,
              ),
            ),
          ),
        const SizedBox(height: 10),
        Text(
          appL10n.lavaRetain(expiryDate),
          style: TextStyle(
            fontSize: 15,
            height: 1.45,
            color: colors.primaryText.withValues(alpha: 0.72),
          ),
        ),
        SizedBox(height: embeddedInSheet ? AppDimensions.spacingXXL : 18),
        _SheetActionButton(
          label: appL10n.lavaKeep,
          tone: _SheetButtonTone.primary,
          onPressed: onKeep,
        ),
        const SizedBox(height: 10),
        _SheetActionButton(
          label: appL10n.lavaConfirmAction,
          tone: _SheetButtonTone.destructive,
          onPressed: onConfirm,
        ),
      ],
    );

    if (embeddedInSheet) return Semantics(liveRegion: true, child: content);

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spacingL),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          border: Border.all(
            color: colors.divider.withValues(alpha: colors.isDark ? 0.9 : 0.7),
          ),
        ),
        child: content,
      ),
    );
  }
}

class _SheetContainer extends StatelessWidget {
  const _SheetContainer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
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
            10,
            AppDimensions.screenPadding,
            AppDimensions.spacingXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.primaryText.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ).withScrollFade(backgroundColor: colors.cardBackground),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                height: 1.2,
                letterSpacing: -0.4,
                color: colors.primaryText,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Tooltip(
          message: appL10n.close,
          child: AppChromeIconButton(
            icon: Icons.close_rounded,
            backgroundColor: colors.gray,
            onTap: onClose,
          ),
        ),
      ],
    );
  }
}

class _PremiumPassCard extends StatelessWidget {
  const _PremiumPassCard({required this.headline});

  final String headline;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: AppColors.premiumLime,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final expandedText =
                MediaQuery.textScalerOf(context).scale(16) > 21;
            final showArt = !expandedText && width >= 280;
            final artWidth = (width * 0.35).clamp(92.0, 140.0);
            final textBlock = Padding(
              padding: EdgeInsets.fromLTRB(18, 18, showArt ? 8 : 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/images/premium/verified_lime.svg',
                        width: 17,
                        height: 17,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          appL10n.subscriptionStatusActive,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            color: AppColors.primaryText.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    headline,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: -0.35,
                      color: AppColors.primaryText,
                    ),
                  ),
                ],
              ),
            );

            if (!showArt) return textBlock;
            return Row(
              children: [
                Expanded(child: textBlock),
                SizedBox(
                  width: artWidth,
                  height: artWidth * 0.72,
                  child: const ExcludeSemantics(
                    child: IgnorePointer(
                      child: PremiumBannerArtwork(isPremium: true),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusSurface extends StatelessWidget {
  const _StatusSurface({
    required this.indicatorColor,
    required this.title,
    this.description,
    this.loading = false,
    this.leadingIcon,
  });

  final Color indicatorColor;
  final String title;
  final String? description;
  final bool loading;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final Widget leading;
    if (loading) {
      leading = SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          value: MediaQuery.disableAnimationsOf(context) ? 0.32 : null,
          color: colors.accent,
        ),
      );
    } else if (leadingIcon != null) {
      leading = Icon(leadingIcon, size: 19, color: colors.secondaryText);
    } else {
      leading = Container(
        width: 18,
        height: 18,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: indicatorColor.withValues(alpha: colors.isDark ? 0.2 : 0.16),
          shape: BoxShape.circle,
        ),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: indicatorColor,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        border: Border.all(
          color: colors.divider.withValues(alpha: colors.isDark ? 0.9 : 0.65),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.only(top: 1), child: leading),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          if (description != null && description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                description!,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.42,
                  color: colors.primaryText.withValues(alpha: 0.68),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _SheetButtonTone { primary, neutral, destructive }

class _SheetActionButton extends StatelessWidget {
  const _SheetActionButton({
    required this.label,
    required this.tone,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final _SheetButtonTone tone;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground) = switch (tone) {
      _SheetButtonTone.primary => (colors.accent, AppColors.white),
      _SheetButtonTone.neutral => (colors.gray, colors.primaryText),
      _SheetButtonTone.destructive => (
        colors.red.withValues(alpha: colors.isDark ? 0.18 : 0.12),
        colors.red,
      ),
    };

    return PremiumPressFeedback(
      enabled: onPressed != null,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          overlayColor: tone == _SheetButtonTone.destructive
              ? colors.red.withValues(alpha: 0.14)
              : null,
          elevation: 0,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Onest',
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
        child: icon == null
            ? Text(label, textAlign: TextAlign.center)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
      ),
    );
  }
}
