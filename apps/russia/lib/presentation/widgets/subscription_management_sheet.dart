import 'package:flutter/material.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/lava_subscription.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/premium_banner_card.dart'
    show PremiumBannerArtwork;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/app_toast.dart';
import 'package:url_launcher/url_launcher.dart';

class LavaManagement extends StatefulWidget {
  const LavaManagement({super.key, this.fallback});
  // A grant or store purchase may extend access beyond a renewing contract.
  // In that case the main Premium source alone cannot tell us who bills it.
  final Widget? fallback;

  @override
  State<LavaManagement> createState() => _LavaManagementState();
}

class _LavaManagementState extends State<LavaManagement> {
  final _owner = AuthService.instance.accountRevision;
  bool _loading = true;
  bool _stopping = false;
  bool _discovered = false;
  bool _unconfirmed = false;
  LavaPlan? _plan;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  bool get _sameOwner => _owner == AuthService.instance.accountRevision;

  Future<void> _refresh({String? cancel}) async {
    if (!_sameOwner || _stopping) return;
    setState(() {
      _loading = true;
      _stopping = cancel != null;
    });
    LavaPlan? result;
    try {
      result = await LavaSubscription.manage(cancel: cancel);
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
      _loading = _stopping = false;
      if (_plan != null) {
        _discovered = true;
        _unconfirmed = false;
      } else if (cancel != null) {
        _unconfirmed = true;
      }
    });
    if (cancel != null && _plan?.renewing == false) {
      HapticFeedbackHelper.success();
    }
  }

  String _date(DateTime date) {
    final locale = appL10n.localeName;
    return DateFormat(
      locale == 'en' ? 'MMM d, yyyy' : 'd MMMM yyyy',
      locale,
    ).format(date);
  }

  Future<void> _confirm(LavaPlan plan) async {
    if (_loading || !_sameOwner) return;
    HapticFeedbackHelper.select();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.of(ctx).cardBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          appL10n.lavaConfirm,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        content: Text(appL10n.lavaRetain(_date(plan.expiresAt))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appL10n.lavaKeep),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.of(ctx).red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(appL10n.lavaConfirmAction),
          ),
        ],
      ),
    );
    if (!mounted ||
        !_sameOwner ||
        confirmed != true ||
        _loading ||
        _plan != plan) {
      return;
    }
    await _refresh(cancel: plan.reference);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final plan = _sameOwner ? _plan : null;
    if (widget.fallback != null && !_discovered && plan == null) {
      return widget.fallback!;
    }
    final renewing = plan?.renewing == true;
    final title = _loading
        ? (_stopping ? appL10n.lavaStopping : appL10n.lavaChecking)
        : plan == null
        ? (_unconfirmed ? appL10n.lavaUnconfirmed : appL10n.lavaErrorTitle)
        : renewing
        ? appL10n.lavaOn
        : appL10n.lavaOff;
    final rate = plan == null
        ? ''
        : NumberFormat.currency(
            locale: appL10n.localeName,
            symbol: '₽',
            decimalDigits: plan.amount % 1 == 0 ? 0 : 2,
          ).format(plan.amount);
    final description = plan == null
        ? appL10n.lavaUnknown
        : !renewing
        ? appL10n.lavaRetain(_date(plan.expiresAt))
        : [
            plan.period == 'MONTHLY'
                ? appL10n.lavaMonthly(rate)
                : appL10n.lavaPeriod(
                    rate,
                    plan.period == 'PERIOD_90_DAYS' ? 90 : 180,
                  ),
            if (plan.expiresAt.isAfter(DateTime.now()))
              appL10n.lavaNext(
                DateFormat.yMd(appL10n.localeName).format(plan.expiresAt),
              ),
          ].join('\n');
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: plan == null && !_loading
                        ? colors.redLight
                        : renewing
                        ? colors.accentSurface10
                        : colors.homeGreenSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _loading
                      ? const SizedBox.square(
                          dimension: 19,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          plan == null
                              ? Icons.info_outline_rounded
                              : renewing
                              ? Icons.autorenew_rounded
                              : Icons.check_rounded,
                          size: 23,
                          color: plan == null
                              ? colors.red
                              : renewing
                              ? colors.accent
                              : colors.green,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (!_loading) ...[
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: TextStyle(
                            color: colors.primaryText.withValues(alpha: .74),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (!_loading && (plan == null || renewing)) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: !_sameOwner
                    ? null
                    : plan == null
                    ? _refresh
                    : () => _confirm(plan),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: colors.background,
                  foregroundColor: plan == null
                      ? colors.accent
                      : colors.primaryText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(
                  plan == null ? appL10n.lavaRetry : appL10n.lavaStop,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SubscriptionManagementSheet extends StatefulWidget {
  const SubscriptionManagementSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedbackHelper.tap();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.of(context).background,
      useSafeArea: true,
      builder: (_) => const SubscriptionManagementSheet(),
    );
  }

  @override
  State<SubscriptionManagementSheet> createState() =>
      _SubscriptionManagementSheetState();
}

class _SubscriptionManagementSheetState
    extends State<SubscriptionManagementSheet> {
  bool _isRestoring = false;
  bool get _lava => PremiumService.instance.purchaseStore == 'lava';

  /// Данные форматирования дат для языка приложения: до загрузки дату
  /// показываем цифрами (это работает без локальных данных).
  bool _dateLocaleReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    initializeDateFormatting(language).then((_) {
      if (mounted && !_dateLocaleReady) {
        setState(() => _dateLocaleReady = true);
      }
    });
  }

  String _formatExpiry(DateTime expiresAt) {
    final language = Localizations.localeOf(context).languageCode;
    if (!_dateLocaleReady) {
      return DateFormat('dd.MM.yyyy HH:mm').format(expiresAt);
    }
    return DateFormat('d MMMM yyyy, HH:mm', language).format(expiresAt);
  }

  /// Стор, где оформлена подписка (по данным сервера, а не по платформе:
  /// премиум из App Store виден и на Android, и на сайте). Lava ведётся отдельно.
  String? get _store {
    final source = PremiumService.instance.purchaseStore;
    return source == 'appstore' || source == 'googleplay' ? source : null;
  }

  Future<void> _openStoreSubscriptionSettings() async {
    HapticFeedbackHelper.select();
    Uri uri;

    if (_store == 'appstore') {
      // Apple Subscriptions management deep-link
      uri = Uri.parse('https://apps.apple.com/account/subscriptions');
    } else {
      // Google Play Subscriptions management deep-link
      uri = Uri.parse(
        'https://play.google.com/store/account/subscriptions?package=ru.pdd.pdd_app',
      );
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        // Fallback for Google Play web
        await launchUrl(
          Uri.parse('https://play.google.com/store/account/subscriptions'),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      debugPrint('Failed to open subscription url: $e');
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
    final expiresAt = PremiumService.instance.expiresAt;
    final store = _store;
    final isIOS = store == 'appstore';

    final dateStr = expiresAt != null
        ? _formatExpiry(expiresAt.toLocal())
        : appL10n.subscriptionNoExpiry;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    const greenAccent = Color(0xFF2BC280);
    final greenSurface = isDark
        ? const Color(0xFF162B1D)
        : const Color(0xFFE8F8F0);

    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_lava)
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    const ExcludeSemantics(
                      child: SizedBox(
                        width: 164,
                        height: 100,
                        child: PremiumBannerArtwork(
                          isPremium: true,
                          centered: true,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: Tooltip(
                        message: appL10n.close,
                        child: AppChromeIconButton(
                          icon: Icons.close_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                  ],
                )
              else
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: greenSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      size: 32,
                      color: greenAccent,
                    ),
                  ),
                ),
              const SizedBox(height: 14),

              // 3. Title & Expiration Info
              Text(
                appL10n.subscriptionActiveTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                  fontFamily: 'Onest',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                appL10n.subscriptionValidUntil(dateStr),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.primaryText.withValues(alpha: .68),
                  fontFamily: 'Onest',
                ),
              ),
              const SizedBox(height: 20),

              if (_lava)
                const LavaManagement()
              else ...[
                // 4. Features Status Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.divider.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildFeatureItem(
                        icon: Icons.all_inclusive_rounded,
                        title: appL10n.subscriptionPerkFeedTitle,
                        description: appL10n.subscriptionPerkFeedDescription,
                        accentColor: greenAccent,
                        surfaceColor: greenSurface,
                        colors: colors,
                      ),
                      const SizedBox(height: 12),
                      _buildFeatureItem(
                        icon: Icons.auto_awesome_rounded,
                        title: appL10n.subscriptionPerkAiTitle,
                        description: appL10n.subscriptionPerkAiDescription,
                        accentColor: greenAccent,
                        surfaceColor: greenSurface,
                        colors: colors,
                      ),
                      const SizedBox(height: 12),
                      _buildFeatureItem(
                        icon: Icons.record_voice_over_rounded,
                        title: appL10n.subscriptionPerkVoiceTitle,
                        description: appL10n.subscriptionPerkVoiceDescription,
                        accentColor: greenAccent,
                        surfaceColor: greenSurface,
                        colors: colors,
                      ),
                      const SizedBox(height: 12),
                      _buildFeatureItem(
                        icon: Icons.sports_esports_rounded,
                        title: appL10n.paywallFeatureGame,
                        description: appL10n.subscriptionPerkGameDescription,
                        accentColor: greenAccent,
                        surfaceColor: greenSurface,
                        colors: colors,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 5. How to cancel explanation
                LavaManagement(
                  fallback: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.cardBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.divider.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: colors.secondaryText,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            store == null
                                ? appL10n.premiumOneTimeInfo(dateStr)
                                : isIOS
                                ? appL10n.subscriptionCancelInfoApple(dateStr)
                                : appL10n.subscriptionCancelInfoGoogle(dateStr),
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: colors.secondaryText,
                              fontFamily: 'Onest',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 6. Action Button: Manage in App Store / Google Play
                if (store != null)
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _openStoreSubscriptionSettings,
                      icon: Icon(
                        isIOS ? Icons.apple_rounded : Icons.shop_rounded,
                        size: 20,
                      ),
                      label: Text(
                        isIOS
                            ? appL10n.subscriptionManageAppStore
                            : appL10n.subscriptionManageGooglePlay,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                          fontFamily: 'Onest',
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: greenAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
              ],
              if (!_lava) const SizedBox(height: 12),

              // 7. Restore & Support (покупки магазинов восстанавливаются
              // только в приложениях; на сайте статус приходит с аккаунтом).
              if (!_lava && IapService.instance.supportsStoreBilling)
                Center(
                  child: TextButton(
                    onPressed: _isRestoring ? null : _handleRestore,
                    child: _isRestoring
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            appL10n.restorePurchases,
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.secondaryText,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
    required Color accentColor,
    required Color surfaceColor,
    required AppThemeColors colors,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: accentColor, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
              Text(
                description,
                style: TextStyle(fontSize: 11.5, color: colors.secondaryText),
              ),
            ],
          ),
        ),
        Icon(Icons.check_circle_rounded, color: colors.green, size: 18),
      ],
    );
  }
}
