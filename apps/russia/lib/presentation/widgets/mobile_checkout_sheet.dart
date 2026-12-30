import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/mobile_checkout.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/inline_load_error.dart';
import 'package:pdd_app/presentation/widgets/paywall_notice_button.dart';
import 'package:pdd_app/presentation/widgets/premium_motion.dart';
import 'package:pdd_app/presentation/widgets/premium_plan_card.dart';
import 'package:url_launcher/url_launcher.dart';

class MobileCheckoutSheet extends StatefulWidget {
  const MobileCheckoutSheet({
    super.key,
    required this.checkout,
    required this.onPaid,
  });

  final MobileCheckout checkout;
  final VoidCallback onPaid;
  @override
  State<MobileCheckoutSheet> createState() => _MobileCheckoutSheetState();
}

class _MobileCheckoutSheetState extends State<MobileCheckoutSheet>
    with WidgetsBindingObserver {
  MobileCheckout get _session => widget.checkout;
  final _email = TextEditingController();
  final _promo = TextEditingController();
  bool _promoVisible = false;
  bool get _hasPromo => _promo.text.trim().isNotEmpty;
  final _field = GlobalKey<FormFieldState<String>>();
  CheckoutSnapshot? _snapshot;
  CheckoutOffer? _selected;
  Timer? _timer;
  bool _busy = false, _checking = false, _safari = false, _done = false;
  String? _error;
  int _polls = 0;

  @override
  void initState() {
    super.initState();
    final email = _session.owner.email.trim();
    if (_valid(email)) _email.text = email;
    WidgetsBinding.instance.addObserver(this);
    AuthService.instance.addListener(_ownerChanged);
    if (_session.current) {
      unawaited(_read());
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ownerChanged());
    }
  }

  bool _valid(String email) =>
      email.length <= 254 &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) &&
      !email.toLowerCase().endsWith('.local');

  void _ownerChanged() {
    if (_session.current || !mounted) return;
    _timer?.cancel();
    unawaited(_dismissSafari());
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    AuthService.instance.removeListener(_ownerChanged);
    _email.dispose();
    _promo.dispose();
    super.dispose();
  }

  bool get _here => mounted && !_done && _session.current;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _timer?.cancel();
    } else if (_snapshot?.phase != CheckoutPhase.ready) {
      _polls = 0;
      unawaited(_read());
    }
  }

  void _schedule([Duration? after]) {
    _timer?.cancel();
    final state = WidgetsBinding.instance.lifecycleState;
    if (!_here || (state != null && state != AppLifecycleState.resumed)) return;
    // A lost first read may hide an existing invoice. Keep that retry window
    // short and never turn it into another create request.
    if (_polls++ >= (_snapshot == null ? 3 : 24)) {
      if (_snapshot?.phase == CheckoutPhase.creating) {
        setState(() => _error = appL10n.mobileStatusDelayed);
      }
      return;
    }
    _timer = Timer(
      after ?? Duration(seconds: _polls <= 5 ? 3 : 10),
      () => _read(),
    );
  }

  Future<void> _dismissSafari() async {
    if (!_safari) return;
    _safari = false;
    try {
      await closeInAppWebView();
    } catch (_) {
      /* Native Done also dismisses it. */
    }
  }

  Future<void> _apply(CheckoutSnapshot next) async {
    if (!_here) return;
    _timer?.cancel();
    // Lava subscriptions always have a term. An old or incomplete receipt
    // cannot be confirmed by some other Premium entitlement on the account.
    if (next.phase == CheckoutPhase.paid &&
        next.expires?.isAfter(DateTime.now()) != true) {
      throw CheckoutIssue.network;
    }
    if (next.phase == CheckoutPhase.paid ||
        next.phase == CheckoutPhase.existing) {
      final premium = PremiumService.instance;
      final confirmed =
          next.grantApplied &&
          next.phase == CheckoutPhase.paid &&
          premium.isPremium &&
          premium.purchaseStore == 'lava' &&
          premium.expiresAt?.isAtSameMomentAs(next.expires!) == true;
      final synced =
          confirmed || await premium.checkForGrant(afterPayment: true);
      if (!_here) return;
      final expiry = next.expires;
      if (synced &&
          premium.isPremium &&
          (premium.expiresAt == null ||
              expiry == null ||
              !premium.expiresAt!.isBefore(expiry))) {
        await _dismissSafari();
        if (!mounted || !_here || ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        _done = true;
        widget.onPaid();
        return;
      }
    }
    if (!_here) return;
    setState(() {
      _snapshot = next;
      _error = next.failed ? appL10n.mobileFailed : null;
      if (next.offers.isNotEmpty) {
        _selected = next.offers.firstWhere(
          (p) =>
              p.period == _selected?.period &&
              p.currency == _selected?.currency,
          orElse: () =>
              next.offers
                  .where((p) => p.period == _selected?.period)
                  .firstOrNull ??
              next.offers.first,
        );
      }
    });
    if (next.phase != CheckoutPhase.ready) _schedule(next.retry);
  }

  Future<void> _read({bool reopen = false, String? switchFrom}) async {
    if (!_here || _checking || _busy) return;
    _timer?.cancel();
    setState(() {
      _checking = true;
      if (_snapshot == null) _error = null;
    });
    final previous = _selected;
    try {
      // Once checkout has confirmed a payment, only the account sync remains.
      // A subsequent outage at Lava must not block an already verified grant.
      final receipt = _snapshot;
      final next =
          receipt != null &&
              receipt.phase == CheckoutPhase.paid &&
              receipt.expires?.isAfter(DateTime.now()) == true
          ? receipt
          : await _session.read(switchFrom: switchFrom);
      await _apply(next);
      if (_here &&
          reopen &&
          next.url != null &&
          next.offers.single == previous) {
        _polls = 0;
        await _launch(next.url!);
      }
    } catch (error) {
      if (_here) {
        final pending =
            _snapshot?.phase == CheckoutPhase.pending ||
            _snapshot?.phase == CheckoutPhase.paid;
        setState(
          () => _error = pending
              ? appL10n.mobileStatusDelayed
              : appL10n.mobileUnavailable,
        );
        if (error == CheckoutIssue.account) return;
        if (_snapshot == null || pending) {
          // An alarm can already have credited the account. Refresh access
          // without treating an unrelated grant as proof of this payment.
          await PremiumService.instance.checkForGrant();
        }
        _schedule();
      }
    } finally {
      if (_here) setState(() => _checking = false);
    }
  }

  Future<void> _launch(Uri url) async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android &&
          !await supportsLaunchMode(LaunchMode.inAppBrowserView)) {
        throw StateError('custom tabs unavailable');
      }
      if (!mounted || !_here || ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      _safari = defaultTargetPlatform == TargetPlatform.iOS;
      // iOS resolves this only after Safari's initial page load. A stalled
      // callback must not keep the checkout locked or suspend reconciliation.
      final opened = await launchUrl(
        url,
        mode: LaunchMode.inAppBrowserView,
      ).timeout(const Duration(seconds: 10));
      if (!opened) throw StateError('not opened');
    } on TimeoutException {
      if (_here) setState(() => _error = appL10n.mobileStatusDelayed);
    } catch (_) {
      if (_here) setState(() => _error = appL10n.mobileOpenError);
    } finally {
      if (_here) _schedule();
    }
  }

  Future<void> _buy() async {
    if (!_here ||
        _busy ||
        _checking ||
        _snapshot?.phase != CheckoutPhase.ready ||
        _field.currentState?.validate() != true) {
      return;
    }
    final code = _promo.text.trim().toUpperCase();
    if (code.isNotEmpty && !RegExp(r'^[A-Z0-9_-]{3,36}$').hasMatch(code)) {
      setState(() => _error = appL10n.mobilePromoFormat);
      return;
    }
    FocusScope.of(context).unfocus();
    HapticFeedbackHelper.tap();
    final offer = _selected!;
    setState(() {
      _busy = true;
      _error = null;
      _polls = 0;
    });
    try {
      final next = await _session.start(
        offer,
        _email.text.trim(),
        promoCode: code.isEmpty ? null : code,
        switchFrom: _snapshot?.switchFrom,
      );
      await _apply(next);
      if (_here && next.open && code.isEmpty) await _launch(next.url!);
    } catch (e) {
      if (!_here) return;
      if (e == CheckoutIssue.promo) {
        setState(() => _error = appL10n.mobilePromoRejected);
      } else if (e == CheckoutIssue.priceChanged) {
        try {
          await _apply(await _session.read());
          if (_here) setState(() => _error = appL10n.mobilePriceChanged);
        } catch (error) {
          if (_here) {
            setState(() {
              _snapshot = null;
              _error = appL10n.mobileUnavailable;
            });
            if (error != CheckoutIssue.account) _schedule();
          }
        }
      } else if (e == CheckoutIssue.email || e == CheckoutIssue.rejected) {
        setState(
          () => _error = e == CheckoutIssue.email
              ? appL10n.webPayEmailInvalid
              : appL10n.mobileRejected,
        );
      } else {
        // A lost response cannot turn the subscribe button into an extra POST.
        setState(() {
          _snapshot = null;
          _error = appL10n.mobileUnavailable;
        });
        if (e != CheckoutIssue.account) _schedule();
      }
    } finally {
      if (_here) setState(() => _busy = false);
    }
  }

  String _money(CheckoutOffer offer) => NumberFormat.currency(
    locale: appL10n.localeName,
    symbol: offer.currency == 'USD' ? r'$' : '₽',
    decimalDigits: offer.currency == "RUB" && offer.amount % 1 == 0 ? 0 : 2,
  ).format(offer.amount);

  String _rate(CheckoutOffer plan) => plan.period == 'MONTHLY'
      ? appL10n.lavaMonthly(_money(plan))
      : appL10n.lavaPeriod(
          _money(plan),
          plan.period == 'PERIOD_90_DAYS' ? 90 : 180,
        );

  String _period(CheckoutOffer plan) => switch (plan.period) {
    'MONTHLY' => appL10n.mobileMonth,
    'PERIOD_90_DAYS' => appL10n.webQuarter,
    _ => appL10n.mobileHalfYear,
  };

  String? _discount(CheckoutOffer offer) {
    final monthly = _snapshot!.offers
        .where((p) => p.currency == offer.currency && p.period == 'MONTHLY')
        .firstOrNull;
    if (monthly == null || offer == monthly) return null;
    final count = offer.period == 'PERIOD_90_DAYS' ? 3 : 6;
    final saving = (100 * (1 - offer.amount / (monthly.amount * count)))
        .round();
    return saving > 0 ? '−$saving%' : null;
  }

  Widget _account(AppThemeColors colors) {
    final user = _session.owner;
    final address = user.email.trim();
    final provider = switch (user.provider) {
      AuthProviderType.google => 'Google',
      AuthProviderType.apple => 'Apple',
      AuthProviderType.yandex => appL10n.checkoutYandex,
      AuthProviderType.telegram => 'Telegram',
    };
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.searchFieldFill,
          ),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: SvgPicture.asset(
              'assets/icons/auth/${user.provider.name}.svg',
              semanticsLabel: provider,
              width: 22,
              height: 22,
              colorFilter: user.provider == AuthProviderType.apple
                  ? ColorFilter.mode(colors.primaryText, BlendMode.srcIn)
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name.isEmpty ? provider : user.name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
              ),
              Text(
                _valid(address) ? address : provider,
                style: TextStyle(
                  fontSize: 14,
                  color: colors.primaryText.withValues(alpha: .69),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cardSelector(AppThemeColors colors, bool locked) {
    final l = context.l10n;
    final foreign = _selected!.currency == 'USD';
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final usd in [false, true])
              Expanded(
                flex: usd ? 6 : 4,
                child: Semantics(
                  selected: foreign == usd,
                  button: true,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    constraints: const BoxConstraints(minHeight: 44),
                    decoration: BoxDecoration(
                      color: foreign == usd
                          ? Color.alphaBlend(
                              colors.accent.withValues(alpha: .13),
                              colors.cardBackground,
                            )
                          : Colors.transparent,
                      border: Border.all(
                        color: foreign == usd
                            ? colors.accent.withValues(alpha: .45)
                            : Colors.transparent,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: foreign == usd
                          ? const [
                              BoxShadow(
                                color: Color(0x10000000),
                                blurRadius: 5,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: locked
                            ? null
                            : () {
                                if (foreign == usd) return;
                                HapticFeedbackHelper.select();
                                final matches = _snapshot!.offers.where(
                                  (o) => o.currency == (usd ? 'USD' : 'RUB'),
                                );
                                if (matches.isEmpty) {
                                  unawaited(_read());
                                  return;
                                }
                                setState(() {
                                  _selected = matches.firstWhere(
                                    (o) => o.period == _selected!.period,
                                    orElse: () => matches.first,
                                  );
                                  _error = null;
                                });
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 9,
                          ),
                          child: Center(
                            child: Text(
                              usd ? l.mobileForeignCard : l.mobileLocalCard,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.22,
                                color: foreign == usd
                                    ? colors.primaryText
                                    : colors.primaryText.withValues(alpha: .64),
                              ),
                            ),
                          ),
                        ),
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

  Widget _button(String label, VoidCallback? action, {bool loading = false}) {
    final colors = AppColors.of(context);
    return PremiumPressFeedback(
      enabled: action != null,
      child: ElevatedButton(
        key: const ValueKey('mobile-checkout-action'),
        onPressed: action,
        style: paywallButtonStyle(
          background: colors.accent,
          foreground: AppColors.white,
        ),
        child: loading
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l = context.l10n;
    final phase = _snapshot?.phase;
    final ready = phase == CheckoutPhase.ready;
    final canResume =
        phase == CheckoutPhase.pending &&
        _snapshot?.url != null &&
        _error == null;
    final discounted = canResume && _snapshot!.discounted;
    final locked = _busy || _checking;
    final hint = TextStyle(
      color: colors.primaryText.withValues(alpha: .69),
      fontSize: 13,
      height: 1.35,
    );
    return PopScope(
      canPop: !_busy,
      child: Material(
        color: colors.cardBackground,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusExtraLarge),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l.mobileTitle,
                            style: TextStyle(
                              color: colors.primaryText,
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                      Tooltip(
                        message: l.close,
                        child: AppChromeIconButton(
                          icon: Icons.close_rounded,
                          backgroundColor: colors.searchFieldFill,
                          onTap: _busy
                              ? null
                              : () => Navigator.maybePop(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _account(colors),
                  const SizedBox(height: 20),
                  if (ready) ...[
                    if (_snapshot!.offers
                                .map((o) => o.currency)
                                .toSet()
                                .length >
                            1 ||
                        _snapshot!.switchFrom != null) ...[
                      _cardSelector(colors, locked),
                      const SizedBox(height: 14),
                    ],
                    for (final offer in _snapshot!.offers.where(
                      (o) => o.currency == _selected!.currency,
                    )) ...[
                      PremiumPlanCard(
                        title: _period(offer),
                        price: _money(offer),
                        selected: offer == _selected,
                        badge: _discount(offer),
                        onTap: locked
                            ? null
                            : () {
                                HapticFeedbackHelper.select();
                                setState(() {
                                  _selected = offer;
                                  _error = null;
                                });
                              },
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 8),
                    TextFormField(
                      key: _field,
                      controller: _email,
                      readOnly: _busy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) =>
                          _valid(v?.trim() ?? '') ? null : l.webPayEmailInvalid,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      decoration: InputDecoration(
                        labelText: l.checkoutReceiptEmailLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: colors.divider),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                    ),
                    if (!_promoVisible)
                      TextButton(
                        onPressed: locked
                            ? null
                            : () => setState(() => _promoVisible = true),
                        child: Text(l.promoTitle),
                      )
                    else ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const ValueKey('mobile-promo'),
                        controller: _promo,
                        readOnly: locked,
                        autofocus: true,
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        enableSuggestions: false,
                        onChanged: (_) => setState(() => _error = null),
                        decoration: InputDecoration(
                          labelText: l.promoFieldTitle,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: colors.divider),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close_rounded),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                            onPressed: locked
                                ? null
                                : () => setState(() {
                                    _promo.clear();
                                    _promoVisible = false;
                                    _error = null;
                                  }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ] else if (phase != null) ...[
                    Text(
                      discounted
                          ? l.mobilePromoApplied
                          : phase == CheckoutPhase.creating
                          ? l.mobileLinkUnavailable
                          : phase == CheckoutPhase.paid
                          ? l.mobileActivating
                          : l.mobileProcessing,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_error != null) ...[
                    InlineLoadError(message: _error!),
                    const SizedBox(height: 14),
                  ],
                  if (ready) ...[
                    if (_snapshot!.switchFrom != null) ...[
                      Text(
                        l.mobileSwitchNote,
                        style: hint,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _button(
                      _hasPromo
                          ? l.mobilePromoApply
                          : l.mobileSubscribe(_rate(_selected!)),
                      locked ? null : _buy,
                      loading: _busy,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.mobileRenewal,
                      textAlign: TextAlign.center,
                      style: hint,
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (final entry in [
                          (l.paywallTerms, CountryConfig.current.termsUrl),
                          (l.paywallPrivacy, CountryConfig.current.privacyUrl),
                        ])
                          if (entry.$2.isNotEmpty)
                            TextButton(
                              onPressed: locked
                                  ? null
                                  : () => launchUrl(
                                      Uri.parse(entry.$2),
                                      mode: LaunchMode.inAppBrowserView,
                                    ),
                              child: Text(entry.$1, style: hint),
                            ),
                      ],
                    ),
                  ] else if (discounted) ...[
                    _button(
                      l.mobileSubscribe(_rate(_selected!)),
                      locked ? null : () => _read(reopen: true),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.mobileRenewal,
                      textAlign: TextAlign.center,
                      style: hint,
                    ),
                    TextButton(
                      onPressed: locked ? null : () => _read(),
                      child: Text(l.checkoutCheck),
                    ),
                  ] else if (phase == null && _checking)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (phase == CheckoutPhase.creating && _error == null)
                    Text(
                      l.mobileShortWait,
                      textAlign: TextAlign.center,
                      style: hint,
                    )
                  else ...[
                    _button(
                      phase == null ? l.authRetry : l.checkoutCheck,
                      locked ? null : () => _read(),
                    ),
                    if (canResume) ...[
                      const SizedBox(height: 12),
                      Text(
                        l.mobileAlreadyPaid,
                        textAlign: TextAlign.center,
                        style: hint,
                      ),
                      TextButton(
                        onPressed: locked ? null : () => _read(reopen: true),
                        child: Text(l.mobileContinue),
                      ),
                    ],
                    if (_error == null &&
                        phase == CheckoutPhase.pending &&
                        _snapshot!.switchFrom != null)
                      TextButton(
                        onPressed: locked
                            ? null
                            : () => _read(switchFrom: _snapshot!.switchFrom),
                        child: Text(l.mobileSwitchCard),
                      ),
                  ],
                ],
              ),
            ).withScrollFade(backgroundColor: colors.cardBackground),
          ),
        ),
      ),
    );
  }
}
