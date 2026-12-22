import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/config/store_config.dart';
import 'package:pdd_app/data/services/device_region.dart';
import 'package:pdd_app/data/services/payment_mode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pdd/device_region');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final original = DeviceRegion.readPlayCountry;
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    DeviceRegion.readPlayCountry = original;
    DeviceRegion.resetPlayCountry();
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('iOS uses App Store billing', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(PaymentStore.current, PaymentStore.appStore);
    expect(PaymentStore.current!.hasBilling, isTrue);
  });

  for (final region in ['RU', 'ru', 'BY', 'DE', 'US', null, '']) {
    test(
      'Android distribution controls store billing even for $region',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        messenger.setMockMethodCallHandler(channel, (_) async => region);
        DeviceRegion.readPlayCountry = () async => 'DE';
        final play = StoreConfig.current == AppStore.googlePlay;
        expect(
          PaymentStore.current,
          play ? PaymentStore.googlePlay : PaymentStore.ruStore,
        );
        expect(PaymentStore.current!.hasBilling, play);
        expect(
          await androidSbpAllowed(),
          !play || region?.toUpperCase() == 'RU',
        );
      },
    );
  }

  test('Russian Play account affects only direct SBP eligibility', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(channel, (_) async => 'DE');
    DeviceRegion.readPlayCountry = () async => 'RU';
    expect(await androidSbpAllowed(), isTrue);
    expect(
      PaymentStore.current!.hasBilling,
      StoreConfig.current == AppStore.googlePlay,
    );
  });
}
