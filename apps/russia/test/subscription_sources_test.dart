import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/subscription_management_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Test',
      packageName: 'example.test',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    SharedPreferences.setMockInitialValues({});
    await initAppDateFormatting();
    updateAppLocale(const Locale('ru'));
    final user = UserProfile(
      id: 'google_renew',
      name: 'Fixture',
      email: '',
      provider: AuthProviderType.google,
      createdAt: DateTime.now(),
    );
    final playUntil = DateTime.now().toUtc().add(const Duration(days: 90));
    final promoUntil = playUntil.add(const Duration(days: 7));
    AuthService.instance.setSessionForTesting(
      user: user,
      token: 'fixture',
      expiresAt: promoUntil,
    );

    final status = {
      'ok': true,
      'isPremium': true,
      'premiumSource': 'promo',
      'premiumExpiresAt': promoUntil.toIso8601String(),
      'user': {
        'id': user.id,
        'autoRenewEnabled': true,
        'isPremium': true,
        'premiumSource': 'promo',
        'premiumExpiresAt': promoUntil.toIso8601String(),
        'entitlements': {
          'appstore': {'expiresAt': playUntil.toIso8601String()},
          'googleplay': {'expiresAt': playUntil.toIso8601String()},
          'promo': {'expiresAt': promoUntil.toIso8601String()},
        },
      },
    };
    final premium = PremiumService.instance;
    await http.runWithClient(
      () => premium.onAuthChanged(user),
      () =>
          MockClient((request) async => http.Response(jsonEncode(status), 200)),
    );
  });
  tearDownAll(() => AuthService.instance.setSessionForTesting());
  testWidgets(
    'Promo extension preserves both store links and an Apple fallback stays in Apple',
    (tester) async {
      final visits = <Uri>[];
      await http.runWithClient(
        () async {
          final premium = PremiumService.instance;
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(400, 840);
          addTearDown(tester.view.reset);
          expect(premium.isPremium, true);
          expect(premium.purchaseStore, 'promo');
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
              locale: const Locale('ru'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SubscriptionManagementSheet(
                  launchSubscription: (uri, mode) async {
                    visits.add(uri);
                    if (visits.length == 1) return false;
                    return true;
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(appL10n.subscriptionNoRenewalNote), findsNothing);
          expect(
            find.text(appL10n.subscriptionManageGooglePlay),
            findsOneWidget,
          );
          final manage = find.text(appL10n.subscriptionManageAppStore);
          await tester.ensureVisible(manage);
          await tester.tap(manage);
          await tester.pumpAndSettle();
          expect(visits.map((uri) => uri.host), [
            'apps.apple.com',
            'apps.apple.com',
          ]);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/user/lava') {
            return http.Response('{"state":"none"}', 200);
          }
          return http.Response('{}', 404);
        }),
      );
    },
  );
}
