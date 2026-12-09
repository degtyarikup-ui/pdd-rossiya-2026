import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/config/store_config.dart';
import 'package:pdd_app/data/services/analytics/appmetrica_client.dart';
import 'package:pdd_app/data/services/analytics/appmetrica_client_stub.dart'
    if (dart.library.io) 'package:pdd_app/data/services/analytics/appmetrica_client_io.dart';

/// Product analytics facade backed by Yandex AppMetrica on Android & iOS.
///
/// Privacy guarantees:
/// - Never sends raw account IDs, emails, names, tokens or exception messages.
/// - Account identifiers are SHA-256 hashed before calling `setUserProfileID`.
/// - GPS location and advertising IDs (IDFA/GAID) are explicitly disabled.
/// - Fully fire-and-forget: SDK or network failures never affect app flows.
class AnalyticsService {
  AnalyticsService({
    AppMetricaClient? client,
    String? apiKey,
    bool? isDevBuild,
    String? storeName,
    String? countryCode,
  }) : _client = client ?? createPlatformAppMetricaClient(),
       _apiKey = (apiKey ?? envApiKey).trim(),
       _isDevBuild =
           isDevBuild ??
           (kDebugMode || const bool.fromEnvironment('GAME_DEBUG')),
       _storeName = storeName ?? _detectStoreName(),
       _countryCode = countryCode ?? CountryConfig.current.code;

  /// Passed at build time via `--dart-define=APPMETRICA_API_KEY=...`
  /// (read from gitignored `secrets/appmetrica_api_key.txt` by build scripts).
  static const String envApiKey = String.fromEnvironment(
    'APPMETRICA_API_KEY',
    defaultValue: '',
  );

  static final AnalyticsService _defaultInstance = AnalyticsService();
  static AnalyticsService? _testInstance;
  static AnalyticsService get instance => _testInstance ?? _defaultInstance;

  @visibleForTesting
  static void setInstanceForTest(AnalyticsService? service) =>
      _testInstance = service;

  static final RegExp _apiKeyPattern = RegExp(r'^[0-9a-fA-F-]{16,64}$');
  static final RegExp _currencyPattern = RegExp(r'^[A-Z]{3}$');

  final AppMetricaClient _client;
  final String _apiKey;
  final bool _isDevBuild;
  final String _storeName;
  final String _countryCode;

  Future<void>? _activationFuture;
  bool _activated = false;
  Future<void> _tail = Future<void>.value();

  String? _lastProfileId;
  bool _profileIdInitialized = false;
  final Map<String, Object> _lastProfileAttributes = {};

  bool get isConfigured => _apiKeyPattern.hasMatch(_apiKey);
  bool get isActivated => _activated;

