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
    final uri = LavaSubscription.checkout(owner, android: true);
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
    expect(LavaSubscription.checkout(owner, android: true), isNot(uri));
  });

  testWidgets(
    'cancellation requires confirmation and the current server reference',
    (tester) async {
      var cancelled = 0;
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
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          expect(cancelled, 0);
          expect(find.text(appL10n.lavaConfirm), findsOneWidget);
          await shot('confirm');
          await tester.tap(find.text(appL10n.lavaKeep));
          await tester.pumpAndSettle();
          expect(cancelled, 0);
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          await tester.tap(find.text(appL10n.lavaConfirmAction));
          await tester.pumpAndSettle();
          expect(cancelled, 1);
          expect(find.text(appL10n.lavaOff), findsOneWidget);
          expect(find.text(appL10n.lavaStop), findsNothing);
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
}
