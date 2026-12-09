import 'dart:convert';
import 'dart:io';

import 'package:appmetrica_plugin/appmetrica_plugin.dart';
import 'package:decimal/decimal.dart';
import 'package:pdd_app/data/services/analytics/appmetrica_client.dart';

AppMetricaClient createPlatformAppMetricaClient() => const _IoAppMetricaClient();

class _IoAppMetricaClient extends AppMetricaClient {
  const _IoAppMetricaClient();

  bool get _isMobile => Platform.isAndroid || Platform.isIOS;

  @override
  Future<void> activate(AppMetricaLaunchConfig config) async {
    if (!_isMobile) return;
    await AppMetrica.activate(
      AppMetricaConfig(
        config.apiKey,
        logs: config.logs,
        firstActivationAsUpdate: config.firstActivationAsUpdate,
        appEnvironment: config.appEnvironment,
        // Never request or collect GPS coordinates (privacy policy guarantee).
        locationTracking: false,
        // No IDFA/GAID collection: avoids App Tracking Transparency prompts.
        advIdentifiersTracking: false,
        // Revenue is reported explicitly after server verification (IAP + SBP).
        revenueAutoTrackingEnabled: false,
        crashReporting: true,
        nativeCrashReporting: true,
        anrMonitoring: true,
        // Sanitized Flutter/Dart errors are forwarded explicitly from main.dart
        // without replacing FlutterError.onError with an async wrapper.
        flutterCrashReporting: false,
        sessionsAutoTrackingEnabled: true,
        appOpenTrackingEnabled: true,
      ),
    );
  }

  @override
  Future<void> reportEvent(
    String name, [
    Map<String, Object>? attributes,
  ]) async {
    if (!_isMobile) return;
    if (attributes == null || attributes.isEmpty) {
      await AppMetrica.reportEvent(name);
    } else {
      await AppMetrica.reportEventWithMap(name, attributes);
    }
  }

  @override
  Future<void> setUserProfileId(String? profileId) async {
    if (!_isMobile) return;
    await AppMetrica.setUserProfileID(profileId);
  }

  @override
  Future<void> reportUserProfile(Map<String, Object> attributes) async {
    if (!_isMobile || attributes.isEmpty) return;
    final profile = AppMetricaUserProfile([
      for (final entry in attributes.entries)
        if (entry.value case final bool value)
          AppMetricaBooleanAttribute.withValue(entry.key, value)
        else if (entry.value case final String value)
          AppMetricaStringAttribute.withValue(entry.key, value)
        else if (entry.value case final num value)
          AppMetricaNumberAttribute.withValue(entry.key, value.toDouble()),
    ]);
    if (profile.attributes.isEmpty) return;
    await AppMetrica.reportUserProfile(profile);
  }

  @override
  Future<void> reportRevenue({
    required double price,
    required String currency,
    String? productId,
    String? transactionId,
    Map<String, Object>? payload,
  }) async {
    if (!_isMobile) return;
    final parsed = Decimal.tryParse(price.toStringAsFixed(2));
    if (parsed == null || parsed <= Decimal.zero) return;
    await AppMetrica.reportRevenue(
      AppMetricaRevenue(
        parsed,
        currency,
        quantity: 1,
        productId: productId,
        transactionId: transactionId,
        payload: payload == null || payload.isEmpty
            ? null
            : jsonEncode(payload),
      ),
    );
  }

  @override
  Future<void> reportError({
    required String groupId,
    required String message,
    StackTrace? stackTrace,
  }) async {
    if (!_isMobile) return;
    final description = AppMetricaErrorDescription(
      stackTrace ?? StackTrace.current,
      message: message,
      type: groupId,
    );
    await AppMetrica.reportErrorWithGroup(
      groupId,
      message: message,
      errorDescription: description,
    );
  }
}
