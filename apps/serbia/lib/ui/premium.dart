import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdd_ui/app_colors.dart' show AppColors;
import 'package:pdd_ui/premium_plan_card.dart';
import 'package:url_launcher/url_launcher.dart';

import '../billing.dart';
import '../l10n/gen/serbia_strings.dart';
import 'controller.dart';
import 'theme.dart';
import 'reference.dart' show serbiaPrivacyUrl, googlePlayTermsUrl;

Future<void> showSerbiaPremium(
  BuildContext context,
  SerbiaController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.background,
    builder: (_) => SerbiaPremiumSheet(billing: controller.billing),
  );
}

class SerbiaPremiumBanner extends StatelessWidget {
  const SerbiaPremiumBanner({super.key, required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final s = SerbiaStrings.of(context);
    return ListenableBuilder(
      listenable: controller.billing,
      builder: (context, _) {
        final active = controller.billing.isPremium;
        final foreground = active ? AppColors.primaryText : Colors.white;
        final shape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        );
        return Material(
          color: active ? AppColors.premiumLime : AppColors.accent,
          shape: shape,
          child: ListTile(
            key: ValueKey(
              active ? 'premium-banner-active' : 'premium-banner-free',
            ),
            shape: shape,
            iconColor: foreground,
            textColor: foreground,
            leading: const Icon(Icons.verified_rounded),
            title: Text(
              active ? s.premiumActive : s.premiumTitle,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(active ? s.premiumManage : s.premiumFeedBenefit),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showSerbiaPremium(context, controller),
          ),
        );
      },
    );
  }
}

class SerbiaPremiumSheet extends StatefulWidget {
  const SerbiaPremiumSheet({super.key, required this.billing});
  final SerbiaBilling billing;

  @override
  State<SerbiaPremiumSheet> createState() => _SerbiaPremiumSheetState();
}

class _SerbiaPremiumSheetState extends State<SerbiaPremiumSheet> {
  String _period = 'P3M';

  @override
  void initState() {
    super.initState();
    final billing = widget.billing;
    if (!billing.busy &&
        !billing.isPremium &&
        billing.status != BillingStatus.pending) {
      unawaited(billing.refresh());
    }
  }

  Future<void> _openLink(Uri uri) async {
    bool opened;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SerbiaStrings.of(context).premiumLinkError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SerbiaStrings.of(context);
    final billing = widget.billing;
    return SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: billing,
        builder: (context, _) {
          final offers = billing.offers;
          final selected =
              offers.where((offer) => offer.period == _period).firstOrNull ??
              offers.firstOrNull;
          final active = billing.isPremium;
          final expiry = billing.expiresAt;
          final status = billing.status;
          final locked =
              billing.busy ||
              billing.awaitingVerification ||
              status == BillingStatus.pending;
          final message = switch (status) {
            BillingStatus.pending => s.premiumPending,
            BillingStatus.empty => s.premiumEmpty,
            BillingStatus.canceled => s.premiumCancel,
            BillingStatus.error => s.premiumError,
            BillingStatus.unavailable => s.premiumStoreUnavailable,
            _ => null,
          };
          String interval(SerbiaOffer offer) => offer.period == 'P1W'
              ? s.premiumWeeklyPeriod
              : s.premiumQuarterlyPeriod;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  active ? s.premiumActive : s.premiumPlans,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                for (final (icon, label) in [
                  (Icons.style_outlined, s.premiumFeedBenefit),
                  (Icons.record_voice_over_outlined, s.premiumVoiceBenefit),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(icon, size: 20, color: context.colors.accent),
                        const SizedBox(width: 12),
                        Expanded(child: Text(label)),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                if (active) ...[
                  if (expiry != null)
                    Text(
                      s.premiumUntil(
                        MaterialLocalizations.of(
                          context,
                        ).formatFullDate(expiry.toLocal()),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _openLink(
                      Uri.https(
                        'play.google.com',
                        '/store/account/subscriptions',
                      ),
                    ),
                    child: Text(s.premiumManage),
                  ),
                ] else ...[
                  if (offers.isEmpty)
                    for (final label in [s.premiumQuarter, s.premiumWeek]) ...[
                      PremiumPlanCard(
                        title: label,
                        price: null,
                        selected: false,
                      ),
                      const SizedBox(height: 10),
                    ],
                  for (final offer in offers) ...[
                    PremiumPlanCard(
                      key: ValueKey('premium-plan-${offer.period}'),
                      title: offer.period == 'P1W'
                          ? s.premiumWeek
                          : s.premiumQuarter,
                      period: interval(offer),
                      price: offer.price,
                      badge: offer.trialDays > 0
                          ? s.premiumTrial
                          : (offer.period == 'P3M' && offers.length > 1
                                ? s.premiumBest
                                : null),
                      selected: identical(offer, selected),
                      onTap: locked
                          ? null
                          : () => setState(() => _period = offer.period),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (status == BillingStatus.loading ||
                      status == BillingStatus.purchasing)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (selected != null) ...[
                    Text(
                      selected.trialDays > 0
                          ? s.premiumTrialRenew(
                              selected.price,
                              interval(selected),
                            )
                          : s.premiumRenew(selected.price, interval(selected)),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const ValueKey('premium-purchase'),
                      onPressed: locked ? null : () => billing.buy(selected),
                      child: Text(
                        selected.trialDays > 0
                            ? s.premiumStartTrial
                            : s.premiumBuy,
                      ),
                    ),
                  ],
                ],
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(message, textAlign: TextAlign.center),
                    ),
                  ),
                if (!active &&
                    !billing.busy &&
                    (offers.isEmpty || status == BillingStatus.error) &&
                    status != BillingStatus.pending)
                  TextButton(onPressed: billing.refresh, child: Text(s.retry)),
                TextButton(
                  onPressed: billing.busy ? null : billing.restore,
                  child: Text(s.premiumRestore),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final (text, url) in [
                      (s.sourceTerms, googlePlayTermsUrl),
                      (s.sourcePrivacy, serbiaPrivacyUrl),
                    ])
                      TextButton(
                        onPressed: () => _openLink(Uri.parse(url)),
                        child: Text(text),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
