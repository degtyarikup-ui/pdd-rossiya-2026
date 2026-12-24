import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_israel/presentation/widgets/exam_facts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdd_israel/presentation/widgets/app_toast.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/data/services/paywall_buttons.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:pdd_israel/presentation/widgets/paywall_notice_button.dart';
import 'package:pdd_israel/presentation/widgets/premium_celebration_screen.dart';
import 'package:pdd_israel/presentation/widgets/premium_plans_sheet.dart';
import 'package:pdd_israel/presentation/widgets/premium_motion.dart';

/// The benefits stay visible behind the plan picker. Only a completed store
/// purchase/restore or an Android browser handoff closes this route as well.
class PremiumBenefitsScreen extends StatefulWidget {
  const PremiumBenefitsScreen({
    super.key,
    this.lockedFeature,
    this.source,
    this.onDismissed,
    this.onBack,
    this.dismissLabel,
    this.fromOnboarding = false,
  });

  final String? lockedFeature;
  final String? source;

  /// Optional host callback used when embedded (e.g. as the final onboarding
  /// paywall step) instead of popping a pushed dialog route.
  final ValueChanged<bool?>? onDismissed;
  final VoidCallback? onBack;
  final String? dismissLabel;
  final bool fromOnboarding;

  @override
  State<PremiumBenefitsScreen> createState() => _PremiumBenefitsScreenState();
}

