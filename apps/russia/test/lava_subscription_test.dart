import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/presentation/widgets/premium_banner_card.dart';
import 'package:flutter/services.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/lava_subscription.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/subscription_management_sheet.dart';

void main() {
  const owner = 'google_fixture';
  setUpAll(() async {
    await initAppDateFormatting();
    final fonts = FontLoader('Onest');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/Onest-$weight.ttf'));
    }
    await fonts.load();
    if (const bool.fromEnvironment('LAVA_CAPTURE')) {
      final icons = FontLoader('MaterialIcons');
      icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    }
    SharedPreferences.setMockInitialValues({
      'premium_purchase_store': 'lava',
      'premium_is_active': true,
      'premium_owner_id': owner,
      'premium_expires_at': DateTime.parse(
        '2030-01-19T10:00:00Z',
      ).millisecondsSinceEpoch,
    });
    await PremiumService.instance.init();
  });
  setUp(() {
    final auth = AuthService.instance;
    auth.setSessionForTesting(
      user: UserProfile(
        id: owner,
        name: 'User',
        email: 'u@example.org',
        provider: AuthProviderType.google,
        createdAt: DateTime(2026),
      ),
      token: 'fixture',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    addTearDown(() => auth.setSessionForTesting());
  });
  test('handoff only carries a fresh account check in the fragment', () {
    final uri = LavaSubscription.checkout(owner, origin: LavaOrigin.android);
    expect(uri.removeFragment().toString(), 'https://pdd-drive.app/lava/');
    expect(uri.toString(), isNot(contains(owner)));
    final fields = Uri.splitQueryString(uri.fragment);
    expect(fields['from'], 'android');
    final pair = fields['match']!.split('.');
    expect(pair.first.length, 32);
    expect(
      pair.last,
      sha256.convert(utf8.encode('${pair.first}:$owner')).toString(),
    );
    expect(
      LavaSubscription.checkout(owner, origin: LavaOrigin.android),
      isNot(uri),
    );
  });

  testWidgets(
    'cancellation requires confirmation and the current server reference',
    (tester) async {
      var cancelled = 0;
      var statusCalls = 0;
      await http.runWithClient(
        () async {
          const capture = ValueKey('capture');
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 750);
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            RepaintBoundary(
              key: capture,
              child: ProviderScope(
                overrides: [isPremiumProvider.overrideWithValue(true)],
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.lightTheme,
                  locale: const Locale('ru'),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(disableAnimations: true),
                    child: child!,
                  ),
                  home: const Scaffold(
                    body: Padding(
                      padding: EdgeInsets.fromLTRB(16, 60, 16, 0),
                      child: PremiumBannerCard(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(appL10n.lavaManage));
          await tester.pumpAndSettle();
          Future<void> shot(String name) async {
            if (!const bool.fromEnvironment('LAVA_CAPTURE')) return;
            await tester.runAsync(() async {
              final ctx = tester.element(find.byType(LavaManagement));
              for (final id in ['car', 'rays_lime']) {
                await precacheImage(
                  AssetImage('assets/images/premium/$id.png'),
                  ctx,
                );
              }
            });
            await tester.pumpAndSettle();
            await tester.runAsync(() async {
              final boundary = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(capture),
              );
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              image.dispose();
              final dir = Directory('output/lava-ui')
                ..createSync(recursive: true);
              await File(
                '${dir.path}/$name.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
            });
          }

          await shot('renewal');
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaOn), findsOneWidget);
          // Expiry date is shown once (next charge), never duplicated on the pass.
          expect(find.textContaining('2030'), findsOneWidget);
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          expect(cancelled, 0);
          expect(statusCalls, 1);
          expect(find.text(appL10n.lavaConfirm), findsOneWidget);
          await shot('confirm');
          await tester.tap(find.text(appL10n.lavaKeep));
          await tester.pumpAndSettle();
          expect(cancelled, 0);
          expect(statusCalls, 1);
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          await tester.tap(find.text(appL10n.lavaConfirmAction));
          await tester.pumpAndSettle();
          expect(cancelled, 1);
          expect(find.text(appL10n.lavaOff), findsOneWidget);
          expect(find.text(appL10n.lavaStop), findsNothing);
          // Expiry date appears once on the pass, never duplicated in the card.
          expect(find.textContaining('2030'), findsOneWidget);
          await shot('cancelled');
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          expect(request.url.path, '/api/user/lava');
          final data = jsonDecode(request.body);
          expect(data['userId'], owner);
          if (data['action'] == 'cancel') {
            expect(data['reference'], 'current');
            cancelled++;
          } else {
            statusCalls++;
          }
          return http.Response(
            jsonEncode({
              'state': 'paid',
              'amount': 145,
              'period': 'MONTHLY',
              'expiresAt': '2030-01-19T10:00:00Z',
              'renewing': cancelled == 0,
              'reference': 'current',
            }),
            200,
          );
        }),
      );
    },
  );

  testWidgets(
    'an uncertain cancellation is checked by status only, including for overlapping access',
    (tester) async {
      final actions = <String>[];
      await http.runWithClient(
        () async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 740);
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.4)),
                child: child!,
              ),
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: LavaManagement(fallback: SizedBox.shrink()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaOn), findsOneWidget);
          expect(find.textContaining('90'), findsOneWidget);
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(appL10n.lavaConfirmAction));
          await tester.tap(find.text(appL10n.lavaConfirmAction));
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaUnconfirmed), findsOneWidget);
          expect(find.text(appL10n.lavaOff), findsNothing);
          expect(actions, ['status', 'cancel']);
          await tester.tap(find.text(appL10n.lavaRetry));
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaOff), findsOneWidget);
          expect(actions, ['status', 'cancel', 'status']);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          final action = jsonDecode(request.body)['action'] as String;
          actions.add(action);
          if (action == 'cancel') return http.Response('{}', 502);
          return http.Response(
            jsonEncode({
              'state': 'paid',
              'amount': 370,
              'period': 'PERIOD_90_DAYS',
              'expiresAt': '2030-01-19T10:00:00Z',
              'renewing': actions.length == 1,
              'reference': 'current',
            }),
            200,
          );
        }),
      );
    },
  );

  testWidgets('a different source with no Lava contract keeps its controls', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: LavaManagement(fallback: Text('store'))),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('store'), findsOneWidget);
        expect(find.text(appL10n.lavaStop), findsNothing);
      },
      () =>
          MockClient((request) async => http.Response('{"state":"none"}', 200)),
    );
  });

  test(
    'management retains the USD price and defaults legacy orders to RUB',
    () async {
      final data = {
        'state': 'paid',
        'amount': 1.74,
        'period': 'MONTHLY',
        'expiresAt': '2030-01-19T10:00:00Z',
        'renewing': true,
        'reference': 'current',
      };
      for (final currency in [null, 'USD']) {
        await http.runWithClient(
          () async {
            final plan = await LavaSubscription.manage();
            expect(plan?.currency, currency ?? 'RUB');
            expect(plan?.amount, 1.74);
          },
          () => MockClient(
            (_) async => http.Response(
              jsonEncode({...data, 'currency': ?currency}),
              200,
            ),
          ),
        );
      }
    },
  );

  test(
    'a cancellation response for another contract cannot confirm success',
    () async {
      await http.runWithClient(
        () async {
          await expectLater(
            LavaSubscription.manage(cancel: 'current'),
            throwsStateError,
          );
        },
        () => MockClient(
          (request) async => http.Response(
            jsonEncode({
              'state': 'paid',
              'amount': 145,
              'period': 'MONTHLY',
              'expiresAt': '2030-01-19T10:00:00Z',
              'renewing': false,
              'reference': 'other',
            }),
            200,
          ),
        ),
      );
    },
  );

  testWidgets(
    'all dark and light subscription sheet states render cleanly without date duplication',
    (tester) async {
      const capture = ValueKey('all-states-capture');
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 780);
      addTearDown(tester.view.reset);

      Future<void> shot(String name) async {
        if (!const bool.fromEnvironment('LAVA_CAPTURE')) return;
        await tester.runAsync(() async {
          final ctx = tester.element(find.byType(SubscriptionManagementSheet));
          for (final id in ['car', 'rays_lime']) {
            await precacheImage(
              AssetImage('assets/images/premium/$id.png'),
              ctx,
            );
          }
        });
        await tester.pump();
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(capture),
          );
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final dir = Directory('output/lava-ui')..createSync(recursive: true);
          await File(
            '${dir.path}/$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        });
      }

      Future<void> openSheet({
        required ThemeData theme,
        required String? store,
        required DateTime? expiresAt,
        String language = 'ru',
        double textScale = 1.0,
      }) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          RepaintBoundary(
            key: capture,
            child: ProviderScope(
              overrides: [isPremiumProvider.overrideWithValue(true)],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: theme,
                locale: Locale(language),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: true,
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  body: Builder(
                    builder: (ctx) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 60, 16, 0),
                      child: Column(
                        children: [
                          const PremiumBannerCard(),
                          TextButton(
                            key: const ValueKey('open-sheet'),
                            onPressed: () => showModalBottomSheet<void>(
                              context: ctx,
                              isScrollControlled: true,
                              useSafeArea: true,
                              backgroundColor: Colors.transparent,
                              barrierColor: Colors.black.withValues(
                                alpha: 0.52,
                              ),
                              sheetAnimationStyle: AnimationStyle.noAnimation,
                              constraints: const BoxConstraints(maxWidth: 600),
                              builder: (_) => SubscriptionManagementSheet(
                                useTestOverrides: true,
                                testPurchaseStore: store,
                                testExpiresAt: expiresAt,
                              ),
                            ),
                            child: const Text('open'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('open-sheet')));
        await tester.pump();
      }

      // 1. Dark mode: loading -> renewing -> confirm -> cancelled
      final gate = Completer<void>();
      var cancelled = false;
      await http.runWithClient(
        () async {
          await openSheet(
            theme: AppTheme.darkTheme,
            store: 'lava',
            expiresAt: DateTime(2027, 1, 15, 0, 1),
          );
          await tester.pump();
          expect(find.text(appL10n.lavaChecking), findsOneWidget);
          await shot('dark_loading');

          gate.complete();
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaOn), findsOneWidget);
          expect(find.textContaining('2027'), findsOneWidget);
          await shot('dark_renewal');

          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaConfirm), findsOneWidget);
          await shot('dark_confirm');

          await tester.tap(find.text(appL10n.lavaConfirmAction));
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaOff), findsOneWidget);
          expect(find.text(appL10n.done), findsNothing);
          expect(find.textContaining('2027'), findsOneWidget);
          await shot('dark_cancelled');
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          final data = jsonDecode(request.body);
          if (data['action'] == 'status') await gate.future;
          if (data['action'] == 'cancel') cancelled = true;
          return http.Response(
            jsonEncode({
              'state': 'paid',
              'amount': 145,
              'period': 'MONTHLY',
              'expiresAt': '2027-01-15T00:01:00Z',
              'renewing': !cancelled,
              'reference': 'ref-dark',
            }),
            200,
          );
        }),
      );

      // 2. Dark mode: error / unconfirmed
      await http.runWithClient(() async {
        await openSheet(
          theme: AppTheme.darkTheme,
          store: 'lava',
          expiresAt: DateTime(2027, 1, 15, 0, 1),
        );
        await tester.pumpAndSettle();
        expect(find.text(appL10n.lavaErrorTitle), findsOneWidget);
        expect(find.text(appL10n.lavaRetry), findsOneWidget);
        expect(find.text(appL10n.subscriptionSupportAction), findsOneWidget);
        await shot('dark_error');
        expect(tester.takeException(), isNull);
      }, () => MockClient((_) async => http.Response('{}', 502)));

      // 3. Dark mode: App Store & One-time (no Lava contract)
      await http.runWithClient(() async {
        await openSheet(
          theme: AppTheme.darkTheme,
          store: 'appstore',
          expiresAt: DateTime(2027, 1, 15, 0, 1),
        );
        await tester.pumpAndSettle();
        expect(find.text(appL10n.subscriptionManageAppStore), findsOneWidget);
        expect(find.textContaining('2027'), findsOneWidget);
        await shot('dark_appstore');

        await openSheet(
          theme: AppTheme.darkTheme,
          store: null,
          expiresAt: DateTime(2027, 1, 15, 0, 1),
        );
        await tester.pumpAndSettle();
        expect(find.text(appL10n.subscriptionNoRenewalTitle), findsOneWidget);
        expect(find.text(appL10n.done), findsNothing);
        expect(find.textContaining('2027'), findsOneWidget);
        await shot('dark_onetime');

        // 4. Narrow phone + large text across locales (ru/en/kk)
        tester.view.physicalSize = const Size(320, 700);
        for (final lang in ['ru', 'en', 'kk']) {
          await openSheet(
            theme: AppTheme.darkTheme,
            store: 'googleplay',
            expiresAt: DateTime(2027, 1, 15, 0, 1),
            language: lang,
            textScale: 1.6,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }, () => MockClient((_) async => http.Response('{"state":"none"}', 200)));

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('error state support button invokes support callback', (
    tester,
  ) async {
    var supportOpened = 0;
    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: LavaManagement(onOpenSupport: () => supportOpened++),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(appL10n.lavaRetry), findsOneWidget);
      expect(find.text(appL10n.subscriptionSupportAction), findsOneWidget);
      await tester.tap(find.text(appL10n.subscriptionSupportAction));
      await tester.pumpAndSettle();
      expect(supportOpened, 1);
    }, () => MockClient((_) async => http.Response('{}', 502)));
  });
}
