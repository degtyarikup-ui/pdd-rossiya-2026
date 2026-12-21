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
