import 'package:flutter/foundation.dart';
import 'package:pdd_app/core/config/store_config.dart';
import 'package:pdd_app/data/services/device_region.dart';

/// Distribution is fixed by the build. SIM, locale and the Play account
/// country never change the destination of a store purchase.
enum PaymentStore {
  googlePlay('googleplay'),
  ruStore('rustore'),
  appStore('appstore');

  const PaymentStore(this.id);
  final String id;

  bool get hasBilling => this != ruStore;

  static PaymentStore? get current {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => appStore,
      TargetPlatform.android =>
        StoreConfig.current == AppStore.rustore ? ruStore : googlePlay,
      _ => null,
    };
  }
}

/// Eligibility for the legacy direct Android SBP API only.
Future<bool> androidSbpAllowed() async {
  if (PaymentStore.current == PaymentStore.ruStore) return true;
  if (PaymentStore.current != PaymentStore.googlePlay) return false;
  return (await DeviceRegion.countryCode())?.toUpperCase() == 'RU' ||
      (await DeviceRegion.playCountry())?.toUpperCase() == 'RU';
}
