import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/device_region.dart';
import 'package:pdd_app/data/services/paywall_buttons.dart';
import 'package:pdd_app/data/services/payment_mode.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/mobile_checkout_sheet.dart';
import 'package:pdd_app/presentation/widgets/premium_benefits_screen.dart';
import 'package:pdd_app/presentation/widgets/premium_plans_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const first = {'enabled': true, 'label': 'Тарифы', 'action': 'plans'};
  const second = {
    'enabled': true,
    'label': 'Оформить подписку в РФ',
    'action': 'lava',
    'icon': 'card',
  };
  const config = {'revision': 3, 'standard': first, 'lava': second};
  test('Both mobile slots accept the action chosen in the admin', () {
    for (final action in PaywallAction.values) {
      for (final slot in ['standard', 'lava']) {
        final item = {
          ...second,
          'action': action.name,
          'url': 'https://example.org/checkout?term=90',
        };
        final model = PaywallButtons.parse({...config, slot: item})!;
        final target = slot == 'standard' ? model.first : model.second;
        expect(target.action, action);
        expect(target.url?.toString(), switch (action) {
          PaywallAction.link => item['url'],
          PaywallAction.platega => 'https://pdd-drive.app/pay/',
          _ => null,
        });
      }
    }
  });
  test(
    'Both icons and store filters work in either slot, including legacy data',
    () {
      for (final slot in ['standard', 'lava']) {
        final other = slot == 'standard' ? 'lava' : 'standard';
        final settings = {
          ...config,
          slot: {
            ...first,
            'icon': 'bolt',
            'stores': ['googleplay'],
          },
          other: {
            ...second,
            'icon': 'wallet',
            'stores': ['rustore', 'appstore'],
          },
        };
        for (final store in PaymentStore.values) {
          final buttons = PaywallButtons.parse(settings, store: store)!;
          final showFirst =
              (slot == 'standard') == (store == PaymentStore.googlePlay);
          expect(buttons.standard, showFirst);
          expect(buttons.lava, !showFirst);
          expect(
            buttons.standardIcon,
            slot == 'standard' ? PaywallIcon.bolt : PaywallIcon.wallet,
          );
          expect(
            buttons.lavaIcon,
            slot == 'lava' ? PaywallIcon.bolt : PaywallIcon.wallet,
          );
        }
      }
      final legacy = PaywallButtons.parse(config, store: PaymentStore.ruStore)!;
      expect(legacy.standard, isFalse);
      expect(legacy.lava, isTrue);
      expect(legacy.standardIcon, PaywallIcon.none);
    },
  );

  test('Reject invalid actions, unsafe URLs and empty configurations', () {
    for (final key in ['standard', 'lava']) {
      for (final action in PaywallAction.values) {
        expect(
          PaywallButtons.parse({
            ...config,
            key: {
              'enabled': true,
              'label': '  ',
              'action': action.name,
              'url': 'https://example.org',
            },
          }),
          isNull,
        );
      }
    }
    for (final url in [
      'javascript:alert(1)',
      'http://example.org',
      'https://user@example.org',
      'https://',
    ]) {
      expect(
        PaywallButtons.parse({
          ...config,
          'lava': {...second, 'action': 'link', 'url': url},
        }),
        isNull,
      );
    }
    expect(
      PaywallButtons.parse({
        ...config,
        'lava': {...second, 'action': 'unknown'},
      }),
      isNull,
    );
    final model = PaywallButtons.parse({
      ...config,
      'standard': {...first, 'enabled': false},
    })!;
    expect(model.standard, isFalse);
    expect(model.lava, isTrue);
    expect(
      PaywallButtons.parse({
        ...config,
        'standard': {...first, 'enabled': false},
        'lava': {...second, 'enabled': false},
      }),
      isNull,
    );
  });
  testWidgets('No mobile CTA until the server supplies a caption', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var available = false;
    try {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PremiumBenefitsScreen(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(ElevatedButton), findsNothing);
          expect(find.text(appL10n.paywallLava), findsNothing);
          available = true;
          await tester.tap(find.text(appL10n.authRetry));
          await tester.pumpAndSettle();
          expect(find.text('Оформить подписку в РФ'), findsOneWidget);
          expect(find.text(appL10n.paywallLava), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.url.path != '/api/paywall-buttons' || !available) {
            return http.Response('{}', 404);
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                ...config,
                'standard': {...first, 'enabled': false},
              }),
            ),
            200,
          );
        }),
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
  for (final (platform, region, initialRevision) in [
    (TargetPlatform.android, 'RU', 10),
    (TargetPlatform.android, 'BY', 12),
    (TargetPlatform.android, 'US', 14),
    (TargetPlatform.android, '', 16),
    (TargetPlatform.iOS, 'RU', 20),
    (TargetPlatform.iOS, 'BY', 22),
    (TargetPlatform.iOS, 'US', 24),
    (TargetPlatform.iOS, '', 26),
  ]) {
    testWidgets(
      'Refreshes captions and toggles Lava on ${platform.name} ($region)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        debugDefaultTargetPlatformOverride = platform;
        const channel = MethodChannel('pdd/device_region');
        final messenger = tester.binding.defaultBinaryMessenger;
        final readPlayCountry = DeviceRegion.readPlayCountry;
        DeviceRegion.resetPlayCountry();
        DeviceRegion.readPlayCountry = () async => region;
        messenger.setMockMethodCallHandler(channel, (call) async => region);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(() {
          DeviceRegion.readPlayCountry = readPlayCountry;
          DeviceRegion.resetPlayCountry();
          tester.view.resetDevicePixelRatio();
          tester.view.resetPhysicalSize();
          messenger.setMockMethodCallHandler(channel, null);
        });
        final supportsPlans = PaymentStore.current!.hasBilling;
        var revision = initialRevision;
        var requests = 0;
        var lavaRequests = 0;
        try {
          await http.runWithClient(
            () async {
              for (final enabled in [true, if (supportsPlans) false]) {
                await tester.pumpWidget(
                  MaterialApp(
                    theme: AppTheme.lightTheme,
                    locale: const Locale('ru'),
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    home: PremiumBenefitsScreen(key: ValueKey(revision)),
                  ),
                );
                await tester.pumpAndSettle();
                expect(
                  find.text('Тарифы'),
                  supportsPlans ? findsOneWidget : findsNothing,
                );
                expect(
                  find.byIcon(Icons.bolt_rounded),
                  supportsPlans ? findsOneWidget : findsNothing,
                );
                expect(
                  find.text('Оформить подписку в РФ'),
                  enabled ? findsOneWidget : findsNothing,
                );
                expect(
                  find.byIcon(Icons.credit_card_rounded),
                  enabled ? findsOneWidget : findsNothing,
                );
                expect(tester.takeException(), isNull);
                if (enabled) {
                  await tester.tap(find.text('Оформить подписку в РФ'));
                  await tester.pumpAndSettle();
                  expect(find.byType(AuthModalSheet), findsOneWidget);
                  expect(find.byType(PremiumPlansSheet), findsNothing);
                  Navigator.pop(tester.element(find.byType(AuthModalSheet)));
                  await tester.pumpAndSettle();
                }
                if (!enabled) {
                  await tester.tap(find.text('Тарифы'));
                  await tester.pumpAndSettle();
                  expect(find.byType(PremiumPlansSheet), findsOneWidget);
                  expect(find.text('Оформить подписку в РФ'), findsNothing);
                  Navigator.pop(tester.element(find.byType(PremiumPlansSheet)));
                  await tester.pumpAndSettle();
                }
                revision++;
              }
              await tester.pumpWidget(const SizedBox.shrink());
              // Drain the bounded store availability retries on the test host.
              await tester.pump(const Duration(minutes: 1));
            },
            () => MockClient((r) async {
              if (r.url.path == '/api/paywall-buttons') {
                requests++;
                expect(
                  r.url.queryParameters['store'],
                  PaymentStore.current!.id,
                );
                return http.Response.bytes(
                  utf8.encode(
                    jsonEncode({
                      ...config,
                      'revision': revision,
                      'standard': {...first, 'icon': 'bolt'},
                      'lava': {...second, 'enabled': revision.isEven},
                    }),
                  ),
                  200,
                );
              }
              if (r.url.path == '/api/lava/available') {
                lavaRequests++;
                return http.Response('{"available":true}', 200);
              }
              return http.Response('{}', 404);
            }),
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
        expect(requests, supportsPlans ? 2 : 1);
        expect(lavaRequests, 0);
      },
    );
  }
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'Both slots open the configured destination on ${platform.name}',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        const launch = MethodChannel('plugins.flutter.io/url_launcher');
        final messenger = tester.binding.defaultBinaryMessenger;
        final urls = <Uri>[];
        messenger.setMockMethodCallHandler(launch, (call) async {
          if (call.method == 'launch') {
            urls.add(Uri.parse(call.arguments['url'] as String));
          }
          return true;
        });
        const owner = 'google_fixture';
        final auth = AuthService.instance;
        auth.setSessionForTesting(
          user: UserProfile(
            id: owner,
            name: 'User',
            email: 'person@example.org',
            provider: AuthProviderType.google,
            createdAt: DateTime(2026),
          ),
          token: 'test_session_token',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        );
        addTearDown(() {
          messenger.setMockMethodCallHandler(launch, null);
          auth.setSessionForTesting();
        });
        debugDefaultTargetPlatformOverride = platform;
        var revision = platform == TargetPlatform.android ? 30 : 50;
        final items = <Map<String, Object>>[
          {
            ...second,
            'action': 'link',
            'label': 'Ссылка',
            'url': 'https://example.org/path?a=b#ok',
          },
          {...second, 'action': 'platega', 'label': 'Platega'},
          {...second, 'label': 'Lava.top'},
          if (PaymentStore.current!.hasBilling) first,
        ];
        var current = <String, Object>{};
        var checkouts = 0;
        try {
          await http.runWithClient(
            () async {
              for (final slot in ['standard', 'lava']) {
                for (final item in items) {
                  revision++;
                  current = {
                    ...config,
                    'revision': revision,
                    'standard': {...first, 'enabled': false},
                    'lava': {...second, 'enabled': false},
                    slot: item,
                  };
                  await tester.pumpWidget(
                    MaterialApp(
                      key: ValueKey(revision),
                      theme: AppTheme.lightTheme,
                      locale: const Locale('ru'),
                      localizationsDelegates:
                          AppLocalizations.localizationsDelegates,
                      supportedLocales: AppLocalizations.supportedLocales,
                      home: const PremiumBenefitsScreen(),
                    ),
                  );
                  await tester.pumpAndSettle();
                  expect(find.byType(ElevatedButton), findsOneWidget);
                  final action = item['action'];
                  urls.clear();
                  checkouts = 0;
                  await tester.tap(find.text(item['label'] as String));
                  await tester.pumpAndSettle();
                  if (action == 'plans') {
                    expect(find.byType(PremiumPlansSheet), findsOneWidget);
                    expect(urls, isEmpty);
                  } else if (action == 'lava') {
                    expect(find.byType(MobileCheckoutSheet), findsOneWidget);
                    expect(find.byType(AuthModalSheet), findsNothing);
                    expect(urls, isEmpty);
                    expect(checkouts, 1);
                  } else {
                    expect(
                      urls.single.toString(),
                      action == 'link'
                          ? item['url']
                          : 'https://pdd-drive.app/pay/',
                    );
                  }
                  await tester.pumpWidget(const SizedBox.shrink());
                  await tester.pump(const Duration(minutes: 1));
                  expect(tester.takeException(), isNull);
                }
              }
            },
            () => MockClient((r) async {
              if (r.url.path == '/api/paywall-buttons') {
                return http.Response.bytes(
                  utf8.encode(jsonEncode(current)),
                  200,
                );
              }
              if (r.url.path == '/api/user/lava') {
                checkouts++;
                expect(r.headers['authorization'], 'Bearer test_session_token');
                final body = jsonDecode(r.body) as Map<String, dynamic>;
                expect(body['userId'], owner);
                expect(body['store'], PaymentStore.current!.id);
                expect(body['action'], 'checkout');
                return http.Response(
                  '{"state":"ready","plans":[{"period":"MONTHLY","amount":145,"currency":"RUB"}]}',
                  200,
                );
              }
              return http.Response('{}', 404);
            }),
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }
  testWidgets('Embedded offer keeps both configured actions and a free exit', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    var exits = 0;
    var backs = 0;
    var catalogRequests = 0;
    try {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PremiumBenefitsScreen(
                fromOnboarding: true,
                onBack: () => backs++,
                onDismissed: (_) => exits++,
                dismissLabel: appL10n.onboardingContinueFree,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Тарифы'), findsOneWidget);
          expect(find.text('Оформить подписку в РФ'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('onboarding-back')));
          await tester.pumpAndSettle();
          expect(backs, 1);
          expect(exits, 0);
          await tester.tap(find.byKey(const ValueKey('premium-dismiss-offer')));
          await tester.pumpAndSettle();
          expect(exits, 1);
          expect(catalogRequests, 0);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/pay/catalog') catalogRequests++;
          if (request.url.path == '/api/paywall-buttons') {
            return http.Response.bytes(
              utf8.encode(jsonEncode({...config, 'revision': 100})),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
    } finally {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
