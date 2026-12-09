import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/analytics/analytics_service.dart';
import 'package:pdd_app/data/services/analytics/appmetrica_client.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppMetricaClient extends AppMetricaClient {
  _FakeAppMetricaClient({this.activationGate, this.throwOnEvent = false});

  final Completer<void>? activationGate;
  final bool throwOnEvent;

  final List<AppMetricaLaunchConfig> activations = [];
  final List<({String name, Map<String, Object>? attributes})> events = [];
  final List<String?> profileIds = [];
  final List<Map<String, Object>> profileUpdates = [];
  final List<
    ({
      double price,
      String currency,
      String? productId,
      String? transactionId,
      Map<String, Object>? payload,
    })
  >
  revenues = [];
  final List<({String groupId, String message, StackTrace? stackTrace})>
  errors = [];

  @override
  Future<void> activate(AppMetricaLaunchConfig config) async {
    if (activationGate != null) {
      await activationGate!.future;
    }
    activations.add(config);
  }

  @override
  Future<void> reportEvent(
    String name, [
    Map<String, Object>? attributes,
  ]) async {
    if (throwOnEvent) throw StateError('simulated sdk failure');
    events.add((name: name, attributes: attributes));
  }

  @override
  Future<void> setUserProfileId(String? profileId) async {
    profileIds.add(profileId);
  }

  @override
  Future<void> reportUserProfile(Map<String, Object> attributes) async {
    profileUpdates.add(Map<String, Object>.from(attributes));
  }

  @override
  Future<void> reportRevenue({
    required double price,
    required String currency,
    String? productId,
    String? transactionId,
    Map<String, Object>? payload,
  }) async {
    revenues.add((
      price: price,
      currency: currency,
      productId: productId,
      transactionId: transactionId,
      payload: payload,
    ));
  }

  @override
  Future<void> reportError({
    required String groupId,
    required String message,
    StackTrace? stackTrace,
  }) async {
    errors.add((groupId: groupId, message: message, stackTrace: stackTrace));
  }
}

