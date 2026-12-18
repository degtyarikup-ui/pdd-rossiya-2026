import 'package:pdd_israel/core/config/store_config.dart';

/// Как оплачивать Премиум в Android-приложении.
enum PaymentMode {
  /// СБП через Platega: открывается страница оплаты в браузере.
  sbp,

  /// Покупка магазина (Google Play Billing).
  storeBilling,

  /// This distribution has no supported payment method in this region.
  unavailable,
}

/// StoreKit and Play Billing show prices supplied by the local storefront.
Future<List<PaymentMode>> currentAndroidPaymentModes() async =>
    StoreConfig.current == AppStore.googlePlay
    ? const [PaymentMode.storeBilling]
    : const [PaymentMode.unavailable];
