import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

const serbiaWeek = 'rs.pdd.pddapp.sub.week';
const serbiaQuarter = 'rs.pdd.pddapp.sub.3months.v2';
const serbiaQuarterTrial = 'rs.pdd.pddapp.sub.3months.trial3d';
const serbiaProductIds = {serbiaWeek, serbiaQuarter, serbiaQuarterTrial};

class SerbiaOffer {
  const SerbiaOffer({
    required this.productId,
    required this.basePlanId,
    required this.price,
    required this.period,
    this.trialDays = 0,
  });

  final String productId;
  final String basePlanId;
  final String price;
  final String period;
  final int trialDays;
}

abstract interface class SerbiaStore {
  Stream<List<PurchaseDetails>> get updates;
  Future<bool> available();
  Future<List<SerbiaOffer>> loadOffers();
  Future<List<PurchaseDetails>> owned();
  Future<bool> launch(SerbiaOffer offer);
}

class GoogleSerbiaStore implements SerbiaStore {
  final _play = InAppPurchase.instance;
  Map<SerbiaOffer, GooglePlayProductDetails> _products = {};

  @override
  Stream<List<PurchaseDetails>> get updates => _play.purchaseStream;

  @override
  Future<bool> available() => _play.isAvailable();

  @override
  Future<List<SerbiaOffer>> loadOffers() async {
    final response = await _play.queryProductDetails(serbiaProductIds);
    if (response.error != null) {
      throw StateError('Google Play catalog unavailable');
    }
    String country = '';
    try {
      country = await _play.countryCode().timeout(const Duration(seconds: 4));
    } catch (_) {
      // Only a confirmed eligible storefront can display the trial.
    }
    _products = selectSerbiaOffers(response.productDetails, country);
    return List.unmodifiable(_products.keys);
  }

  @override
  Future<List<PurchaseDetails>> owned() async {
    final android = _play
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final response = await android.queryPastPurchases();
    if (response.error != null) {
      throw StateError('Google Play purchases unavailable');
    }
    return response.pastPurchases;
  }

  @override
  Future<bool> launch(SerbiaOffer offer) {
    final product = _products[offer];
    if (product == null) return Future.value(false);
    return _play.buyNonConsumable(
      purchaseParam: GooglePlayPurchaseParam(
        productDetails: product,
        offerToken: product.offerToken,
      ),
    );
  }
}

Map<SerbiaOffer, GooglePlayProductDetails> selectSerbiaOffers(
  Iterable<ProductDetails> products,
  String country,
) {
  final choices =
      <String, (SerbiaOffer, GooglePlayProductDetails, PricingPhaseWrapper)>{};
  for (final product in products.whereType<GooglePlayProductDetails>()) {
    final id = product.id;
    final index = product.subscriptionIndex;
    if (!serbiaProductIds.contains(id) || index == null) continue;
    final plan = product.productDetails.subscriptionOfferDetails![index];
    final weekly = id == serbiaWeek;
    final trial = id == serbiaQuarterTrial;
    if (plan.basePlanId != (weekly ? 'weekly' : 'three-months') ||
        plan.offerId != (trial ? 'trial-3-days' : null) ||
        plan.offerIdToken.isEmpty ||
        plan.pricingPhases.length != (trial ? 2 : 1)) {
      continue;
    }
    final recurring = plan.pricingPhases.last;
    if (recurring.billingPeriod != (weekly ? 'P1W' : 'P3M') ||
        recurring.recurrenceMode != RecurrenceMode.infiniteRecurring ||
        recurring.priceAmountMicros <= 0 ||
        recurring.formattedPrice.isEmpty) {
      continue;
    }
    if (trial) {
      final free = plan.pricingPhases.first;
      final storefront = country.trim().toUpperCase();
      if (!RegExp(r'^[A-Z]{2}$').hasMatch(storefront) ||
          storefront == 'RU' ||
          free.priceAmountMicros != 0 ||
          free.billingPeriod != 'P3D' ||
          free.recurrenceMode != RecurrenceMode.finiteRecurring ||
          free.billingCycleCount != 1) {
        continue;
      }
    }
    choices[id] = (
      SerbiaOffer(
        productId: id,
        basePlanId: plan.basePlanId,
        price: recurring.formattedPrice,
        period: recurring.billingPeriod,
        trialDays: trial ? 3 : 0,
      ),
      product,
      recurring,
    );
  }
  final week = choices[serbiaWeek];
  final quarter = choices[serbiaQuarter];
  final trial = choices[serbiaQuarterTrial];
  final useTrial =
      trial != null &&
      quarter != null &&
      trial.$3.priceCurrencyCode == quarter.$3.priceCurrencyCode &&
      trial.$3.priceAmountMicros == quarter.$3.priceAmountMicros;
  final selectedQuarter = useTrial ? trial : quarter;
  return {
    if (selectedQuarter != null) selectedQuarter.$1: selectedQuarter.$2,
    if (week != null) week.$1: week.$2,
  };
}
