import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/services/iap_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'subscription_terms_test.dart' show appleProduct, playProduct;

class _Store extends InAppPurchasePlatform {
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    expect(ids, {
      'online.pdddrive.israel.sub.month',
      'online.pdddrive.israel.sub.6months',
    });
    final play = defaultTargetPlatform == TargetPlatform.android;
    return ProductDetailsResponse(
      productDetails: [
        if (play) playProduct(1) else appleProduct(1),
        if (play) playProduct(6) else appleProduct(6),
      ],
      notFoundIDs: [],
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Platforms without a store retain free practice', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(CountryConfig.storeSales, isFalse);
    expect(IapService.instance.supportsStoreBilling, isFalse);
    final service = PremiumService.instance;
    expect(service.isPremium, isFalse);
    expect(service.hasPracticeAccess, isTrue);
    expect(service.canAccessFeed, isTrue);
  });
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group('$platform price recovery', () {
      late IapService store;
      final calls = <Set<String>>[];
      final reports = <String>[];
      late ProductDetailsResponse Function(Set<String> ids) reply;
      ProductDetails product(int months) => platform == TargetPlatform.iOS
          ? appleProduct(months)
          : playProduct(months);
      ProductDetailsResponse response(List<ProductDetails> items) =>
          ProductDetailsResponse(productDetails: items, notFoundIDs: []);
      setUp(() {
        calls.clear();
        reports.clear();
        SharedPreferences.setMockInitialValues({});
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        InAppPurchase.instance;
        debugDefaultTargetPlatformOverride = platform;
        InAppPurchasePlatform.instance = _Store();
        final unit = IapService.productRetryUnit;
        IapService.productRetryUnit = Duration.zero;
        store = IapService.forTesting(
          queryPlayProducts: (ids) async {
            calls.add(ids.toSet());
            return reply(ids);
          },
          onProductDiagnostic: (code, context) => reports.add(code),
        );
        addTearDown(() {
          store.dispose();
          IapService.productRetryUnit = unit;
          debugDefaultTargetPlatformOverride = null;
        });
      });
      test(
        'an empty batch can recover with separate product queries',
        () async {
          reply = (ids) {
            if (ids.length > 1) {
              return ProductDetailsResponse(
                productDetails: [],
                notFoundIDs: ids.toList(),
                error: platform == TargetPlatform.iOS
                    ? IAPError(
                        source: 'app_store',
                        code: 'storekit_no_response',
                        message: '',
                      )
                    : null,
              );
            }
            return response([
              product(ids.single == IapService.productIdMonth ? 1 : 6),
            ]);
          };
          await store.loadProducts(phase: ProductLoadPhase.paywall);
          expect(store.hasCompleteStoreProducts, isTrue);
          expect(calls.length, 3);
          expect(reports, isEmpty);
        },
      );
      test(
        'a partial response requests only the missing plan and keeps the first price',
        () async {
          reply = (ids) => response([product(calls.length == 1 ? 1 : 6)]);
          await store.loadProducts(phase: ProductLoadPhase.paywall);
          expect(store.hasCompleteStoreProducts, isTrue);
          expect(calls.last, {IapService.productIdSixMonths});
          expect(reports, isEmpty);
        },
      );
      test(
        'a failed individual request does not hide its successful sibling',
        () async {
          reply = (ids) {
            if (ids.length > 1) return response([]);
            if (ids.single == IapService.productIdMonth) {
              return response([product(1)]);
            }
            throw const FormatException();
          };
          await store.loadProducts(phase: ProductLoadPhase.paywall);
          expect(store.hasProductFor(PremiumTier.monthly), isTrue);
          expect(store.hasProductFor(PremiumTier.sixMonths), isFalse);
          expect(calls.last, {IapService.productIdSixMonths});
          expect(reports, ['invalid_response']);
        },
      );
      test(
        'a product with invalid terms is never accepted on retry',
        () async {
          final invalid = platform == TargetPlatform.iOS
              ? appleProduct(1, price: 0)
              : playProduct(1, period: 'P1W');
          reply = (ids) => response([invalid]);
          await store.loadProducts(phase: ProductLoadPhase.paywall);
          expect(store.hasStoreProducts, isFalse);
          expect(reports, ['products_ineligible']);
        },
      );
      test(
        'checkout never reuses a previous load when the store goes offline',
        () async {
          reply = (ids) => response([product(1), product(6)]);
          await store.loadProducts(phase: ProductLoadPhase.paywall);
          expect(store.hasCompleteStoreProducts, isTrue);
          reply = (ids) => response([]);
          await store.loadProducts(
            phase: ProductLoadPhase.purchase,
            purchaseTier: PremiumTier.monthly,
          );
          expect(store.hasStoreProducts, isFalse);
          expect(store.storeOffer(PremiumTier.monthly), isNull);
          expect(reports, ['products_not_found']);
        },
      );
    });
    test(
      '$platform loads both store prices without granting Premium',
      () async {
        SharedPreferences.setMockInitialValues({});
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        InAppPurchase.instance;
        debugDefaultTargetPlatformOverride = platform;
        InAppPurchasePlatform.instance = _Store();
        final store = IapService.forTesting();
        addTearDown(store.dispose);
        expect(CountryConfig.storeSales, isTrue);
        expect(store.supportsStoreBilling, isTrue);
        await store.loadProducts(phase: ProductLoadPhase.paywall);
        expect(store.hasCompleteStoreProducts, isTrue);
        expect(store.storePrice(PremiumTier.monthly), '₪39.90');
        expect(store.storePrice(PremiumTier.sixMonths), '₪99.90');
        expect(PremiumService.instance.isPremium, isFalse);
        expect(PremiumService.instance.hasPracticeAccess, isFalse);
        expect(PremiumService.instance.canAccessFeed, isTrue);
      },
    );
  }
  test('Israeli store and public links use the matching locale and host', () {
    const config = CountryConfig.current;
    expect(config.appStoreId, '6849475542');
    expect(config.androidPackageName, 'online.pdddrive.israel');
    for (final language in ['he', 'en', 'ru']) {
      for (final url in [
        config.sourceUrl,
        config.termsUrl,
        config.privacyUrl,
      ]) {
        final uri = config.localizedPage(url, language);
        expect(uri.scheme, 'https');
        expect(uri.host, 'pdd-israel-api.sergei-pdd.workers.dev');
        expect(uri.queryParameters['lang'], language);
      }
    }
  });
}