void main() {
  const validKey = '00000000-0000-4000-8000-000000000001';

  tearDown(() {
    AnalyticsService.setInstanceForTest(null);
    UsageReporter.setInstanceForTest(null);
  });

  test('stays completely inactive when API key is missing or invalid', () async {
    for (final key in ['', '   ', 'not-a-valid-key']) {
      final client = _FakeAppMetricaClient();
      final service = AnalyticsService(client: client, apiKey: key);

      expect(service.isConfigured, isFalse);
      await service.init(firstActivationAsUpdate: true);
      service.trackFeatureOpen('exam');
      service.trackPaywallOpened(
        source: 'profile_banner',
        lockedGame: false,
        lockedFeature: false,
        isPremium: false,
      );
      await service.drain();

      expect(service.isActivated, isFalse);
      expect(client.activations, isEmpty);
      expect(client.events, isEmpty);
    }
  });

  test('activates once with launch environment and queues early events', () async {
    final gate = Completer<void>();
    final client = _FakeAppMetricaClient(activationGate: gate);
    final service = AnalyticsService(
      client: client,
      apiKey: validKey,
      isDevBuild: false,
      storeName: 'rustore',
      countryCode: 'ru',
    );

    final initFuture = service.init(firstActivationAsUpdate: true, logs: false);
    final secondInitFuture = service.init(firstActivationAsUpdate: false);
    service.trackFeatureOpen('tickets');
    service.trackExamCompleted(
      passed: true,
      correct: 20,
      wrong: 0,
      category: 'ab',
      timedOut: false,
      failedByBlock: false,
    );

    expect(client.activations, isEmpty);
    expect(client.events, isEmpty);

    gate.complete();
    await Future.wait([initFuture, secondInitFuture]);
    await service.drain();

    expect(service.isActivated, isTrue);
    expect(client.activations, hasLength(1));
    expect(client.activations.single.apiKey, validKey);
    expect(client.activations.single.firstActivationAsUpdate, isTrue);
    expect(client.activations.single.appEnvironment, {
      'country': 'ru',
      'store': 'rustore',
      'build': 'release',
    });
    expect(client.events.map((e) => e.name).toList(), [
      'feature_open',
      'exam_completed',
    ]);
    expect(client.events[0].attributes, {'feature': 'tickets'});
    expect(client.events[1].attributes, {
      'passed': true,
      'correct': 20,
      'wrong': 0,
      'category': 'ab',
      'timed_out': false,
      'failed_by_block': false,
    });
  });

  test('anonymizes user IDs, deduplicates profile updates, and clears on sign-out', () async {
    final client = _FakeAppMetricaClient();
    final service = AnalyticsService(
      client: client,
      apiKey: validKey,
      storeName: 'play',
    );
    await service.init();

    const rawId = 'yandex_123456789';
    final hashed = AnalyticsService.anonymizeUserId(rawId);
    expect(hashed, startsWith('u_'));
    expect(hashed, isNot(contains(rawId)));
    expect(hashed, isNot(contains('yandex')));
    expect(AnalyticsService.anonymizeUserId(rawId), hashed);

    service.syncUser(
      userId: rawId,
      authProvider: 'yandex',
      isPremium: false,
      ticketCategory: 'ab',
      appLanguage: 'ru',
    );
    // Exact duplicate should not produce another SDK call.
    service.syncUser(
      userId: rawId,
      authProvider: 'yandex',
      isPremium: false,
      ticketCategory: 'ab',
      appLanguage: 'ru',
    );
    service.syncPremiumStatus(true);
    service.syncPremiumStatus(true);
    service.trackSignOut();
    await service.drain();

    expect(client.profileIds, [hashed, null]);
    expect(client.profileUpdates, [
      {
        'store': 'play',
        'auth_provider': 'yandex',
        'is_premium': false,
        'ticket_category': 'ab',
        'app_language': 'ru',
      },
      {'is_premium': true},
      {'auth_provider': 'guest', 'is_premium': false},
    ]);
    expect(client.events.map((e) => e.name), ['auth_signed_out']);
  });

  test('reports revenue only for live non-trial verified purchases', () async {
    final client = _FakeAppMetricaClient();
    final service = AnalyticsService(client: client, apiKey: validKey);
    await service.init();

    // Live App Store purchase -> revenue with transactionId.
    service.trackPurchaseCompleted(
      tier: 'threeMonths',
      method: 'appstore',
      price: 299.0,
      currency: 'rub',
      productId: 'pdd_premium_3m',
      transactionId: 'tx_apple_1',
    );
    // Live SBP purchase -> revenue in RUB without Apple transactionId.
    service.trackPurchaseCompleted(
      tier: 'weekly',
      method: 'sbp',
      price: 99.0,
      currency: 'RUB',
    );
    // Restored IAP -> event only, NO revenue double count.
    service.trackPurchaseCompleted(
      tier: 'threeMonths',
      method: 'googleplay',
      restored: true,
      price: 299.0,
      currency: 'RUB',
    );
    // Trial start -> event only, NO revenue.
    service.trackPurchaseCompleted(
      tier: 'threeMonths',
      method: 'appstore',
      trial: true,
      price: 299.0,
      currency: 'RUB',
    );
    await service.drain();

    expect(client.events.where((e) => e.name == 'purchase_completed'), hasLength(4));
    expect(client.revenues, hasLength(2));
    expect(client.revenues[0].price, 299.0);
    expect(client.revenues[0].currency, 'RUB');
    expect(client.revenues[0].productId, 'pdd_premium_3m');
    expect(client.revenues[0].transactionId, 'tx_apple_1');
    expect(client.revenues[1].price, 99.0);
    expect(client.revenues[1].currency, 'RUB');
    expect(client.revenues[1].productId, 'premium_weekly');
    expect(client.revenues[1].transactionId, isNull);
  });

  test('sanitizes unhandled errors without leaking exception messages', () async {
    final client = _FakeAppMetricaClient();
    final service = AnalyticsService(client: client, apiKey: validKey);
    await service.init();

    final stack = StackTrace.current;
    service.reportUnhandledError(
      groupId: 'dart.unhandled',
      error: StateError('secret_token=abc user@example.com'),
      stack: stack,
      stage: 'unhandled',
    );
    await service.drain();

    expect(client.errors, hasLength(1));
    expect(client.errors.single.groupId, 'dart.unhandled');
    expect(client.errors.single.message, 'StateError@unhandled');
    expect(client.errors.single.message, isNot(contains('secret_token')));
    expect(client.errors.single.message, isNot(contains('example.com')));
    expect(client.errors.single.stackTrace, stack);
  });

  test('UsageReporter mirrors feature starts and deduplicates game events', () async {
    SharedPreferences.setMockInitialValues({});
    final client = _FakeAppMetricaClient();
    final analytics = AnalyticsService(client: client, apiKey: validKey);
    await analytics.init();
    AnalyticsService.setInstanceForTest(analytics);

    final reporter = UsageReporter(endpoint: '', secret: '');
    UsageReporter.setInstanceForTest(reporter);

    UsageReporter.track(UsageFeature.appOpen);
    UsageReporter.track(UsageFeature.exam);
    UsageReporter.track(UsageFeature.marathon);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final gameEvent = {
      'event': 'usage_start',
      'feature': 'parking',
      'id': 'run-42',
      'ts': nowMs,
    };
    await reporter.recordGameEvent(gameEvent);
    await reporter.recordGameEvent(gameEvent); // duplicate ID from exit snapshot
    await analytics.drain();

    expect(
      client.events.map((e) => e.attributes?['feature']).toList(),
      ['exam', 'marathon', 'parking'],
    );
  });

  test('swallows SDK errors without breaking subsequent events', () async {
    final client = _FakeAppMetricaClient(throwOnEvent: true);
    final service = AnalyticsService(client: client, apiKey: validKey);
    await service.init();

    service.trackFeatureOpen('exam');
    service.trackAiQuotaReached(isPremium: false);
    await expectLater(service.drain(), completes);
  });
}
