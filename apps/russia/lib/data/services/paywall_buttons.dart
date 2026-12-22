import 'dart:convert';

import 'package:pdd_app/data/services/notifier_api.dart';
import 'package:pdd_app/data/services/payment_mode.dart';

enum PaywallIcon { card, wallet, star, bolt, none }

enum PaywallAction { plans, lava, platega, link }

typedef PaywallDestination = ({PaywallAction action, Uri? url});

/// The legacy field names identify positions, independently of their actions.
class PaywallButtons {
  const PaywallButtons({
    this.revision = -1,
    this.standard = true,
    this.lava = true,
    this.standardLabel = '',
    this.lavaLabel = '',
    this.standardIcon = PaywallIcon.none,
    this.lavaIcon = PaywallIcon.card,
    this.first = const (action: PaywallAction.plans, url: null),
    this.second = const (action: PaywallAction.lava, url: null),
  });

  final int revision;
  final bool standard;
  final bool lava;
  final String standardLabel;
  final String lavaLabel;
  final PaywallIcon standardIcon;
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

  static bool get managed => PaymentStore.current != null;
  static const fallback = PaywallButtons(lava: false);
  static const unavailable = PaywallButtons(standard: false, lava: false);
  static final _latest = <PaymentStore, PaywallButtons>{};
  static PaywallButtons get current {
    final store = PaymentStore.current;
    if (store == null) return fallback;
    return _latest[store] ?? unavailable;
  }

  static PaywallIcon _icon(Map item, PaywallIcon fallback) => PaywallIcon.values
      .firstWhere((icon) => icon.name == item['icon'], orElse: () => fallback);

  static bool _visible(Map item, PaywallAction action, PaymentStore? store) {
    if (store == null) return true;
    if (action == PaywallAction.plans && !store.hasBilling) return false;
    final stores = item['stores'];
    return stores == null || (stores is List && stores.contains(store.id));
  }

  static PaywallButtons? parse(Object? data, {PaymentStore? store}) {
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
      final firstItem = data['standard'] as Map;
      final secondItem = data['lava'] as Map;
      final showFirst =
          standard && _visible(firstItem, firstAction.action, store);
      final showSecond =
          lava && _visible(secondItem, secondAction.action, store);
      if (!showFirst && !showSecond) return null;
      // Keep the last complete revision. A missing caption must never turn
      // into a locally generated provider, trial or subscription offer.
      if ((showFirst && first.trim().isEmpty) ||
          (showSecond && second.trim().isEmpty)) {
        return null;
      }
      return PaywallButtons(
        first: firstAction,
        second: secondAction,
        standardIcon: _icon(firstItem, PaywallIcon.none),
        lavaIcon: _icon(secondItem, PaywallIcon.card),
        revision: revision,
        standard: showFirst,
        lava: showSecond,
        standardLabel: first.trim(),
        lavaLabel: second.trim(),
      );
    }
    return null;
  }

  static Future<PaywallButtons> refresh() async {
    final store = PaymentStore.current;
    if (store == null) return fallback;
    try {
      final response = await NotifierApi.get(
        '/api/paywall-buttons',
        query: {'store': store.id},
      );
      if (response.statusCode == 200) {
        final next = parse(
          jsonDecode(utf8.decode(response.bodyBytes)),
          store: store,
        );
        if (next != null && next.revision > (_latest[store]?.revision ?? -1)) {
          _latest[store] = next;
        }
      }
    } catch (_) {
      // The last good buttons remain usable when the network is unavailable.
    }
    return current;
  }
}