class _PremiumBenefitsScreenState extends State<PremiumBenefitsScreen>
    with SingleTickerProviderStateMixin {
  PaywallButtons _buttons = PaywallButtons.current;
  PaywallButtons? _pendingButtons;
  bool _showingPlans = false;
  bool _entranceStarted = false;
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: PremiumMotion.entrance,
  );
  Animation<double> get _entrance => _timeline;

  String get _analyticsSource =>
      widget.source ??
      (widget.fromOnboarding ? 'onboarding' : null) ??
      (widget.lockedFeature != null ? 'locked_feature' : 'general');

  @override
  void initState() {
    super.initState();
    PaywallButtons.refresh().then((buttons) {
      if (!mounted) return;
      if (_showingPlans) {
        _pendingButtons = buttons;
      } else if (buttons != _buttons) {
        setState(() => _buttons = buttons);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceStarted = true;
      _timeline.value = 1;
    } else if (!_entranceStarted) {
      _entranceStarted = true;
      _timeline.forward();
    }
  }

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  void _dismiss([bool? result]) {
    if (widget.onDismissed case final onDismissed?) {
      onDismissed(result);
    } else {
      Navigator.of(context).pop(result);
    }
  }

  void _handleEscape() {
    if (_showingPlans || ModalRoute.of(context)?.isCurrent == false) return;
    if (widget.onBack case final onBack?) {
      onBack();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _showPlans(PaywallDestination target) async {
    if (_showingPlans) return;
    setState(() => _showingPlans = true);
    if (target.url case final url?) {
      var opened = false;
      try {
        opened = await launchUrl(url, mode: LaunchMode.inAppBrowserView);
      } catch (_) {
        opened = false;
      }
      if (!mounted) return;
      setState(() {
        _showingPlans = false;
        _buttons = _pendingButtons ?? _buttons;
        _pendingButtons = null;
      });
      if (!opened) {
        AppToast.show(
          context,
          context.l10n.linkOpenFailed,
          type: AppToastType.error,
        );
      }
      return;
    }
    final result = target.action == PaywallAction.lava
        ? await PremiumPlansSheet.openLava(context, source: _analyticsSource)
        : await PremiumPlansSheet.show(
            context,
            source: _analyticsSource,
            fromOnboarding: widget.fromOnboarding,
          );
    if (!mounted) return;
    setState(() {
      _showingPlans = false;
      _buttons = _pendingButtons ?? _buttons;
      _pendingButtons = null;
    });
    if (result == PremiumPlansResult.purchased) {
      // Paid or restored: celebrate before the gate gets its result.
      await PremiumCelebrationScreen.show(
        context,
        reason: PremiumCelebrationReason.purchased,
        expiresAt: PremiumService.instance.expiresAt,
      );
      if (!mounted) return;
    }
    if (result != null) {
      _dismiss(result != PremiumPlansResult.webPayment);
    }
  }

  Widget _action({bool second = false}) {
    final l = context.l10n;
    final target = second ? _buttons.second : _buttons.first;
    final custom = second ? _buttons.lavaLabel : _buttons.standardLabel;
    final label = custom.isNotEmpty
        ? custom
        : switch (target.action) {
            PaywallAction.plans => l.paywallSubscribe,
            PaywallAction.lava => l.paywallLava,
            PaywallAction.platega => l.paywallPlatega,
            PaywallAction.link => l.paywallLink,
          };
    final icon = switch (second ? _buttons.lavaIcon : PaywallIcon.none) {
      PaywallIcon.card => Icons.credit_card_rounded,
      PaywallIcon.wallet => Icons.account_balance_wallet_outlined,
      PaywallIcon.star => Icons.star_outline_rounded,
      PaywallIcon.bolt => Icons.bolt_rounded,
      PaywallIcon.none => null,
    };
    return PremiumPressFeedback(
      enabled: !_showingPlans,
      child: ElevatedButton(
        key: ValueKey(second ? 'premium-show-lava' : 'premium-show-plans'),
        onPressed: _showingPlans ? null : () => _showPlans(target),
        style: paywallButtonStyle(
          background: AppColors.white,
          foreground: AppColors.accent,
          disabledBackground: AppColors.white,
          disabledForeground: AppColors.accent,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 21),
              const SizedBox(width: 9),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact =
        _buttons.standard && _buttons.lava ||
        MediaQuery.sizeOf(context).height < 760;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false):
            _handleEscape,
      },
      child: Focus(
        autofocus: true,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: AppColors.accent,
          ),
          child: Scaffold(
            backgroundColor: AppColors.accent,
            body: SafeArea(
              top: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, pageConstraints) => Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            key: const ValueKey('premium-benefits-scroll'),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 600,
                                ),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final width = constraints.maxWidth;
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _BenefitsHeader(
                                          compact: compact,
                                          width: width,
                                          entrance: _entrance,
                                          lockedFeature: widget.lockedFeature,
                                        ),
                                        Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            AppDimensions.screenPadding,
                                            compact ? 18 : 32,
                                            AppDimensions.screenPadding,
                                            24,
                                          ),
                                          child: Column(
                                            children: [
                                              PremiumReveal(
                                                key: const ValueKey(
                                                  'premium-reveal-ai',
                                                ),
                                                progress: _entrance,
                                                begin: 0.25,
                                                end: 0.65,
                                                child: _Benefit(
                                                  asset: 'feature_ai.svg',
                                                  title: l10n
                                                      .premiumBenefitAiTitle,
                                                  detail: l10n
                                                      .premiumBenefitAiDetail,
                                                ),
                                              ),
                                              SizedBox(
                                                height: compact ? 10 : 20,
                                              ),
                                              PremiumReveal(
                                                key: const ValueKey(
                                                  'premium-reveal-voice',
                                                ),
                                                progress: _entrance,
                                                begin: 0.34,
                                                end: 0.74,
                                                child: _Benefit(
                                                  asset: 'feature_voice.svg',
                                                  title: l10n
                                                      .premiumBenefitVoiceTitle,
                                                  detail: l10n
                                                      .premiumBenefitVoiceDetail,
                                                  voiceIcon: true,
                                                  emphasizeDetail: true,
                                                ),
                                              ),
                                              SizedBox(
                                                height: compact ? 10 : 20,
                                              ),
                                              PremiumReveal(
                                                key: const ValueKey(
                                                  'premium-reveal-feed',
                                                ),
                                                progress: _entrance,
                                                begin: 0.43,
                                                end: 0.83,
                                                child: _Benefit(
                                                  asset: 'feature_feed.svg',
                                                  title: l10n
                                                      .premiumBenefitFeedTitle,
                                                  detail: l10n
                                                      .premiumBenefitFeedDetail,
                                                  emphasizeDetail: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                        SafeArea(
                          top: false,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 600),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppDimensions.screenPadding,
                                  12,
                                  AppDimensions.screenPadding,
                                  12,
                                ),
                                child: PremiumReveal(
                                  key: const ValueKey('premium-reveal-cta'),
                                  progress: _entrance,
                                  begin: .42,
                                  end: .9,
                                  distance: 8,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (!PaywallButtons.managed)
                                        PaywallNoticeButton(
                                          enabled: !_showingPlans,
                                        ),
                                      if (_buttons.standard) _action(),
                                      if (_buttons.standard && _buttons.lava)
                                        const SizedBox(height: 10),
                                      if (_buttons.lava) _action(second: true),
                                      if (widget.dismissLabel case final label?)
                                        TextButton(
                                          key: const ValueKey(
                                            'premium-dismiss-offer',
                                          ),
                                          onPressed: _showingPlans
                                              ? null
                                              : _dismiss,
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.white,
                                          ),
                                          child: Text(
                                            label,
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    PositionedDirectional(
                      top: MediaQuery.paddingOf(context).top + 12,
                      start: math.max(
                        AppDimensions.screenPadding,
                        (pageConstraints.maxWidth - 600) / 2 +
                            AppDimensions.screenPadding,
                      ),
                      child: PremiumPressFeedback(
                        pressedScale: .94,
                        child: Tooltip(
                          message: widget.onBack == null
                              ? MaterialLocalizations.of(
                                  context,
                                ).closeButtonTooltip
                              : MaterialLocalizations.of(
                                  context,
                                ).backButtonTooltip,
                          child: AppChromeIconButton(
                            key: widget.onBack == null
                                ? const ValueKey('premium-close-benefits')
                                : const ValueKey('onboarding-back'),
                            icon: widget.onBack == null
                                ? Icons.close_rounded
                                : Icons.arrow_back_ios_new_rounded,
                            onTap: widget.onBack ?? _dismiss,
                            backgroundColor: AppColors.primaryText,
                            iconColor: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BenefitsHeader extends StatelessWidget {
  final bool compact;
  const _BenefitsHeader({
    required this.compact,
    required this.width,
    required this.entrance,
    this.lockedFeature,
  });

  final double width;
  final Animation<double> entrance;
  final String? lockedFeature;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    // Align the photo and gradient edge to physical pixels to avoid a thin
    // uncovered image seam at fractional layout heights.
    final imageHeight =
        (width * (compact ? 296 : 380) / 576 * pixelRatio).ceil() / pixelRatio;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    final headlineStyle = TextStyle(
      fontSize: largeText
          ? (width / 16).clamp(20, 28)
          : (width / 12).clamp(28, 44),
      fontWeight: FontWeight.w800,
      color: AppColors.white,
      height: 1.05,
      letterSpacing: -.5,
    );
    // Display headings may wrap between words, but should not split a long
    // localized word at accessibility sizes. All body text scales normally.
    final wordPainter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widestWord = 0.0;
    for (final word in l10n.paywallTitle.split(RegExp(r'\s+'))) {
      wordPainter.text = TextSpan(
        text: word,
        style: DefaultTextStyle.of(context).style.merge(headlineStyle),
      );
      wordPainter.layout();
      widestWord = math.max(widestWord, wordPainter.width);
    }
    wordPainter.dispose();
    final availableWidth = width - AppDimensions.screenPadding * 2;
    final fontSize = widestWord > availableWidth
        ? headlineStyle.fontSize! * availableWidth / widestWord * .98
        : headlineStyle.fontSize!;
    return Stack(
      children: [
        PremiumReveal(
          key: const ValueKey('premium-reveal-hero'),
          progress: entrance,
          begin: 0,
          end: .6,
          distance: 0,
          child: SizedBox(
            height: imageHeight,
            width: width,
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/premium/coast.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                        .ceil()
                        .clamp(1, 1024),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .60, .99],
                        colors: [
                          Color(0x000574F8),
                          Color(0x000574F8),
                          AppColors.accent,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            imageHeight - 20,
            AppDimensions.screenPadding,
            0,
          ),
          child: Column(
            children: [
              if (lockedFeature != null) ...[
                PremiumReveal(
                  key: const ValueKey('premium-reveal-locked-feature'),
                  progress: entrance,
                  begin: 0,
                  end: .48,
                  distance: 8,
                  child: _LockedFeatureNote(message: lockedFeature!),
                ),
                const SizedBox(height: 14),
              ],
              PremiumReveal(
                key: const ValueKey('premium-reveal-title'),
                progress: entrance,
                begin: 0,
                end: .52,
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.paywallTitle,
                    textAlign: TextAlign.center,
                    style: headlineStyle.copyWith(fontSize: fontSize),
                  ),
                ),
              ),
              if (!compact && !largeText) ...[
                const SizedBox(height: 22),
                PremiumReveal(
                  key: const ValueKey('premium-reveal-stats'),
                  progress: entrance,
                  begin: .1,
                  end: .58,
                  distance: 10,
                  child: const ExamFacts(onBlue: true),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Explains the feature or game that brought the user to the paywall.
class _LockedFeatureNote extends StatelessWidget {
  const _LockedFeatureNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const ValueKey('premium-locked-feature'),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: .16),
      // One line reads as a pill; wrapped large text keeps soft corners.
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lock_open_rounded,
            size: MediaQuery.textScalerOf(context).scale(16),
            color: AppColors.white,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.asset,
    required this.title,
    required this.detail,
    this.voiceIcon = false,

    this.emphasizeDetail = false,
  });

  final String asset;
  final String title;
  final String detail;
  final bool voiceIcon;

  final bool emphasizeDetail;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 680;
    final textStyle = TextStyle(
      fontSize: compact ? 16 : 19,
      fontWeight: FontWeight.w700,
      height: 1.1,
    );
    final mutedColor = AppColors.white.withValues(alpha: .83);
    final titleStyle = textStyle.copyWith(
      color: emphasizeDetail ? mutedColor : AppColors.white,
      fontWeight: emphasizeDetail ? FontWeight.w500 : FontWeight.w700,
    );
    final detailStyle = textStyle.copyWith(
      color: emphasizeDetail ? AppColors.white : mutedColor,
      fontWeight: emphasizeDetail ? FontWeight.w700 : FontWeight.w500,
    );
    final icon = SvgPicture.asset(
      'assets/images/premium/$asset',
      excludeFromSemantics: true,
    );
    return Row(
      children: [
        SizedBox.square(
          dimension: compact ? 44 : 56,
          child: voiceIcon
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.cardRadius,
                    ),
                  ),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 24,
                      child: const Icon(
                        Icons.record_voice_over_rounded,
                        size: 24,
                        color: Color(0xFFB7F700),
                      ),
                    ),
                  ),
                )
              : icon,
        ),
        SizedBox(width: compact ? 12 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: titleStyle),
              Text(detail, style: detailStyle),
            ],
          ),
        ),
      ],
    );
  }
}
