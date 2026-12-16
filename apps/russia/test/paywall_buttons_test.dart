import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/premium_plans_sheet.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/data/services/paywall_buttons.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/premium_benefits_screen.dart';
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
  test('No external actions in either slot for store-only users', () {
    for (final action in ['lava', 'platega', 'link']) {
      final external = {
        ...second,
        'action': action,
        'url': 'https://example.org/test',
      };
      final model = PaywallButtons.parse({
        ...config,
        'standard': external,
        'lava': first,
      })!;
      final visible = model.visible(external: false, lavaAvailable: true);
      expect(visible.standard, isFalse);
      expect(visible.lava, isTrue);
      expect(visible.second.action, PaywallAction.plans);
      final only = PaywallButtons.parse({
        ...config,
        'standard': external,
        'lava': external,
      })!;
      expect(
        only.visible(external: false, lavaAvailable: true),
        same(PaywallButtons.fallback),
      );
      expect(
        only.visible(external: true, lavaAvailable: true).first.action.name,
        action,
      );
    }
  });
  test('Reject invalid actions and URLs, always retain a path to plans', () {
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
    expect(
      model.visible(external: true, lavaAvailable: false),
      same(PaywallButtons.fallback),
    );
    expect(
      model.visible(external: true, lavaAvailable: true).standard,
      isFalse,
    );
  });
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('Refreshes captions and filters Lava on ${platform.name}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = platform;
      const channel = MethodChannel('pdd/device_region');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async => 'RU');
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(() {
        tester.view.resetDevicePixelRatio();
        tester.view.resetPhysicalSize();
        messenger.setMockMethodCallHandler(channel, null);
      });
      final android = platform == TargetPlatform.android;
      var revision = android ? 10 : 20;
      var requests = 0;
      var lavaRequests = 0;
      try {
        await http.runWithClient(
          () async {
            for (final enabled in [true, false]) {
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
              expect(find.text('Тарифы'), findsOneWidget);
              expect(
                find.text('Оформить подписку в РФ'),
                android && enabled ? findsOneWidget : findsNothing,
              );
              expect(
                find.byIcon(Icons.credit_card_rounded),
                android && enabled ? findsOneWidget : findsNothing,
              );
              expect(tester.takeException(), isNull);
              if (android && enabled) {
                await tester.tap(find.text('Оформить подписку в РФ'));
                await tester.pumpAndSettle();
                expect(find.byType(AuthModalSheet), findsOneWidget);
                expect(find.byType(PremiumPlansSheet), findsNothing);
                Navigator.pop(tester.element(find.byType(AuthModalSheet)));
                await tester.pumpAndSettle();
              }
              if (!android && enabled) {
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
            // Drain the bounded StoreKit availability retries on the test host.
            if (!android) await tester.pump(const Duration(minutes: 1));
          },
          () => MockClient((r) async {
            if (r.url.path == '/api/paywall-buttons') {
              requests++;
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode({
                    ...config,
                    'revision': revision,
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
      expect(requests, 2);
      expect(lavaRequests, android ? 1 : 0);
    });
  }
}
