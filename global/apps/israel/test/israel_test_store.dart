import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'subscription_terms_test.dart' show appleProduct, playProduct;

class IsraelTestStore extends InAppPurchasePlatform {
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
