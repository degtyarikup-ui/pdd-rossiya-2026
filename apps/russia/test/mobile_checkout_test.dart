import 'package:pdd_app/data/services/payment_mode.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/mobile_checkout.dart';
import 'package:pdd_app/data/services/paywall_buttons.dart';
import 'package:pdd_app/presentation/widgets/premium_benefits_screen.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/mobile_checkout_sheet.dart';
import 'package:pdd_app/presentation/widgets/premium_plans_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _Tabs extends UrlLauncherPlatform {
  Completer<bool>? initialLoad;
  @override
  Null get linkDelegate => null;
  final urls = <String>[];
  int dismissed = 0;
  @override
  Future<bool> supportsMode(PreferredLaunchMode mode) async =>
      mode == PreferredLaunchMode.inAppBrowserView;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    expectSync(options.mode, PreferredLaunchMode.inAppBrowserView);
    urls.add(url);
    return initialLoad?.future ?? Future.value(true);
  }

  @override
  Future<void> closeWebView() async {
    dismissed++;
  }
}

const _owner = 'google_fixture';
const _url = 'https://app.lava.top/payment';
const _capture = bool.fromEnvironment('LAVA_CAPTURE');
const _ready = {
  'state': 'ready',
  'plans': [
    {'amount': 145, 'period': 'MONTHLY'},
    {'amount': 370, 'period': 'PERIOD_90_DAYS'},
    {'amount': 690, 'period': 'PERIOD_180_DAYS'},
    {'amount': 1.74, 'currency': 'USD', 'period': 'MONTHLY'},
    {'amount': 4.44, 'currency': 'USD', 'period': 'PERIOD_90_DAYS'},
    {'amount': 8.28, 'currency': 'USD', 'period': 'PERIOD_180_DAYS'},
  ],
};
const _pending = {
  'state': 'pending',
  'period': 'PERIOD_90_DAYS',
  'amount': 370,
  'paymentUrl': _url,
};
const _action = ValueKey('mobile-checkout-action');
const _pic = ValueKey('checkout-capture');
void _login([String owner = _owner]) {
  AuthService.instance.setSessionForTesting(
    user: UserProfile(
      id: owner,
      name: 'Сергей Иванов',
      email: 'sergei@example.org',
      provider: AuthProviderType.google,
      createdAt: DateTime(2026),
    ),
    token: 'fixture',
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
}

Future<void> _openCheckout(
  WidgetTester tester,
  VoidCallback onPaid, {
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ru'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MobileCheckoutSheet(checkout: MobileCheckout(), onPaid: onPaid),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // This fixture leaves the sheet mounted after onPaid instead of popping it.
    await tester.pump();
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  if (!_capture) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_pic),
    );
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory('output/lava-ui')..createSync(recursive: true);
    await File(
      '${dir.path}/$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initAppDateFormatting();
    SharedPreferences.setMockInitialValues({});
    await PremiumService.instance.init();
    final font = FontLoader('Onest');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Onest-$w.ttf'));
    }
    await font.load();
    if (_capture) {
      final icons = FontLoader('MaterialIcons');
      icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    }
  });
  setUp(() async {
    _login();
    // Use the same owner transition as a completed sign-in. Merely placing
    // a token in the authentication fixture must not unlock another account.
    await http.runWithClient(
      () => PremiumService.instance.onAuthChanged(
        AuthService.instance.currentUser,
      ),
      () => MockClient(
        (_) async => http.Response('{"ok":true,"isPremium":false}', 200),
      ),
    );
    addTearDown(() => AuthService.instance.setSessionForTesting());
  });
  test(
    'no redirects from a saved order, a different offer or a foreign domain',
    () {
      const offer = (currency: 'RUB', amount: 370, period: 'PERIOD_90_DAYS');
      expect(CheckoutSnapshot.parse(_pending, requested: offer).open, false);
      expect(
        CheckoutSnapshot.parse({
          ..._pending,
          'resume': true,
        }, requested: offer).open,
        true,
      );
      expect(
        CheckoutSnapshot.parse({
          ..._pending,
          'created': true,
          'amount': 200,
        }, requested: offer).open,
        false,
      );
      for (final url in [
        'https://lava.top.example.org',
        'https://user@lava.top/a',
        'http://lava.top',
        'https://lava.top:8000',
      ]) {
        expect(
          () => CheckoutSnapshot.parse({..._pending, 'paymentUrl': url}),
          throwsA(CheckoutIssue.network),
        );
      }
    },
  );
  test(
    'lost create response is recovered with a read only for the same attempt',
    () async {
      String? attempt;
      var creates = 0;
      await http.runWithClient(
        () async {
          final result = await MobileCheckout().start((
            currency: 'RUB',
            amount: 370,
            period: 'PERIOD_90_DAYS',
          ), 'receipt@example.org');
          expect(result.open, true);
          expect(creates, 1);
        },
        () => MockClient((req) async {
          final body = jsonDecode(req.body);
          if (body['action'] == 'create') {
            creates++;
            attempt = body['attempt'];
            return http.Response('', 502);
          }
          expect(body['attempt'], attempt);
          expect(body['action'], 'checkout');
          return http.Response(jsonEncode({..._pending, 'resume': true}), 200);
        }),
      );
    },
  );
  test(
    'switching an unpaid RUB invoice only creates USD after a separate confirmation',
    () async {
      const usd = (currency: 'USD', period: 'MONTHLY', amount: 1.74);
      var calls = 0;
      await http.runWithClient(
        () async {
          final session = MobileCheckout();
          final old = await session.read();
          final prices = await session.read(switchFrom: old.switchFrom);
          expect(prices.offers.single, usd);
          final paid = await session.start(
            usd,
            'r@example.org',
            switchFrom: prices.switchFrom,
          );
          expect(paid.open, true);
          expect(calls, 3);
        },
        () => MockClient((req) async {
          final body = jsonDecode(req.body);
          expect(body['cardCurrencies'], true);
          calls++;
          if (calls == 1) {
            return http.Response(
              jsonEncode({..._pending, 'reference': 'old', 'canSwitch': true}),
              200,
            );
          }
          expect(body['switchFrom'], 'old');
          const price = {
            'period': 'MONTHLY',
            'amount': 1.74,
            'currency': 'USD',
          };
          if (calls == 2) {
            expect(body['action'], 'checkout');
            return http.Response(
              jsonEncode({
                'state': 'ready',
                'plans': [price],
                'switchFrom': 'old',
              }),
              200,
            );
          }
          expect(body['currency'], 'USD');
          expect(body['amount'], 1.74);
          expect(body['action'], 'create');
          return http.Response(
            jsonEncode({..._pending, ...price, 'created': true}),
            200,
          );
        }),
      );
      expect(
        CheckoutSnapshot.parse({
          ..._pending,
          'created': true,
          'amount': 1.74,
          'period': 'MONTHLY',
        }, requested: usd).open,
        false,
      );
    },
  );
  test('account switch discards an in-flight payment URL', () async {
    await http.runWithClient(
      () async {
        await expectLater(
          MobileCheckout().start((
            currency: 'RUB',
            amount: 370,
            period: 'PERIOD_90_DAYS',
          ), 'r@example.org'),
          throwsA(CheckoutIssue.account),
        );
      },
      () => MockClient((req) async {
        _login('google_other');
        return http.Response(jsonEncode({..._pending, 'created': true}), 200);
      }),
    );
  });
  testWidgets('buttons open different sheets and survive invalid settings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    const standard = ValueKey('premium-show-plans');
    const lava = ValueKey('premium-show-lava');
    var revision = 0;
    Future<void> open(
      bool first,
      bool second, [
      String caption = 'Оформить подписку в РФ',
      String? icon,
    ]) async {
      final data = {
        'revision': ++revision,
        'standard': {'enabled': first, 'label': 'Оформить подписку'},
        'lava': {'enabled': second, 'label': caption, 'icon': ?icon},
      };
      await tester.pumpWidget(const SizedBox.shrink());
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            RepaintBoundary(
              key: _pic,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                debugShowCheckedModeBanner: false,
                locale: const Locale('ru'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const PremiumBenefitsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
        },
        () => MockClient(
          (r) async => http.Response.bytes(
            utf8.encode(
              jsonEncode(r.url.path == '/api/paywall-buttons' ? data : {}),
            ),
            200,
          ),
        ),
      );
    }

    await open(true, true);
    if (PaymentStore.current?.hasBilling == false) {
      // RuStore cannot display native billing plans. A broken revision must
      // keep the last working alternative rather than hiding both choices.
      expect(find.byKey(standard), findsNothing);
      expect(find.byKey(lava).hitTestable(), findsOneWidget);
      await open(true, false);
      expect(find.byKey(standard), findsNothing);
      expect(find.byKey(lava).hitTestable(), findsOneWidget);
      await http.runWithClient(() async {
        await tester.tap(find.byKey(lava));
        await tester.pumpAndSettle();
        expect(find.byType(MobileCheckoutSheet), findsOneWidget);
        expect(find.byType(PremiumPlansSheet), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      }, () => MockClient((r) async => http.Response(jsonEncode(_ready), 200)));
      return;
    }
    expect(find.byKey(standard).hitTestable(), findsOneWidget);
    expect(find.byKey(lava).hitTestable(), findsOneWidget);
    if (_capture) {
      await tester.runAsync(
        () => precacheImage(
          const ResizeImage(
            AssetImage('assets/images/premium/hero.png'),
            width: 390,
          ),
          tester.element(find.byType(PremiumBenefitsScreen)),
        ),
      );
      await tester.pumpAndSettle();
    }
    final primary = tester.widget<ElevatedButton>(find.byKey(standard));
    final alternative = tester.widget<ElevatedButton>(find.byKey(lava));
    expect(alternative.style, primary.style);
    expect(
      tester.getSize(find.byKey(lava)),
      tester.getSize(find.byKey(standard)),
    );
    expect(find.byIcon(Icons.credit_card_rounded), findsOneWidget);
    await _shot(tester, 'buttons-icons');
    await open(true, true, 'Оформить подписку', 'none');
    expect(
      find.descendant(of: find.byKey(lava), matching: find.byType(Icon)),
      findsNothing,
    );
    expect(
      tester
          .getCenter(
            find.descendant(of: find.byKey(lava), matching: find.byType(Text)),
          )
          .dx,
      tester.getCenter(find.byKey(lava)).dx,
    );
    for (final choice in {
      'wallet': Icons.account_balance_wallet_outlined,
      'star': Icons.star_outline_rounded,
      'bolt': Icons.bolt_rounded,
      'future': Icons.credit_card_rounded,
    }.entries) {
      await open(true, true, 'Картой', choice.key);
      expect(
        find.descendant(
          of: find.byKey(lava),
          matching: find.byIcon(choice.value),
        ),
        findsOneWidget,
      );
    }
    await tester.tap(find.byKey(standard));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPlansSheet), findsOneWidget);
    expect(find.byType(MobileCheckoutSheet), findsNothing);
    await open(true, false);
    expect(find.byKey(lava), findsNothing);
    await open(false, true, 'Картой');
    expect(find.byKey(standard), findsNothing);
    expect(find.text('Картой'), findsOneWidget);
    await open(false, true, '  ');
    expect(find.text('Картой'), findsOneWidget);
    expect(find.text(appL10n.paywallLava), findsNothing);
    await open(false, false);
    expect(find.text('Картой'), findsOneWidget);
    await http.runWithClient(() async {
      await tester.tap(find.byKey(lava));
      await tester.pumpAndSettle();
      expect(find.byType(MobileCheckoutSheet), findsOneWidget);
      expect(find.byType(PremiumPlansSheet), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((r) async => http.Response(jsonEncode(_ready), 200)));
    // The standard Android action starts a bounded Play availability probe.
    await tester.pump(const Duration(minutes: 1));
    expect(PaywallButtons.parse({'revision': 9}), isNull);
  });

  test('button destinations only accept HTTPS and keep Platega fixed', () {
    PaywallButtons? parse(String action, String url) => PaywallButtons.parse({
      'revision': 0,
      'standard': {'enabled': true, 'label': 'Тарифы', 'action': 'lava'},
      'lava': {
        'enabled': true,
        'label': 'Оплата',
        'action': action,
        'url': url,
      },
    });
    for (final url in [
      'javascript:void(0)',
      'http://example.org',
      'https://a:b@example.org',
      'https://',
      'https://example.org/ spaces',
    ]) {
      expect(parse('link', url), isNull);
    }
    expect(parse('bad', ''), isNull);
    expect(
      parse('platega', 'https://example.org')!.second.url.toString(),
      'https://pdd-drive.app/pay/',
    );
    expect(
      parse('link', 'https://example.org/test?a=5')!.second.url.toString(),
      'https://example.org/test?a=5',
    );
    expect(parse('plans', '')!.first.action, PaywallAction.lava);
  });
  testWidgets('Lava promo requires confirmation of the actual lower amount', (
    tester,
  ) async {
    final tabs = _Tabs(), old = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = tabs;
    addTearDown(() => UrlLauncherPlatform.instance = old);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    var calls = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: _pic,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MobileCheckoutSheet(
                  checkout: MobileCheckout(),
                  onPaid: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ввести промокод'));
        await tester.pumpAndSettle();
        final field = find.byKey(const ValueKey('mobile-promo'));
        await tester.enterText(field, 'abc');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(_action));
        await tester.tap(find.byKey(_action));
        await tester.pumpAndSettle();
        expect(find.textContaining('Не удалось применить'), findsOneWidget);
        expect(tabs.urls, isEmpty);
        await tester.enterText(field, 'test10');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(_action));
        await tester.pumpAndSettle();
        await _shot(tester, 'promo-entry');
        await tester.tap(find.byKey(_action));
        await tester.pumpAndSettle();
        expect(tabs.urls, isEmpty);
        expect(find.textContaining('130,50'), findsOneWidget);
        await _shot(tester, 'promo-applied');
        await tester.tap(find.byKey(_action));
        await tester.pumpAndSettle();
        expect(tabs.urls, [_url]);
        expect(calls, 2);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((r) async {
        final data = jsonDecode(r.body);
        if (data['action'] == 'create') {
          calls++;
          expectSync(data['amount'], 145);
          if (calls == 1) {
            return http.Response('{"error":"promo_rejected"}', 422);
          }
          expectSync(data['promoCode'], 'TEST10');
        }
        return http.Response(
          jsonEncode(
            calls == 0
                ? _ready
                : {
                    ..._pending,
                    'period': 'MONTHLY',
                    'amount': 130.50,
                    'discounted': true,
                    'created': data['action'] == 'create',
                  },
          ),
          200,
        );
      }),
    );
  });

  testWidgets('lost invoice and checkout responses only retry reads', (
    tester,
  ) async {
    final actions = <String>[];
    var completed = 0;
    await http.runWithClient(
      () async {
        await _openCheckout(tester, () => completed++);
        await tester.ensureVisible(find.byKey(_action));
        await tester.tap(find.byKey(_action));
        await tester.pumpAndSettle();
        expect(actions, ['checkout', 'create', 'checkout']);
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          expect(completed, 0);
        }
        expect(actions.skip(3), ['checkout', 'checkout', 'checkout']);
        expect(find.text('Продолжить оплату'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/user/status') {
          return http.Response(
            '{"isPremium":true,"premiumExpiresAt":null,"premiumSource":"admin_grant"}',
            200,
          );
        }
        actions.add(jsonDecode(request.body)['action']);
        return switch (actions.length) {
          1 => http.Response(jsonEncode(_ready), 200),
          2 || 3 => http.Response('{"error":"provider_unavailable"}', 502),
          4 => http.Response('{"state":"paid"}', 200),
          5 => http.Response(
            '{"state":"paid","expiresAt":"2000-01-01T00:00:00Z"}',
            200,
          ),
          _ => http.Response(jsonEncode(_pending), 200),
        };
      }),
    );
  });

  testWidgets(
    'verified mobile grant activates without another status round trip',
    (tester) async {
      final until = DateTime.now().toUtc().add(const Duration(days: 30));
      final requests = <String>[];
      var completed = 0;
      await http.runWithClient(
        () async {
          await _openCheckout(tester, () => completed++, settle: false);
          expect(requests, ['/api/user/lava']);
          expect(completed, 1);
          expect(PremiumService.instance.expiresAt, until);
          expect(PremiumService.instance.purchaseStore, 'lava');
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((req) async {
          requests.add(req.url.path);
          expectSync(jsonDecode(req.body)['includeAccess'], true);
          return http.Response(
            jsonEncode({
              'state': 'paid',
              'expiresAt': until.toIso8601String(),
              'access': {
                'ok': true,
                'userId': _owner,
                'isPremium': true,
                'premiumSource': 'lava',
                'premiumExpiresAt': until.toIso8601String(),
              },
            }),
            200,
          );
        }),
      );
    },
  );

  testWidgets(
    'checkout reads share 15 seconds and a late response cannot grant access',
    (tester) async {
      final replies = <Completer<http.Response>>[];
      await http.runWithClient(
        () async {
          final read = expectLater(
            MobileCheckout().read(),
            throwsA(isA<TimeoutException>()),
          );
          await tester.pump();
          expect(replies, hasLength(1));
          await tester.pump(const Duration(seconds: 12));
          await tester.pump();
          expect(replies, hasLength(2));
          await tester.pump(const Duration(seconds: 3));
          await read;
          final expiry = DateTime.now()
              .toUtc()
              .add(const Duration(days: 30))
              .toIso8601String();
          for (final reply in replies) {
            reply.complete(
              http.Response(
                jsonEncode({
                  'state': 'paid',
                  'expiresAt': expiry,
                  'access': {
                    'ok': true,
                    'userId': _owner,
                    'isPremium': true,
                    'premiumSource': 'lava',
                    'premiumExpiresAt': expiry,
                  },
                }),
                200,
              ),
            );
          }
          await tester.pump();
          expect(PremiumService.instance.isPremium, false);
        },
        () => MockClient((request) {
          expectSync(jsonDecode(request.body)['action'], 'checkout');
          final reply = Completer<http.Response>();
          replies.add(reply);
          return reply.future;
        }),
      );
    },
  );

  test('wrong account, source or term cannot activate a Lava grant', () async {
    final expiry = DateTime.now()
        .toUtc()
        .add(const Duration(days: 30))
        .toIso8601String();
    for (final change in [
      {'userId': 'google_other'},
      {'premiumSource': 'admin_grant'},
      {'premiumExpiresAt': null},
      {'premiumExpiresAt': '2099-12-31T23:59:59Z'},
      {'ok': false},
      {'isPremium': false},
    ]) {
      final result = await http.runWithClient(
        () => MobileCheckout().read(),
        () => MockClient(
          (req) async => http.Response(
            jsonEncode({
              'state': 'paid',
              'expiresAt': expiry,
              'access': {
                'ok': true,
                'userId': _owner,
                'isPremium': true,
                'premiumSource': 'lava',
                'premiumExpiresAt': expiry,
                ...change,
              },
            }),
            200,
          ),
        ),
      );
      expect(result.grantApplied, false);
      expect(PremiumService.instance.isPremium, false);
    }
  });

  testWidgets(
    'stalled Safari initial load cannot block a paid invoice or launch it twice',
    (tester) async {
      final tabs = _Tabs()..initialLoad = Completer<bool>();
      final old = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = tabs;
      addTearDown(() => UrlLauncherPlatform.instance = old);
      final actions = <String>[];
      final expiry = DateTime.now()
          .toUtc()
          .add(const Duration(days: 30))
          .toIso8601String();
      var completed = 0;
      await http.runWithClient(
        () async {
          await _openCheckout(tester, () => completed++);
          await tester.ensureVisible(find.byKey(_action));
          await tester.tap(find.byKey(_action));
          await tester.pump();
          await tester.pump(const Duration(seconds: 11));
          await tester.pump(const Duration(seconds: 4));
          await tester.pumpAndSettle();
          expect(completed, 1);
          expect(tabs.dismissed, 1);
          expect(tabs.urls, [_url]);
          tabs.initialLoad!.complete(true);
          await tester.pump(const Duration(seconds: 15));
          expect(actions, ['checkout', 'create', 'checkout']);
          expect(completed, 1);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((req) async {
          if (req.url.path == '/api/user/status') {
            return http.Response(
              jsonEncode({
                'isPremium': true,
                'premiumExpiresAt': expiry,
                'premiumSource': 'lava',
              }),
              200,
            );
          }
          actions.add(jsonDecode(req.body)['action']);
          return http.Response(
            jsonEncode(switch (actions.length) {
              1 => _ready,
              2 => {
                ..._pending,
                'created': true,
                'amount': 145,
                'period': 'MONTHLY',
              },
              _ => {'state': 'paid', 'expiresAt': expiry},
            }),
            200,
          );
        }),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('a prolonged checkout outage stops after three read retries', (
    tester,
  ) async {
    final actions = <String>[];
    await http.runWithClient(
      () async {
        await _openCheckout(tester, () => fail('No verified payment'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(seconds: 15));
        }
        expect(actions, List.filled(4, 'checkout'));
        expect(find.byKey(_action), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/user/status') {
          return http.Response('{"isPremium":false}', 200);
        }
        actions.add(jsonDecode(request.body)['action']);
        return http.Response('{"error":"provider_unavailable"}', 502);
      }),
    );
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'first checkout 502 recovers on $platform and resumes the verified grant',
      (tester) async {
        final now = DateTime.now().toUtc();
        final previous = now.add(const Duration(days: 1));
        final paidUntil = now.add(const Duration(days: 90));
        final actions = <String>[];
        var completed = 0, syncs = 0;
        await http.runWithClient(
          () async {
            await _openCheckout(tester, () => completed++);
            expect(syncs, 1);
            expect(PremiumService.instance.expiresAt, previous);
            expect(completed, 0);
            await tester.pump(const Duration(seconds: 4));
            await tester.pumpAndSettle();
            expect(actions, ['checkout', 'checkout']);
            expect(syncs, 2);
            expect(completed, 0, reason: 'Previous grant is shorter');
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.paused,
            );
            await tester.pump(const Duration(seconds: 30));
            expect(syncs, 2);
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            );
            await tester.pumpAndSettle();
            expect(actions, ['checkout', 'checkout']);
            expect(syncs, 3);
            expect(completed, 1);
            expect(PremiumService.instance.expiresAt, paidUntil);
            await tester.pumpWidget(const SizedBox.shrink());
          },
          () => MockClient((req) async {
            if (req.url.path == '/api/user/status') {
              syncs++;
              return http.Response(
                jsonEncode({
                  'isPremium': true,
                  'premiumSource': syncs < 3 ? 'admin_grant' : 'lava',
                  'premiumExpiresAt': (syncs < 3 ? previous : paidUntil)
                      .toIso8601String(),
                }),
                200,
              );
            }
            actions.add(jsonDecode(req.body)['action']);
            if (actions.length != 2) {
              return http.Response('{"error":"provider_unavailable"}', 502);
            }
            return http.Response(
              jsonEncode({
                'state': 'paid',
                'expiresAt': paidUntil.toIso8601String(),
              }),
              200,
            );
          }),
        );
      },
      variant: TargetPlatformVariant.only(platform),
    );

    testWidgets(
      'one tap from signed-in plans to $platform and confirmed return',
      (tester) async {
        final tabs = _Tabs(), old = UrlLauncherPlatform.instance;
        UrlLauncherPlatform.instance = tabs;
        addTearDown(() => UrlLauncherPlatform.instance = old);
        var posts = 0, paid = false, unavailable = false;
        final waiting = Completer<void>();
        final requests = <String>[];
        final expiry = DateTime.now()
            .add(const Duration(days: 90))
            .toUtc()
            .toIso8601String();
        PremiumPlansResult? result;
        await http.runWithClient(
          () async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(390, 844);
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              RepaintBoundary(
                key: _pic,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: platform == TargetPlatform.iOS
                      ? AppTheme.lightTheme
                      : AppTheme.darkTheme,
                  locale: const Locale('ru'),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    backgroundColor: const Color(0xff0065fd),
                    body: Center(
                      child: Builder(
                        builder: (ctx) => TextButton(
                          onPressed: () async {
                            result = await PremiumPlansSheet.openLava(ctx);
                          },
                          child: const Text('go'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('go'));
            await tester.pumpAndSettle();
            expect(find.byType(MobileCheckoutSheet), findsOneWidget);
            expect(requests, ['checkout']);
            expect(
              tester
                  .widget<TextFormField>(find.byType(TextFormField))
                  .controller!
                  .text,
              'sergei@example.org',
            );
            await tester.tap(find.text('3 месяца'));
            await tester.pumpAndSettle();
            await _shot(tester, '${platform.name}-plans');
            await tester.tap(find.text('Иностранная карта'));
            await tester.pumpAndSettle();
            expect(find.textContaining('4,44'), findsNWidgets(2));
            expect(find.textContaining(r'$'), findsWidgets);
            expect(posts, 0);
            await _shot(tester, '${platform.name}-usd');
            await tester.tap(find.text('Карта РФ'));
            await tester.pumpAndSettle();
            for (final w in [320.0, 430.0, 390.0]) {
              tester.view.physicalSize = Size(w, w == 320 ? 568 : 844);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
            tester.platformDispatcher.textScaleFactorTestValue = 1.65;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            tester.view.physicalSize = const Size(320, 640);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            tester.platformDispatcher.clearTextScaleFactorTestValue();
            tester.view.physicalSize = const Size(390, 844);
            await tester.pumpAndSettle();
            await tester.enterText(
              find.byType(TextFormField),
              'receipt@example.org',
            );
            await tester.ensureVisible(find.byKey(_action));
            await tester.tap(find.byKey(_action));
            await tester.pump();
            await tester.tap(find.byKey(_action), warnIfMissed: false);
            await tester.pump();
            expect(posts, 1);
            waiting.complete();
            await tester.pumpAndSettle();
            expect(tabs.urls, [_url]);
            expect(result, isNull);
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.paused,
            );
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            );
            await tester.pumpAndSettle();
            expect(result, isNull);
            expect(tabs.urls, [_url]);
            expect(find.text('Продолжить оплату'), findsOneWidget);
            expect(find.text('Проверить оплату'), findsOneWidget);
            await tester.ensureVisible(find.byKey(_action));
            await tester.tap(find.byKey(_action));
            await tester.pumpAndSettle();
            expect(tabs.urls, [_url]);
            await tester.ensureVisible(find.text('Продолжить оплату'));
            await tester.tap(find.text('Продолжить оплату'));
            await tester.pumpAndSettle();
            expect(tabs.urls, [_url, _url]);
            expect(posts, 1);
            unavailable = true;
            await tester.pump(const Duration(seconds: 4));
            await tester.pumpAndSettle();
            expect(find.text('Продолжить оплату'), findsNothing);
            expect(find.text('Проверить оплату'), findsOneWidget);
            expect(
              find.textContaining('Статус пока недоступен'),
              findsOneWidget,
            );
            expect(requests.last, 'sync');
            expect(result, isNull);
            expect(posts, 1);
            unavailable = false;
            paid = true;
            await tester.pump(const Duration(seconds: 4));
            await tester.pumpAndSettle();
            expect(result, PremiumPlansResult.purchased);
            expect(requests.last, 'sync');
            expect(tabs.dismissed, platform == TargetPlatform.iOS ? 1 : 0);
            expect(posts, 1);
          },
          () => MockClient((req) async {
            if (req.url.path == '/api/user/status') {
              requests.add('sync');
              return http.Response(
                jsonEncode({
                  'isPremium': paid,
                  'premiumExpiresAt': expiry,
                  'premiumSource': 'lava',
                }),
                200,
              );
            }
            if (req.url.path != '/api/user/lava') {
              return http.Response('{}', 200);
            }
            expectSync(req.headers['authorization'], 'Bearer fixture');
            final body = jsonDecode(req.body);
            expectSync(body['userId'], _owner);
            expectSync(
              body['platform'],
              platform == TargetPlatform.iOS ? 'ios' : 'android',
            );
            requests.add(body['action']);
            if (body['action'] == 'create') {
              posts++;
              expectSync(body['email'], 'receipt@example.org');
              expectSync(body['consent'], true);
              expectSync(body['amount'], 370);
              await waiting.future;
              return http.Response(
                jsonEncode({..._pending, 'created': true}),
                200,
              );
            }
            if (unavailable) {
              return http.Response('{"error":"provider_unavailable"}', 502);
            }
            if (paid) {
              return http.Response(
                jsonEncode({'state': 'paid', 'expiresAt': expiry}),
                200,
              );
            }
            return http.Response(
              jsonEncode(posts > 0 ? _pending : _ready),
              200,
            );
          }),
        );
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }
}
