import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart'
    show SK2Transaction;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iap_recovery_test.dart' show FakeStore;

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

class _UncertainStore extends _StoreKit {
  final launchOwners = <String?>[];
  int get launches => launchOwners.length;

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    launchOwners.add(purchaseParam.applicationUserName);
    throw PlatformException(code: 'unknown', message: 'StoreKitError');
  }

  SK2Transaction receipt(
    String id, {
    String? sku,
    String? token = _StoreKit.token,
    String date = '10',
  }) => SK2Transaction(
    id: id,
    originalId: id,
    productId: sku ?? product.id,
    purchaseDate: date,
    appAccountToken: token,
    receiptData: 'jws',
  );
}

(DateTime, UserProfile) _mockSession() {
  final expiry = DateTime.now().toUtc().add(const Duration(days: 7));
  final user = UserProfile(
    id: 'apple_test',
    name: 'Test',
    email: '',
    provider: AuthProviderType.apple,
    createdAt: DateTime(2026),
  );
  PackageInfo.setMockInitialValues(
    appName: 'PDD',
    packageName: 'ru.pdd.pddApp',
    version: '2.3.6',
    buildNumber: '87',
    buildSignature: '',
  );
  SharedPreferences.setMockInitialValues({'auth_user_profile': user.toJson()});
  FlutterSecureStorage.setMockInitialValues({
    'pdd_server_session': jsonEncode({
      'userId': user.id,
      'token': 'session',
      'expiresAt': expiry.toIso8601String(),
    }),
  });
  return (expiry, user);
}

void main() {
  testWidgets(
    'ambiguous StoreKit launch verifies only the latest owned unfinished receipt, once',
    (tester) async {
      final store = _UncertainStore();
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      InAppPurchasePlatform.instance = store;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (expiry, user) = _mockSession();
      final receipts = [
        store.receipt('1', token: '22222222-2222-5222-8222-222222222222'),
        store.receipt('2', token: null),
        store.receipt('3', sku: IapService.productId3Months),
        store.receipt('0'),
      ];
      final checks = <Map>[];
      final verification = Completer<http.Response>();
      final late = Completer<List<SK2Transaction>>();
      final afterCancel = Completer<List<SK2Transaction>>();
      final owned = Completer<List<SK2Transaction>>();
      var lookups = 0;
      final iap = IapService.forTesting(
        unfinishedApplePurchases: () => switch (++lookups) {
          1 => late.future,
          2 => afterCancel.future,
          4 => owned.future,
          _ => Future.value(receipts),
        },
      );
      try {
        await http.runWithClient(
          () async {
            await PremiumService.instance.init();
            await AuthService.instance.init();
            await PremiumService.instance.checkForGrant();
            await iap.init();

            // A stuck lookup cannot trap the user or grant a late receipt.
            final stalled = iap.buyProduct(PremiumTier.monthly);
            await tester.pump();
            expect(lookups, 1, reason: iap.lastErrorMessage);
            await tester.pump(const Duration(seconds: 3));
            expect(await stalled, PurchaseResult.error);
            late.complete([store.receipt('4')]);
            await tester.pump();
            expect(checks, isEmpty);
            expect(store.launches, 1);

            // The stream resolves checkout immediately, without waiting
            // for the read or injecting a stale transaction afterwards.
            PurchaseResult? result;
            final canceled = iap
                .buyProduct(PremiumTier.monthly)
                .then((value) => result = value);
            await tester.pump();
            expect(lookups, 2, reason: iap.lastErrorMessage);
            expect(result, isNull, reason: iap.lastErrorMessage);
            store.updates.add([store.payment(PurchaseStatus.canceled)]);
            await tester.pump();
            expect(result, PurchaseResult.canceled);
            await canceled;
            afterCancel.complete([store.receipt('6')]);
            await tester.pump();
            expect(checks, isEmpty);
            expect(store.launches, 2);

            expect(
              await iap.buyProduct(PremiumTier.monthly),
              PurchaseResult.error,
            );
            expect(checks, isEmpty);
            expect(store.completed, isEmpty);
            expect(store.launches, 3);

            receipts.addAll([
              store.receipt('5', date: '7'),
              store.receipt('123456789'),
            ]);
            final buying = iap.buyProduct(PremiumTier.monthly);
            await tester.pump();
            // A replay for a different app account must not consume our
            // payment completer while the matching receipt is being read.
            store.updates.add([
              SK2PurchaseDetails(
                productID: store.product.id,
                purchaseID: receipts.first.id,
                appAccountToken: receipts.first.appAccountToken,
                verificationData: store
                    .payment(PurchaseStatus.purchased)
                    .verificationData,
                transactionDate: '0',
                status: PurchaseStatus.purchased,
              ),
            ]);
            await tester.pump();
            expect(checks, isEmpty);
            expect(store.completed, isEmpty);
            expect(
              (await SharedPreferences.getInstance()).getString(
                'iap_pending_owners_v1',
              ),
              contains(user.id),
            );
            owned.complete(receipts);
            await tester.pump();
            expect(checks.single['transactionId'], '123456789');
            expect(checks.single['userId'], user.id);
            expect(checks.single.containsKey('purchaseToken'), isFalse);
            expect(PremiumService.instance.isPremium, isFalse);
            expect(store.completed, isEmpty);
            store.updates.add([store.payment(PurchaseStatus.purchased)]);
            expect(
              await iap.buyProduct(PremiumTier.monthly),
              PurchaseResult.error,
            );
            await tester.pump();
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
            await tester.pump();
            expect(await buying, PurchaseResult.success);
            expect(PremiumService.instance.isPremium, isTrue);
            expect(store.completed, ['123456789']);
            expect(checks, hasLength(1));
            expect(store.launches, 4);
            expect(store.launchOwners, everyElement(_StoreKit.token));
            expect(lookups, 4);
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
                return verification.future;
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

  testWidgets(
    'restore after TLS errors finishes the original StoreKit 2 purchase only after slow verification',
    (tester) async {
      final store = _StoreKit();
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      InAppPurchasePlatform.instance = store;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final iap = IapService.forTesting();
      final (expiry, user) = _mockSession();
      final checks = <Map>[];
      final slow = Completer<http.Response>();
      final fallback = Completer<http.Response>();
      try {
        await http.runWithClient(
          () async {
            await PremiumService.instance.init();
            await AuthService.instance.init();
            await PremiumService.instance.checkForGrant();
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
