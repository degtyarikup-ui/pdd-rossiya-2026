import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// Replace only the native store boundary; exercise the real payment services.
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/premium_benefits_screen.dart';
import 'package:pdd_app/presentation/widgets/premium_celebration_screen.dart';
import 'package:pdd_app/presentation/widgets/premium_paywall_sheet.dart';
import 'package:pdd_app/presentation/widgets/premium_plans_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PendingStore extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String?>[];
  final products = [
    ProductDetails(
      id: 'ru.pdd.pddApp.sub.6months',
      title: '6M',
      description: '6M',
      price: '690 ₽',
      rawPrice: 690,
      currencyCode: 'RUB',
    ),
    ProductDetails(
      id: 'ru.pdd.pddApp.sub.3months',
      title: 'Quarter',
      description: 'Quarter',
      price: '290 ₽',
      rawPrice: 290,
      currencyCode: 'RUB',
    ),
    ProductDetails(
      id: 'ru.pdd.pddApp.sub.1month',
      title: 'Month',
      description: 'Month',
      price: '99 ₽',
      rawPrice: 99,
      currencyCode: 'RUB',
    ),
  ];
  final purchases = <PurchaseParam>[];
  final productQueries = <Set<String>>[];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    productQueries.add(ids);
    return ProductDetailsResponse(productDetails: products, notFoundIDs: []);
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    purchases.add(purchaseParam);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completed.add(purchase.purchaseID);
  }

  void confirm([String purchaseId = 'busy-plan-purchase']) {
    updates.add([
      PurchaseDetails(
        purchaseID: purchaseId,
        productID: purchases.last.productDetails.id,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: 'verified-test-receipt',
          source: 'app_store',
        ),
        transactionDate: '0',
        status: PurchaseStatus.purchased,
      )..pendingCompletePurchase = true,
    ]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'pending store purchase locks plans and verified success closes both routes',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      final store = _PendingStore();
      InAppPurchasePlatform.instance = store;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final iap = IapService.instance;
      final expiry = DateTime.now().toUtc().add(const Duration(days: 90));
      final user = UserProfile(
        id: 'apple_busy_test',
        name: 'Test',
        email: 'test@example.com',
        provider: AuthProviderType.apple,
        createdAt: DateTime(2026),
      );
      // Auth initialization checks the package ID before restoring a session.
      PackageInfo.setMockInitialValues(
        appName: 'PDD',
        packageName: 'ru.pdd.pddApp',
        version: '2.2.11',
        buildNumber: '1',
        buildSignature: '',
      );
      SharedPreferences.setMockInitialValues({
        'auth_user_profile': user.toJson(),
      });
      FlutterSecureStorage.setMockInitialValues({
        'pdd_server_session': jsonEncode({
          'userId': user.id,
          'token': 'test-session',
          'expiresAt': expiry.toIso8601String(),
        }),
      });
      final verification = Completer<http.Response>();
      final reconciliation = Completer<http.Response>();
      var verificationStarted = false;
      var gateCompleted = false;
      bool? gateResult;

      Future<void> pumpUntil(bool Function() ready) async {
        for (var i = 0; i < 50 && !ready(); i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(ready(), isTrue);
      }

      try {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await http.runWithClient(
          () async {
            await PremiumService.instance.init();
            await AuthService.instance.init();
            await iap.init();
            expect(AuthService.instance.hasServerSession, isTrue);
            await tester.pumpWidget(
              MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () async {
                        gateResult = await PremiumPaywallSheet.show(context);
                        gateCompleted = true;
                      },
                      child: const Text('Open premium'),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('Open premium'));
            await tester.pumpAndSettle();
            // Even with trials enabled, the benefits screen only needs buttons.
            expect(store.productQueries, isEmpty);
            await tester.tap(find.byKey(const ValueKey('premium-show-plans')));
            await tester.pumpAndSettle();
            expect(
              store.productQueries.single,
              contains(IapService.productIdQuarterTrial),
            );
            final purchase = find.byKey(
              const ValueKey('premium-plans-purchase'),
            );
            await tester.ensureVisible(purchase);
            await tester.pumpAndSettle();

            // Both taps reach the original callback before the disabled
            // button has rebuilt; the operation guard must reject the second.
            await tester.tap(purchase);
            await tester.tap(purchase);
            await pumpUntil(() => store.purchases.isNotEmpty);
            expect(store.purchases, hasLength(1));
            expect(store.productQueries, hasLength(2));
            expect(store.productQueries.last, store.productQueries.first);
            expect(
              store.purchases.single.productDetails.id,
              IapService.productId3Months,
            );
            expect(tester.widget<ElevatedButton>(purchase).onPressed, isNull);
            expect(
              find.byKey(const ValueKey('premium-plans-close')),
              findsNothing,
            );
            for (final tier in PremiumTier.offered) {
              final card = find.byKey(ValueKey('premium-plan-${tier.name}'));
              final tap = find.descendant(
                of: card,
                matching: find.byType(InkWell),
              );
              expect(tester.widget<InkWell>(tap).onTap, isNull);
            }
            expect(
              tester
                  .widget<TextButton>(
                    find.widgetWithText(TextButton, appL10n.paywallRestore),
                  )
                  .onPressed,
              isNull,
            );

            await tester.binding.handlePopRoute();
            await tester.pump();
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await tester.pump();
            await tester.tapAt(const Offset(2, 2));
            await tester.pump();
            expect(find.byType(PremiumPlansSheet), findsOneWidget);
            expect(gateCompleted, isFalse);

            // A lost response must not trap the user or start a new payment.
            await tester.pump(const Duration(seconds: 61));
            expect(find.text(appL10n.mobileStatusDelayed), findsOneWidget);
            expect(purchase, findsNothing);
            expect(iap.storeResponseDelayed, isTrue);
            expect(PremiumService.instance.isPremium, isFalse);
            expect(
              find.byKey(const ValueKey('premium-plans-close')),
              findsOneWidget,
            );
            store.confirm();
            await pumpUntil(() => verificationStarted);
            expect(find.byType(PremiumPlansSheet), findsOneWidget);
            expect(PremiumService.instance.isPremium, isFalse);
            verification.complete(
              http.Response(
                jsonEncode({
                  'ok': true,
                  'isPremium': true,
                  'premiumExpiresAt': expiry.toIso8601String(),
                }),
                200,
              ),
            );
            // The purchase is celebrated before the gate learns about it.
            await pumpUntil(
              () => find.byType(PremiumCelebrationScreen).evaluate().isNotEmpty,
            );
            expect(gateCompleted, isFalse);
            // Its seal keeps twinkling, so wait for the entrance, not idle.
            await tester.pump(const Duration(seconds: 2));
            await tester.tap(find.text(appL10n.premiumCelebrationAction));
            await pumpUntil(() => gateCompleted);
            await tester.pumpAndSettle();
            expect(find.byType(PremiumCelebrationScreen), findsNothing);
            expect(gateResult, isTrue);
            expect(iap.storeResponseDelayed, isFalse);
            expect(PremiumService.instance.isPremium, isTrue);
            expect(store.purchases, hasLength(1));
            expect(store.completed, ['busy-plan-purchase']);
            expect(find.byType(PremiumPlansSheet), findsNothing);
            expect(find.byType(PremiumBenefitsScreen), findsNothing);
            expect(find.byType(PremiumPaywallSheet), findsNothing);
            // Closing the stalled sheet keeps the existing purchase alive.
            await PremiumService.instance.checkForGrant();
            gateCompleted = false;
            await tester.tap(find.text('Open premium'));
            await tester.pumpAndSettle();
            final plans = find.byKey(const ValueKey('premium-show-plans'));
            await tester.tap(plans);
            await tester.pumpAndSettle();
            await tester.ensureVisible(purchase);
            await tester.tap(purchase);
            await pumpUntil(() => store.purchases.length == 2);
            await tester.pump(const Duration(seconds: 61));
            final close = find.byKey(const ValueKey('premium-plans-close'));
            await tester.ensureVisible(close);
            await tester.pumpAndSettle();
            await tester.tap(close);
            await tester.pumpAndSettle();
            await tester.tap(plans);
            await tester.pump();
            expect(find.byType(PremiumPlansSheet), findsNothing);
            expect(store.purchases, hasLength(2));
            expect(PremiumService.instance.isPremium, isFalse);
            store.confirm('while-closed');
            await pumpUntil(() => store.completed.contains('while-closed'));
            await tester.pump(const Duration(seconds: 4));
            expect(PremiumService.instance.isPremium, isTrue);
            expect(iap.storeResponseDelayed, isFalse);
            expect(find.byType(PremiumBenefitsScreen), findsOneWidget);
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            await pumpUntil(() => gateCompleted);
            // A later purchase can be credited despite a lost verification
            // response. Leave the sheet open while the account sync recovers.
            await PremiumService.instance.checkForGrant();
            expect(PremiumService.instance.isPremium, isFalse);
            gateCompleted = false;
            await tester.tap(find.text('Open premium'));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('premium-show-plans')));
            await tester.pumpAndSettle();
            await tester.ensureVisible(purchase);
            await tester.tap(purchase);
            await pumpUntil(() => store.purchases.length == 3);
            store.confirm('late-purchase');
            await pumpUntil(
              () => find
                  .text(appL10n.purchaseVerificationPending)
                  .evaluate()
                  .isNotEmpty,
            );
            expect(find.byType(PremiumPlansSheet), findsOneWidget);
            reconciliation.complete(await verification.future);
            await pumpUntil(
              () => find.byType(PremiumCelebrationScreen).evaluate().isNotEmpty,
            );
            await tester.pump(const Duration(seconds: 2));
            await tester.tap(find.text(appL10n.premiumCelebrationAction));
            await pumpUntil(() => gateCompleted);
            expect(gateResult, isTrue);
            expect(store.completed, ['busy-plan-purchase', 'while-closed']);
            expect(tester.takeException(), isNull);
            await tester.pump(const Duration(seconds: 4));
            await tester.pumpAndSettle();
          },
          () => MockClient((request) async {
            switch (request.url.path) {
              case '/api/pay/catalog':
                return http.Response(
                  jsonEncode({
                    'version': 1,
                    'tariffs': {
                      'weekly': {'days': 7, 'priceRub': 99},
                      'threeMonths': {'days': 90, 'priceRub': 370},
                    },
                    'storeTrials': {'appstore': true},
                    'nativeQuarter': {'appstore': 'standard'},
                  }),
                  200,
                );
              case '/api/paywall-buttons':
                return http.Response(
                  jsonEncode({
                    'revision': 1,
                    'standard': {'enabled': true, 'label': 'Subscribe'},
                    'lava': {'enabled': false, 'label': 'Other'},
                  }),
                  200,
                );
              case '/api/user/store/status':
                return http.Response('{"configured":true}', 200);
              case '/api/user/store/account-token':
                return http.Response(
                  '{"accountToken":"11111111-1111-5111-8111-111111111111"}',
                  200,
                );
              case '/api/user/status' when store.purchases.length == 3:
                return reconciliation.future;
              case '/api/user/purchase' when store.purchases.length == 3:
                return http.Response('{}', 503);
              case '/api/user/purchase':
                verificationStarted = true;
                return verification.future;
              default:
                return http.Response('{"ok":true,"isPremium":false}', 200);
            }
          }),
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        iap.dispose();
        await store.updates.close();
        debugDefaultTargetPlatformOverride = null;
        updateAppLocale(const Locale('ru'));
      }
    },
  );
}
