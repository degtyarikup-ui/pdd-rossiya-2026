import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:pdd_israel/core/config/store_config.dart';

/// Only the SDK for the current distribution may prepare/show a review prompt.
/// RuStore request() prepares its ReviewInfo; review() is the only UI call.
class StoreReviewClient {
  const StoreReviewClient({required this.platform, required this.store});

  final TargetPlatform platform;
  final AppStore store;

  bool get _supported =>
      platform == TargetPlatform.iOS || platform == TargetPlatform.android;
  Future<bool> isAvailable() async => _supported && await InAppReview.instance.isAvailable();
  Future<void> requestReview() async {if (_supported) await InAppReview.instance.requestReview();}
}
