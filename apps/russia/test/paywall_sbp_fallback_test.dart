import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/premium_plans_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _UnavailableStore extends InAppPurchasePlatform {
  @override
  Future<bool> isAvailable() async => false;
}

void main() {
  testWidgets(
    'Russian Play checkout stays with the store when prices are unavailable',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      InAppPurchasePlatform.instance = _UnavailableStore();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const channel = MethodChannel('pdd/device_region');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => 'RU');
      IapService.productRetryUnit = Duration.zero;
      final requests = <String>[];
      try {
        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              const MaterialApp(home: Scaffold(body: PremiumPlansSheet())),
            );
            await tester.pumpAndSettle();
            expect(find.text(appL10n.paywallReloadPrice), findsOneWidget);
            await tester.tap(find.text(appL10n.paywallReloadPrice));
            await tester.pumpAndSettle();
            expect(find.text(appL10n.paywallMethodSbp), findsNothing);
            expect(find.text(appL10n.webPayButton), findsNothing);
            expect(requests, isNot(contains('/api/pay/status')));
            expect(requests, isNot(contains('/api/user/pay-intent')));
            expect(find.text(appL10n.paywallReloadPrice), findsOneWidget);
            await tester.pumpWidget(const SizedBox());
          },
          () => MockClient((request) async {
            requests.add(request.url.path);
            return http.Response('{"available":true}', 200);
          }),
        );
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
