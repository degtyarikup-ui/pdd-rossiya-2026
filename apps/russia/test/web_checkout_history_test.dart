@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/browser_info_web.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/web_checkout_route.dart';
import 'package:pdd_app/data/services/web_oauth_redirect.dart';
import 'package:pdd_app/data/services/web_oauth_state.dart';
import 'package:web/web.dart' as web;

void main() {
  test('checkout keeps Flutter history when changing plans and returning', () {
    final history = web.window.history;
    final previous = history.state;
    final original = web.window.location.href;
    final storage = web.window.sessionStorage;
    final pending = storage.getItem(webOAuthStorageKey);
    addTearDown(() {
      history.replaceState(previous, '', original);
      if (pending == null) {
        storage.removeItem(webOAuthStorageKey);
      } else {
        storage.setItem(webOAuthStorageKey, pending);
      }
    });

    const entry = {'serialCount': 0, 'state': 'original'};
    final state = newWebOAuthState();
    storage.setItem(
      webOAuthStorageKey,
      jsonEncode({
        'provider': 'yandex',
        'state': state,
        'startedAt': DateTime.now().millisecondsSinceEpoch,
        'checkoutTier': 'sixMonths',
      }),
    );
    final response = Uri.encodeComponent('provider=yandex&state=$state');
    history.replaceState(entry.jsify(), '', '?oauth=2#pdd-oauth=$response');
    final returned = takeWebOAuthReturn();
    expect(history.state.dartify(), entry);
    expect(web.window.location.hash, isEmpty);
    final checkout = WebCheckoutRoute.resolve(Uri.base, returned)!;
    expect(checkout.tier, PremiumTier.sixMonths);
    setWebCheckoutAddress(checkout);
    expect(history.state.dartify(), entry);
    expect(Uri.base.queryParameters, {'checkout': 'sbp', 'tier': 'sixMonths'});
    setWebCheckoutAddress(const WebCheckoutRoute(tier: PremiumTier.monthly));
    expect(Uri.base.queryParameters['tier'], 'monthly');
    expect(history.state.dartify(), entry);

    history.replaceState(entry.jsify(), '', '?checkout=sbp&pay=done&order=123');
    expect(takePaymentReturn()?.order, '123');
    expect(Uri.base.queryParameters, {'checkout': 'sbp'});
    expect(history.state.dartify(), entry);
  });
}
