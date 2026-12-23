import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/iap_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'subscription_terms_test.dart' show appleProduct;

class FakeStore extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String?>[];
  final product = appleProduct(1);
  PurchaseStatus nextStatus = PurchaseStatus.purchased;
  int sequence = 0;
  bool failAcknowledgement = false;
  PurchaseParam? lastPurchaseParam;
  bool launchSucceeds = true;
  PurchaseDetails payment(PurchaseStatus status) => PurchaseDetails(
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
    lastPurchaseParam = purchaseParam;
    if (!launchSucceeds) return false;
    updates.add([payment(nextStatus)]);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    if (failAcknowledgement) {
      failAcknowledgement = false;
      throw StateError('temporary store failure');
    }
    completed.add(purchase.purchaseID);
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    updates.add([]);
  }
}



class _StoreKit extends FakeStore {
  static const token = '11111111-1111-5111-8111-111111111111';
  PurchaseStatus? completedStatus;

  @override
  SK2PurchaseDetails payment(PurchaseStatus status) => SK2PurchaseDetails(
    productID: product.id,
    purchaseID: '123456789',
    appAccountToken: token,
    verificationData: PurchaseVerificationData(
      localVerificationData: '',
      serverVerificationData: 'jws',
      source: 'app_store',
    ),
    transactionDate: '0',
    status: status,
  );

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    updates.add([payment(PurchaseStatus.restored)]);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) {
    completedStatus = purchase.status;
    return super.completePurchase(purchase);
  }
}

void main() {
  testWidgets(
    'restore after TLS errors finishes the original StoreKit 2 purchase only after slow verification',
    (tester) async {
      final store = _StoreKit();
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      InAppPurchasePlatform.instance = store;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final iap = IapService.forTesting();
      PackageInfo.setMockInitialValues(
        appName: 'PDD',
        packageName: 'online.pdddrive.israel',
        version: '1.0.2',
        buildNumber: '13',
        buildSignature: '',
      );
      final expiry = DateTime.now().toUtc().add(const Duration(days: 7));
      final user = UserProfile(
        id: 'apple_test',
        name: 'Test',
        email: '',
        provider: AuthProviderType.apple,
        createdAt: DateTime(2026),
      );
      SharedPreferences.setMockInitialValues({
        'auth_user_profile': user.toJson(),
      });
      FlutterSecureStorage.setMockInitialValues({
        'pdd_server_session': jsonEncode({
          'userId': user.id,
          'token': 'session',
          'expiresAt': expiry.toIso8601String(),
        }),
      });
      final checks = <Map>[];
      final slow = Completer<http.Response>();
      final fallback = Completer<http.Response>();
      try {
        await http.runWithClient(
          () async {
            await PremiumService.instance.init();
            await AuthService.instance.init();
            await iap.init();
            expect(AuthService.instance.hasServerSession, isTrue);
            final buying = iap.buyProduct(PremiumTier.monthly);
            for (var i = 0; i < 10 && checks.length < 2; i++) {
              await tester.pump(const Duration(milliseconds: 30));
            }
            expect(store.lastPurchaseParam, isNotNull);
            expect(checks, hasLength(2));
            expect(await buying, PurchaseResult.error);
            expect(iap.lastFailure, PurchaseFailure.verificationPending);
            expect(store.completed, isEmpty);
            expect(PremiumService.instance.isPremium, isFalse);
            bool? restored;
            final restore = iap.restorePurchases().then((ok) => restored = ok);
            await tester.pump();
            await tester.pump(const Duration(seconds: 41));
            expect(restored, isNull);
            expect(checks, hasLength(4));
            expect(store.completed, isEmpty);
            fallback.complete(
              http.Response(
                jsonEncode({
                  'ok': true,
                  'isPremium': true,
                  'premiumExpiresAt': expiry.toIso8601String(),
                }),
                200,
              ),
            );
            await tester.pump();
            expect(await restore, isTrue);
            expect(PremiumService.instance.expiresAt, expiry);
            expect(store.completed, ['123456789']);
            slow.complete(http.Response('{}', 503));
            await tester.pump(const Duration(minutes: 1));
            expect(checks, hasLength(4));
            for (final body in checks) {
              expect(body['userId'], user.id);
              expect(body['transactionId'], '123456789');
              expect(body.containsKey('purchaseToken'), isFalse);
            }
            expect(store.completedStatus, PurchaseStatus.purchased);
            expect(store.completed, ['123456789']);
          },
          () => MockClient((request) async {
            switch (request.url.path) {
              case '/api/user/store/account-token':
                return http.Response(
                  '{"accountToken":"${_StoreKit.token}"}',
                  200,
                );
              case '/api/user/store/status':
                return http.Response('{"configured":true}', 200);
              case '/api/user/purchase':
                checks.add(jsonDecode(request.body) as Map);
                if (checks.length <= 2) throw const HandshakeException('TLS');
                return checks.length == 3 ? slow.future : fallback.future;
              default:
                return http.Response('{"ok":true,"isPremium":false}', 200);
            }
          }),
        );
      } finally {
        iap.dispose();
        await store.updates.close();
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
