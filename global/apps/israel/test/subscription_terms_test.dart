import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';
import 'package:pdd_israel/data/services/iap_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';

AppStoreProduct2Details appleProduct(int months, {double? price}) {
  final cost = price ?? (months == 1 ? 39.90 : 99.90);
  return AppStoreProduct2Details.fromSK2Product(
    SK2Product(
      id: months == 1
          ? IapService.productIdMonth
          : IapService.productIdSixMonths,
      displayName: 'Premium',
      description: 'Premium',
      displayPrice: '₪${cost.toStringAsFixed(2)}',
      price: cost,
      type: SK2ProductType.autoRenewable,
      priceLocale: SK2PriceLocale(currencyCode: 'ILS', currencySymbol: '₪'),
      subscription: SK2SubscriptionInfo(
        subscriptionGroupID: 'il',
        promotionalOffers: const [],
        subscriptionPeriod: SK2SubscriptionPeriod(
          value: months,
          unit: SK2SubscriptionPeriodUnit.month,
        ),
      ),
    ),
  );
}

GooglePlayProductDetails playProduct(
  int months, {
  String? period,
  String? plan,
}) {
  final cost = months == 1 ? 39.90 : 99.90;
  return GooglePlayProductDetails.fromProductDetails(
    ProductDetailsWrapper(
      productId: months == 1
          ? IapService.productIdMonth
          : IapService.productIdSixMonths,
      productType: ProductType.subs,
      description: 'Premium',
      name: 'Premium',
      title: 'Premium',
      subscriptionOfferDetails: [
        SubscriptionOfferDetailsWrapper(
          basePlanId: plan ?? (months == 1 ? 'monthly' : 'six-months'),
          offerTags: const [],
          offerIdToken: 'sample',
          pricingPhases: [
            PricingPhaseWrapper(
              billingCycleCount: 0,
              billingPeriod: period ?? 'P${months}M',
              formattedPrice: '₪${cost.toStringAsFixed(2)}',
              priceAmountMicros: (cost * 1000000).round(),
              priceCurrencyCode: 'ILS',
              recurrenceMode: RecurrenceMode.infiniteRecurring,
            ),
          ],
        ),
      ],
    ),
  ).single;
}

void main() {
  for (final months in [1, 6]) {
    test('StoreKit and Play both require exactly $months calendar months', () {
      for (final p in [appleProduct(months), playProduct(months)]) {
        expect(IapOffer.isRegularPlan(p, months: months), isTrue);
        expect(IapOffer.isRegularPlan(p, months: months == 1 ? 6 : 1), isFalse);
        expect(
          IapService.tierForProduct(p.id),
          months == 1 ? PremiumTier.monthly : PremiumTier.sixMonths,
        );
      }
      expect(
        IapOffer.isRegularPlan(
          playProduct(months, plan: 'old'),
          months: months,
        ),
        isFalse,
      );
      for (final period in ['P1W', 'P3M', 'P30D']) {
        expect(
          IapOffer.isRegularPlan(
            playProduct(months, period: period),
            months: months,
          ),
          isFalse,
        );
      }
    });
  }
  test(
    'Changed terms require confirmation and obsolete IDs do not grant a tier',
    () {
      expect(
        IapService.tierForProduct('online.pdddrive.israel.sub.week'),
        isNull,
      );
      expect(
        IapService.tierForProduct('online.pdddrive.israel.sub.3months'),
        isNull,
      );
      expect(
        IapOffer.paid(
          appleProduct(1),
        ).sameTerms(IapOffer.paid(appleProduct(1, price: 49.90))),
        isFalse,
      );
      expect(
        IapOffer.paid(playProduct(6)).sameTerms(IapOffer.paid(playProduct(6))),
        isTrue,
      );
    },
  );
}
