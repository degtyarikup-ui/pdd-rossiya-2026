/// Platform-agnostic contract for the AppMetrica SDK backend.
///
/// Kept free of `dart:io` and `appmetrica_plugin` imports so web builds
/// compile cleanly against [NoopAppMetricaClient].
library;

class AppMetricaLaunchConfig {
  const AppMetricaLaunchConfig({
    required this.apiKey,
    required this.firstActivationAsUpdate,
    required this.appEnvironment,
    this.logs = false,
  });

  final String apiKey;
  final bool firstActivationAsUpdate;
  final Map<String, String> appEnvironment;
  final bool logs;
}

abstract class AppMetricaClient {
  const AppMetricaClient();

  Future<void> activate(AppMetricaLaunchConfig config);

  Future<void> reportEvent(String name, [Map<String, Object>? attributes]);

  Future<void> setUserProfileId(String? profileId);

  Future<void> reportUserProfile(Map<String, Object> attributes);

  Future<void> reportRevenue({
    required double price,
    required String currency,
    String? productId,
    String? transactionId,
    Map<String, Object>? payload,
  });

  Future<void> reportError({
    required String groupId,
    required String message,
    StackTrace? stackTrace,
  });
}

class NoopAppMetricaClient extends AppMetricaClient {
  const NoopAppMetricaClient();

  @override
  Future<void> activate(AppMetricaLaunchConfig config) async {}

  @override
  Future<void> reportEvent(
    String name, [
    Map<String, Object>? attributes,
  ]) async {}

  @override
  Future<void> setUserProfileId(String? profileId) async {}

  @override
  Future<void> reportUserProfile(Map<String, Object> attributes) async {}

  @override
  Future<void> reportRevenue({
    required double price,
    required String currency,
    String? productId,
    String? transactionId,
    Map<String, Object>? payload,
  }) async {}

  @override
  Future<void> reportError({
    required String groupId,
    required String message,
    StackTrace? stackTrace,
  }) async {}
}
