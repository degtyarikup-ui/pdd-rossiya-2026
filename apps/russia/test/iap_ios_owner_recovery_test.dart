import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _IosStore extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String?>[];
  final product = ProductDetails(
    id: 'u.pdd.pddApp.premium.week',
    title: 'Week',
    description: 'Week',
    price: r'$0.99',
    rawPrice: .99,
    currencyCode: 'USD',
  );
  int sequence = 0;
  List<PurchaseDetails> Function()? onBuy;
  List<PurchaseDetails> Function()? onRestore;

  SK2PurchaseDetails sk2(
    PurchaseStatus status, {
    String? appAccountToken,
    String? id,
  }) => SK2PurchaseDetails(
    productID: product.id,
    purchaseID: id ?? '${++sequence}',
    verificationData: PurchaseVerificationData(
      localVerificationData: '',
      serverVerificationData: 'jws',
      source: 'app_store',
    ),
    transactionDate: '0',
    status: status,
    appAccountToken: appAccountToken,
  );

  PurchaseDetails legacy(PurchaseStatus status) => PurchaseDetails(
    purchaseID: '${++sequence}',
    productID: product.id,
    verificationData: PurchaseVerificationData(
      localVerificationData: '',
      serverVerificationData: 'receipt',
      source: 'app_store',
    ),
    transactionDate: '0',
    status: status,
  )..pendingCompletePurchase = true;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async => ProductDetailsResponse(productDetails: [product], notFoundIDs: []);

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    final items = onBuy?.call() ?? const <PurchaseDetails>[];
    if (items.isNotEmpty) updates.add(items);
    return true;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    updates.add(onRestore?.call() ?? const <PurchaseDetails>[]);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completed.add(purchase.purchaseID);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'SK2 foreign appAccountToken rejects locally, clears failed reservations, and delivers when owner signs in',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      final store = _IosStore();
      InAppPurchasePlatform.instance = store;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final iap = IapService.instance;
      addTearDown(() async {
        iap.dispose();
        await store.updates.close();
        debugDefaultTargetPlatformOverride = null;
      });

      const tokenA = '11111111-1111-5111-8111-111111111111';
      const tokenB = '22222222-2222-5222-8222-222222222222';
      final expiry = DateTime.now().toUtc().add(const Duration(days: 7));
      UserProfile user(String id, AuthProviderType provider) => UserProfile(
        id: id,
        name: id,
        email: '',
        provider: provider,
        createdAt: DateTime(2026),
      );
      final userA = user('apple_A', AuthProviderType.apple);
      final userB = user('telegram_B', AuthProviderType.telegram);

      SharedPreferences.setMockInitialValues({
        'auth_user_profile': userB.toJson(),
      });
      FlutterSecureStorage.setMockInitialValues({
        'pdd_server_session': jsonEncode({
          'userId': userB.id,
          'token': 'session-${userB.id}',
          'expiresAt': expiry.toIso8601String(),
        }),
      });

      final verifyCalls = <String>[];
      var offline = false;
      var legacyRejects = true;

      await http.runWithClient(
        () async {
          await PremiumService.instance.init();
          await AuthService.instance.init();
          await iap.init();

          // 1. While offline on a cold start (token not yet cached), unknown account
          // token falls through to pending retry rather than falsely diagnosing
          // an ownership mismatch.
          offline = true;
          store.updates.add([
            store.sk2(
              PurchaseStatus.purchased,
              appAccountToken: tokenA,
              id: 'offline-tx',
            ),
          ]);
          for (var i = 0; i < 20; i++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(iap.lastFailure, PurchaseFailure.verificationPending);
          expect(verifyCalls, isEmpty);
          offline = false;

          // 2. Foreign SK2 restored receipt is stopped locally without server 403.
          store.onRestore = () => [
            store.sk2(PurchaseStatus.restored, appAccountToken: tokenA),
          ];
          expect(await iap.restorePurchases(), isFalse);
          expect(iap.lastFailure, PurchaseFailure.accountMismatch);
          expect(verifyCalls, isEmpty);
          expect(store.completed, isEmpty);

          // 3. Replaying as user B with token B clears B's stale reservation on
          // foreign SK2 delivery and skips /api/user/purchase.
          expect(await iap.buyProduct(PremiumTier.weekly), PurchaseResult.error);
          expect(iap.lastFailure, PurchaseFailure.accountMismatch);
          expect(verifyCalls, isEmpty);
          final prefs = await SharedPreferences.getInstance();
          expect(
            jsonDecode(prefs.getString('iap_pending_owners_v1') ?? '{}'),
            isEmpty,
          );

          // 4. Signing in as the true owner A retries the queued SK2 purchase
          // and completes it in StoreKit.
          expect(
            await AuthService.instance.completeSignInForTesting(userA, 'tok'),
            isTrue,
          );
          for (var i = 0; i < 30; i++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(verifyCalls, ['apple_A']);
          expect(store.completed, ['offline-tx']);

          // 5. Legacy receipt rejected with 403 also clears user B's local
          // reservation so user A is not blocked on iOS afterwards.
          expect(
            await AuthService.instance.completeSignInForTesting(userB, 'tok'),
            isTrue,
          );
          store.onBuy = () => [store.legacy(PurchaseStatus.purchased)];
          expect(await iap.buyProduct(PremiumTier.weekly), PurchaseResult.error);
          expect(iap.lastFailure, PurchaseFailure.accountMismatch);
          expect(verifyCalls, ['apple_A', 'telegram_B']);
          expect(
            jsonDecode(prefs.getString('iap_pending_owners_v1') ?? '{}'),
            isEmpty,
          );

          legacyRejects = false;
          expect(
            await AuthService.instance.completeSignInForTesting(userA, 'tok'),
            isTrue,
          );
          expect(
            await iap.buyProduct(PremiumTier.weekly),
            PurchaseResult.success,
          );
          expect(verifyCalls, ['apple_A', 'telegram_B', 'apple_A']);
        },
        () => MockClient((request) async {
          if (offline) throw http.ClientException('offline');
          if (request.url.path == '/api/auth/session') {
            final body = jsonDecode(request.body) as Map;
            final profile = body['provider'] == 'apple' ? userA : userB;
            return http.Response(
              jsonEncode({
                'user': profile.toMap(),
                'token': 'session-${profile.id}',
                'expiresAt': expiry.toIso8601String(),
              }),
              200,
            );
          }
          if (request.url.path == '/api/user/store/account-token') {
            final auth = request.headers['authorization'] ?? '';
            final token = auth.contains('apple_A') ? tokenA : tokenB;
            return http.Response('{"accountToken":"$token"}', 200);
          }
          if (request.url.path == '/api/user/store/status') {
            return http.Response('{"configured":true}', 200);
          }
          if (request.url.path == '/api/user/purchase') {
            final body = jsonDecode(request.body) as Map;
            verifyCalls.add(body['userId'] as String);
            if (legacyRejects && body['userId'] == 'telegram_B') {
              return http.Response(
                '{"error":"purchase belongs to another account"}',
                403,
              );
            }
            return http.Response(
              jsonEncode({
                'ok': true,
                'isPremium': true,
                'premiumExpiresAt': expiry.toIso8601String(),
              }),
              200,
            );
          }
          return http.Response('{"ok":true,"isPremium":false}', 200);
        }),
      );
    },
  );
}
