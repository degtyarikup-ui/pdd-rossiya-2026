import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pdd_app/core/config/store_config.dart';
import 'package:pdd_app/data/services/lava_subscription.dart';
import 'package:pdd_app/data/services/payment_mode.dart';
import 'package:pdd_app/data/services/notifier_api.dart';

enum PaywallIcon { card, wallet, star, bolt, none }

enum PaywallAction { plans, lava, platega, link }

typedef PaywallDestination = ({PaywallAction action, Uri? url});

/// Presentation only. A remote setting cannot enable a checkout in an
/// unsupported build, change the payment destination or set a price.
class PaywallButtons {
  const PaywallButtons({
    this.revision = -1,
    this.standard = true,
    this.lava = true,
    this.standardLabel = '',
    this.lavaLabel = '',
    this.lavaIcon = PaywallIcon.card,
    this.first = const (action: PaywallAction.plans, url: null),
    this.second = const (action: PaywallAction.lava, url: null),
  });

  final int revision;
  final bool standard;
  final bool lava;
  final String standardLabel;
  final String lavaLabel;
  final PaywallIcon lavaIcon;
  final PaywallDestination first;
  final PaywallDestination second;

  static PaywallDestination? _destination(Map item, PaywallAction fallback) {
    final action = PaywallAction.values
        .where((a) => a.name == (item['action'] ?? fallback.name))
        .firstOrNull;
    if (action == null) return null;
    Uri? url;
    if (action == PaywallAction.platega) {
      url = Uri.parse('https://pdd-drive.app/pay/');
    } else if (action == PaywallAction.link) {
      final value = item['url'];
      if (value is! String ||
          value.length > 2048 ||
          value.contains('\\') ||
          RegExp(r'\s').hasMatch(value)) {
        return null;
      }
      url = Uri.tryParse(value);
      if (url == null ||
          url.scheme != 'https' ||
          url.host.isEmpty ||
          url.userInfo.isNotEmpty) {
        return null;
      }
    }
    return (action: action, url: url);
  }

  static bool get managed =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          (defaultTargetPlatform == TargetPlatform.android &&
              StoreConfig.current == AppStore.googlePlay));

  static const fallback = PaywallButtons(lava: false);
  static PaywallButtons _latest = fallback;

  // Each slot has its own action. The server may swap the two slots.
  PaywallButtons visible({
    required bool external,
    required bool lavaAvailable,
  }) {
    bool allowed(PaywallDestination target) =>
        target.action == PaywallAction.plans ||
        (external && (target.action != PaywallAction.lava || lavaAvailable));
    final showFirst = standard && allowed(first);
    final showSecond = lava && allowed(second);
    if (!showFirst && !showSecond) return fallback;
    return PaywallButtons(
      revision: revision,
      standard: showFirst,
      lava: showSecond,
      standardLabel: standardLabel,
      lavaLabel: lavaLabel,
      lavaIcon: lavaIcon,
      first: first,
      second: second,
    );
  }

  static PaywallButtons? parse(Object? data) {
    if (data case {
      'revision': int revision,
      'standard': {'enabled': bool standard, 'label': String first},
      'lava': {'enabled': bool lava, 'label': String second},
    }) {
      if (revision < 0 || (!standard && !lava)) return null;
      for (final label in [first, second]) {
        if (label.length > 36 || RegExp(r'[\x00-\x1f\x7f]').hasMatch(label)) {
          return null;
        }
      }
      final firstAction = _destination(
        data['standard'] as Map,
        PaywallAction.plans,
      );
      final secondAction = _destination(
        data['lava'] as Map,
        PaywallAction.lava,
      );
      if (firstAction == null || secondAction == null) return null;
      final icon = (data['lava'] as Map)['icon'];
      return PaywallButtons(
        first: firstAction,
        second: secondAction,
        lavaIcon: PaywallIcon.values.firstWhere(
          (item) => item.name == icon,
          orElse: () => PaywallIcon.card,
        ),
        revision: revision,
        standard: standard,
        lava: lava,
        standardLabel: first.trim(),
        lavaLabel: second.trim(),
      );
    }
    return null;
  }

  static Future<PaywallButtons> refresh() async {
    if (!managed) return fallback;
    try {
      final response = await NotifierApi.get('/api/paywall-buttons');
      if (response.statusCode == 200) {
        final next = parse(jsonDecode(utf8.decode(response.bodyBytes)));
        if (next != null && next.revision > _latest.revision) _latest = next;
      }
    } catch (_) {
      // The last good buttons remain usable when the network is unavailable.
    }
    final config = _latest;
    final external =
        defaultTargetPlatform == TargetPlatform.android &&
        (await currentAndroidPaymentModes()).contains(PaymentMode.sbp);
    final needsLava =
        (config.standard && config.first.action == PaywallAction.lava) ||
        (config.lava && config.second.action == PaywallAction.lava);
    return config.visible(
      external: external,
      lavaAvailable:
          external && needsLava && await LavaSubscription.available(),
    );
  }
}