  static String _detectStoreName() {
    if (kIsWeb) return 'web';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'appstore';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return StoreConfig.current == AppStore.rustore ? 'rustore' : 'play';
    }
    return defaultTargetPlatform.name;
  }

  /// Deterministic, irreversible pseudonym for AppMetrica profile linkage.
  @visibleForTesting
  static String anonymizeUserId(String userId) =>
      'u_${sha256.convert(utf8.encode('pdd-ru-am:$userId')).toString().substring(0, 24)}';

  /// Activates AppMetrica once per app launch. No-op when API key is missing.
  Future<void> init({bool firstActivationAsUpdate = false, bool? logs}) {
    if (!isConfigured) return Future<void>.value();
    if (_activationFuture != null) return _activationFuture!;

    final config = AppMetricaLaunchConfig(
      apiKey: _apiKey,
      firstActivationAsUpdate: firstActivationAsUpdate,
      appEnvironment: {
        'country': _countryCode,
        'store': _storeName,
        'build': _isDevBuild ? 'dev' : 'release',
      },
      logs: logs ?? kDebugMode,
    );

    _activationFuture = _runSafe(() async {
      await _client.activate(config);
      _activated = true;
    });
    return _activationFuture!;
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final activation = _activationFuture;
    if (!isConfigured || activation == null) return Future<void>.value();
    _tail = _tail.then((_) async {
      await activation;
      if (!_activated) return;
      await _runSafe(action);
    });
    return _tail;
  }

  Future<void> _runSafe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AnalyticsService error: ${error.runtimeType}');
      }
    }
  }

  /// Flushes any queued operations in tests.
  @visibleForTesting
  Future<void> drain() => _tail;

  void _reportEvent(String name, [Map<String, Object>? attributes]) {
    unawaited(_enqueue(() => _client.reportEvent(name, attributes)));
  }

  void syncUser({
    String? userId,
    String? authProvider,
    bool? isPremium,
    String? ticketCategory,
    String? appLanguage,
  }) {
    final hashedId = (userId != null && userId.isNotEmpty)
        ? anonymizeUserId(userId)
        : null;
    final desiredAttributes = <String, Object>{
      'store': _storeName,
      if (authProvider != null && authProvider.isNotEmpty)
        'auth_provider': authProvider,
      'is_premium': ?isPremium,
      if (ticketCategory != null && ticketCategory.isNotEmpty)
        'ticket_category': ticketCategory,
      if (appLanguage != null && appLanguage.isNotEmpty)
        'app_language': appLanguage,
    };

    unawaited(
      _enqueue(() async {
        if (!_profileIdInitialized || _lastProfileId != hashedId) {
          _profileIdInitialized = true;
          _lastProfileId = hashedId;
          await _client.setUserProfileId(hashedId);
        }
        final diff = <String, Object>{};
        for (final entry in desiredAttributes.entries) {
          if (_lastProfileAttributes[entry.key] != entry.value) {
            diff[entry.key] = entry.value;
          }
        }
        if (diff.isNotEmpty) {
          _lastProfileAttributes.addAll(diff);
          await _client.reportUserProfile(diff);
        }
      }),
    );
  }

  void syncPremiumStatus(bool isPremium) {
    unawaited(
      _enqueue(() async {
        if (_lastProfileAttributes['is_premium'] == isPremium) return;
        _lastProfileAttributes['is_premium'] = isPremium;
        await _client.reportUserProfile({'is_premium': isPremium});
      }),
    );
  }

  void trackFeatureOpen(String feature) {
    if (feature.isEmpty || feature == 'app_open') return;
    _reportEvent('feature_open', {'feature': feature});
  }

  void trackExamCompleted({
    required bool passed,
    required int correct,
    required int wrong,
    required String category,
    required bool timedOut,
    required bool failedByBlock,
  }) {
    _reportEvent('exam_completed', {
      'passed': passed,
      'correct': correct,
      'wrong': wrong,
      'category': category,
      'timed_out': timedOut,
      'failed_by_block': failedByBlock,
    });
  }

  void trackTrainingCompleted({
    required String mode,
    required int total,
    required int correct,
    required int wrong,
    required String category,
  }) {
    _reportEvent('training_completed', {
      'mode': mode,
      'total': total,
      'correct': correct,
      'wrong': wrong,
      'category': category,
    });
  }

  void trackAuthCompleted({
    required String provider,
    required String userId,
    required bool isPremium,
  }) {
    syncUser(userId: userId, authProvider: provider, isPremium: isPremium);
    _reportEvent('auth_completed', {'provider': provider});
  }

  void trackSignOut() {
    syncUser(userId: null, authProvider: 'guest', isPremium: false);
    _reportEvent('auth_signed_out');
  }

  void trackAccountDeleted() {
    _reportEvent('account_deleted');
  }

  void trackPaywallOpened({
    required String source,
    required bool lockedGame,
    required bool lockedFeature,
    required bool isPremium,
  }) {
    _reportEvent('paywall_opened', {
      'source': source,
      'locked_game': lockedGame,
      'locked_feature': lockedFeature,
      'is_premium': isPremium,
    });
  }

  void trackPaywallPlansOpened({required String source}) {
    _reportEvent('paywall_plans_opened', {'source': source});
  }

  void trackPurchaseStarted({
    required String tier,
    required String method,
    required String source,
  }) {
    _reportEvent('purchase_started', {
      'tier': tier,
      'method': method,
      'source': source,
    });
  }

  void trackSbpCheckoutOpened({required String tier, required int priceRub}) {
    _reportEvent('sbp_checkout_opened', {'tier': tier, 'price_rub': priceRub});
  }

  void trackPurchaseCompleted({
    required String tier,
    required String method,
    bool restored = false,
    bool trial = false,
    double? price,
    String? currency,
    String? productId,
    String? transactionId,
  }) {
    syncPremiumStatus(true);
    _reportEvent('purchase_completed', {
      'tier': tier,
      'method': method,
      'restored': restored,
      'trial': trial,
      if (price != null && price > 0) 'price': price,
      if (currency != null && currency.isNotEmpty)
        'currency': currency.toUpperCase(),
    });

    final normalizedCurrency = currency?.trim().toUpperCase();
    if (!restored &&
        !trial &&
        price != null &&
        price > 0 &&
        normalizedCurrency != null &&
        _currencyPattern.hasMatch(normalizedCurrency)) {
      unawaited(
        _enqueue(
          () => _client.reportRevenue(
            price: price,
            currency: normalizedCurrency,
            productId: productId ?? 'premium_$tier',
            transactionId:
                method == 'appstore' &&
                    transactionId != null &&
                    transactionId.isNotEmpty
                ? transactionId
                : null,
            payload: {'method': method, 'tier': tier},
          ),
        ),
      );
    }
  }

  void trackPurchaseCanceled({required String tier, required String method}) {
    _reportEvent('purchase_canceled', {'tier': tier, 'method': method});
  }

  void trackPurchaseFailed({
    required String tier,
    required String method,
    required String reason,
  }) {
    _reportEvent('purchase_failed', {
      'tier': tier,
      'method': method,
      'reason': reason,
    });
  }

  void trackPurchaseRestored({required bool success}) {
    _reportEvent('purchase_restored', {'success': success});
  }

  void trackPromoClaimed({required bool isReferral, required int days}) {
    syncPremiumStatus(true);
    _reportEvent('promo_claimed', {
      'kind': isReferral ? 'referral' : 'promotion',
      'days': days,
    });
  }

  void trackAiQuestionAsked({
    required bool isPremium,
    required bool predefined,
  }) {
    _reportEvent('ai_question_asked', {
      'is_premium': isPremium,
      'predefined': predefined,
    });
  }

  void trackAiQuotaReached({required bool isPremium}) {
    _reportEvent('ai_quota_reached', {'is_premium': isPremium});
  }

  /// Reports sanitized unhandled Flutter/Dart errors without raw exception text.
  void reportUnhandledError({
    required String groupId,
    required Object error,
    StackTrace? stack,
    String? stage,
  }) {
    final safeType = error.runtimeType.toString().replaceAll(
      RegExp(r'[^a-zA-Z0-9_<>]'),
      '',
    );
    final safeStage = stage?.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '');
    final message = (safeStage != null && safeStage.isNotEmpty)
        ? '$safeType@$safeStage'
        : safeType;
    unawaited(
      _enqueue(
        () => _client.reportError(
          groupId: groupId,
          message: message,
          stackTrace: stack,
        ),
      ),
    );
  }
}
