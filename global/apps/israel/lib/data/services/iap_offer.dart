import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

/// Terms shown before opening the native store confirmation sheet.
class IapOffer {
  IapOffer.paid(this.product);

  final ProductDetails product;

  static String? _appleGroup(ProductDetails product) =>
      product is AppStoreProduct2Details
      ? product.sk2Product.subscription?.subscriptionGroupID
      : null;

  bool sameTerms(IapOffer other) =>
      product.id == other.product.id &&
      product.price == other.product.price &&
      product.rawPrice == other.product.rawPrice &&
      product.currencyCode == other.product.currencyCode &&
      _appleGroup(product) == _appleGroup(other.product) &&
      _playPlan(product)?.basePlanId == _playPlan(other.product)?.basePlanId;

  static SubscriptionOfferDetailsWrapper? _playPlan(ProductDetails product) {
    if (product is! GooglePlayProductDetails) return null;
    final index = product.subscriptionIndex;
    final plans = product.productDetails.subscriptionOfferDetails;
    if (index == null || plans == null || index >= plans.length) return null;
    return plans[index];
  }

  static bool isRegularPlan(ProductDetails product, {required int months}) {
    if ((months != 1 && months != 6) ||
        product.rawPrice <= 0 ||
        product.price.isEmpty ||
        product.currencyCode.isEmpty) {
      return false;
    }
    if (product is GooglePlayProductDetails) {
      final plan = _playPlan(product);
      if (plan == null ||
          plan.basePlanId != (months == 1 ? 'monthly' : 'six-months') ||
          plan.offerId != null ||
          plan.offerIdToken.isEmpty ||
          plan.installmentPlanDetails != null ||
          plan.pricingPhases.length != 1) {
        return false;
      }
      final phase = plan.pricingPhases.single;
      return phase.priceAmountMicros > 0 &&
          phase.recurrenceMode == RecurrenceMode.infiniteRecurring &&
          phase.billingPeriod == 'P${months}M';
    }
    if (product is AppStoreProduct2Details) {
      final sub = product.sk2Product.subscription;
      if (sub == null ||
          product.sk2Product.type != SK2ProductType.autoRenewable) {
        return false;
      }
      final period = sub.subscriptionPeriod;
      return period.unit == SK2SubscriptionPeriodUnit.month &&
          period.value == months &&
          !sub.promotionalOffers.any(
            (o) => o.type == SK2SubscriptionOfferType.introductory,
          );
    }
    // This app uses StoreKit 2. Unknown subscription terms are never sold.
    return false;
  }
}
