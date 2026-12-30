import 'package:pdd_app/data/services/diagnostic_context.dart';
import 'package:pdd_app/data/services/iap_offer.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart'
    show AppStorePurchaseDetails, SK2PurchaseDetails;
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart'
    show SK2Product, SK2Transaction;

export 'package:pdd_app/data/services/iap_offer.dart';

import 'dart:async';
import 'dart:convert';

import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/payment_mode.dart';
import 'package:crypto/crypto.dart';
import 'package:pdd_app/data/services/analytics/analytics_service.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/device_region.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/data/services/notifier_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ProductLoadPhase { background, paywall, purchase }

enum PurchaseResult {
  success,
  canceled,
  error,
  productNotFound,
  offerChanged,
  storeUnavailable,
}

/// Почему покупка закончилась ошибкой — для понятного текста пользователю.
/// Сырой текст магазина или исключения человеку не показывается.
enum PurchaseFailure {
  /// Причина не уточнена (общий случай).
  other,

  /// Магазин не смог провести оплату (способ оплаты, отказ банка и т.п.).
  storeRefused,

  /// Оплата прошла, но доступ пока не подтверждён — повторно платить не нужно.
  verificationPending,

  /// A legacy Apple transaction needs ownership evidence from support.
  legacyOwnerRequired,

  /// An unfinished store payment belongs to another app account.
  accountMismatch,

  /// The store is waiting for approval or completion of a pending payment.
  paymentPending,
}

typedef NativeOfferPolicy = ({bool standard, bool trial});
// Keep the initiating account separate from the owner reported by the store.
// StoreKit tokens can only be matched after the session is restored.
typedef _PendingVerification = (PurchaseDetails, String?, String?);

class _StoreProductQuery {
  _StoreProductQuery(this.ids);

  final Set<String> ids;
  final Map<String, dynamic> context = {};
  late final Future<String?> result;
}

class IapService extends ChangeNotifier {
  static final IapService instance = IapService._internal();
  IapService._internal()
    : _onProductDiagnostic = null,
      _queryPlayPurchases = null,
      _queryPlayProducts = null,
      _reconnectPlayStore = null,
      _checkPlayProductFailure = null,
      _readPolicy = _publishedPolicy,
      _unfinishedApplePurchases = SK2Transaction.unfinishedTransactions,
      _appleEligible = SK2Product.isIntroductoryOfferEligible;
  @visibleForTesting
  IapService.forTesting({
    void Function(String, Map<String, dynamic>)? onProductDiagnostic,
    Future<QueryPurchaseDetailsResponse> Function()? queryPlayPurchases,
    Future<ProductDetailsResponse> Function(Set<String> ids)? queryPlayProducts,
    Future<bool> Function()? reconnectPlayStore,
    Future<String?> Function()? checkPlayProductFailure,
    Future<NativeOfferPolicy> Function(String store)? readPolicy,
    Future<bool> Function(String productId)? appleEligible,
    Future<List<SK2Transaction>> Function()? unfinishedApplePurchases,
  }) : _onProductDiagnostic = onProductDiagnostic,
       _queryPlayPurchases = queryPlayPurchases,
       _queryPlayProducts = queryPlayProducts,
       _reconnectPlayStore = reconnectPlayStore,
       _checkPlayProductFailure = checkPlayProductFailure,
       _readPolicy = readPolicy,
       _unfinishedApplePurchases =
           unfinishedApplePurchases ?? SK2Transaction.unfinishedTransactions,
       _appleEligible = appleEligible ?? SK2Product.isIntroductoryOfferEligible;

  final Future<NativeOfferPolicy> Function(String)? _readPolicy;
  final Future<List<SK2Transaction>> Function() _unfinishedApplePurchases;
  final Future<bool> Function(String) _appleEligible;
  static const _legacyPolicy = (standard: false, trial: false);
  NativeOfferPolicy _policy = _legacyPolicy;
  IapOffer? _trialOffer;

  static const _policyTimeout = Duration(seconds: 3);

  static Future<NativeOfferPolicy> _publishedPolicy(String store) async {
    final catalog = await PremiumService.instance.loadPremiumCatalog(
      timeout: _policyTimeout,
    );
    return (
      standard: catalog?.nativeQuarterMode(store) == 'standard',
      trial: catalog?.trialEnabled(store) == true,
    );
  }

  Future<NativeOfferPolicy> _loadPolicy() async {
    if (_readPolicy == null) return _legacyPolicy;
    try {
      final policy = await _readPolicy(_store).timeout(_policyTimeout);
      if (policy.trial && defaultTargetPlatform == TargetPlatform.android) {
        final country = await DeviceRegion.playCountry();
        return (
          standard: policy.standard,
          trial: country != null && country != 'RU',
        );
      }
      return policy;
    } catch (_) {
      return _legacyPolicy;
    }
  }

  final Future<QueryPurchaseDetailsResponse> Function()? _queryPlayPurchases;
  final Future<ProductDetailsResponse> Function(Set<String> ids)?
  _queryPlayProducts;
  final Future<bool> Function()? _reconnectPlayStore;
  final Future<String?> Function()? _checkPlayProductFailure;
  final void Function(String, Map<String, dynamic>)? _onProductDiagnostic;

  // Guard startup, paywall and restoration at the same store boundary.
  bool get supportsStoreBilling =>
      !kIsWeb && (PaymentStore.current?.hasBilling ?? true);

  late final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Future<void> _purchaseQueue = Future.value();
  final Map<String, _PendingVerification> _pendingVerification = {};
  final Map<String, String> _pendingStoreOwners = {};
  final Set<String> _pendingOnboarding = {};
  static const _onboardingKey = '_onboarding';
  final Set<String> _pendingProducts = {};
  static const _ownersKey = 'iap_pending_owners_v1';
  static const _rejectedOwnersKey = 'iap_foreign_txs_v1';
  bool _ownersLoaded = false;
  final Set<String> _rejectedOwners = {};
  bool _rejectedOwnersLoaded = false;

  Future<void> _loadRejectedOwners() async {
    if (_rejectedOwnersLoaded) return;
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(_rejectedOwnersKey);
    if (items != null) _rejectedOwners.addAll(items);
    _rejectedOwnersLoaded = true;
  }

  static String _rejectionDigest(String userId, String key) =>
      sha256.convert(utf8.encode('$userId|$key')).toString().substring(0, 24);

  bool _isRejectedForUser(String? userId, String key) =>
      userId != null && _rejectedOwners.contains(_rejectionDigest(userId, key));

  Future<void> _markRejectedOwner(String? userId, String key) async {
    if (userId == null) return;
    await _loadRejectedOwners();
    final digest = _rejectionDigest(userId, key);
    if (!_rejectedOwners.add(digest)) return;
    while (_rejectedOwners.length > 50) {
      _rejectedOwners.remove(_rejectedOwners.first);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_rejectedOwnersKey, _rejectedOwners.toList());
  }

  Future<void> _clearRejectedOwner(String? userId, String key) async {
    if (userId == null) return;
    await _loadRejectedOwners();
    if (!_rejectedOwners.remove(_rejectionDigest(userId, key))) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_rejectedOwnersKey, _rejectedOwners.toList());
  }

  Future<void> _loadOwners() async {
    if (_ownersLoaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ownersKey);
    if (raw != null) {
      final data = jsonDecode(raw);
      if (data is Map) {
        final onboarding = data[_onboardingKey];
        if (onboarding is List) {
          _pendingOnboarding.addAll(onboarding.whereType<String>());
        }
        for (final entry in data.entries) {
          if (entry.key is String && entry.value is String) {
            _pendingStoreOwners[entry.key as String] = entry.value as String;
          }
        }
      }
    }
    _ownersLoaded = true;
  }

  Future<void> _saveOwners() async {
    final prefs = await SharedPreferences.getInstance();
    final reservations = {
      ..._pendingStoreOwners,
      // Older clients still read the product-to-owner entries.
      if (_pendingOnboarding.isNotEmpty)
        _onboardingKey: _pendingOnboarding.toList(),
    };
    if (!await prefs.setString(_ownersKey, jsonEncode(reservations))) {
      throw StateError('purchase ownership storage unavailable');
    }
  }

  Future<void> _clearOwner(String product) async {
    _pendingStoreOwners.remove(product);
    _pendingOnboarding.remove(product);
    await _saveOwners();
  }

  final Map<String, String> _appleAccountTokens = {};

  Future<String?> _appleAccountToken() async {
    final userId = AuthService.instance.currentUser?.id;
    final revision = AuthService.instance.accountRevision;
    final cached = userId == null ? null : _appleAccountTokens[userId];
    if (cached != null) return cached;
    final response = await NotifierApi.get(
      '/api/user/store/account-token',
      headers: AuthService.instance.serverHeaders,
    );
    if (response.statusCode != 200) return null;
    final value = jsonDecode(response.body)['accountToken'];
    final valid =
        value is String &&
            RegExp(
              r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-5[a-fA-F0-9]{3}-[89abAB][a-fA-F0-9]{3}-[a-fA-F0-9]{12}$',
            ).hasMatch(value)
        ? value.toLowerCase()
        : null;
    if (valid != null &&
        userId != null &&
        AuthService.instance.accountRevision == revision &&
        AuthService.instance.currentUser?.id == userId) {
      _appleAccountTokens[userId] = valid;
    }
    return valid;
  }

  Future<String?> _ensureAppleAccountToken(String userId) async {
    final cached = _appleAccountTokens[userId];
    if (cached != null) return cached;
    if (AuthService.instance.currentUser?.id != userId ||
        !AuthService.instance.hasServerSession) {
      return null;
    }
    try {
      return await _appleAccountToken();
    } catch (_) {
      return null;
    }
  }

  Timer? _retryTimer;
  bool _observingAuth = false;
  Future<void>? _initializing;
  Future<bool>? _checkingAvailability;

  static String get productIdWeek =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
      ? 'u.pdd.pddApp.premium.week'
      : 'ru.pdd.pddapp.sub.week';

  static String get productIdMonth =>
      productId3Months.replaceFirst('3months', '1month');
  static String get productIdSixMonths =>
      productId3Months.replaceFirst('3months', '6months');

  static String get productId3Months =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
      ? 'ru.pdd.pddApp.sub.3months'
      : 'ru.pdd.pddapp.sub.3months';

  // Query only the products sold by this storefront and accepted by our
  // verification server. Guessing aliases can display an unpurchasable product.
  // Restored transactions are handled independently from this sales catalogue.
  static String get productIdQuarterStandard => '$productId3Months.v2';
  static String get productIdQuarterTrial => '$productId3Months.trial3d';

  static String get productIdQuarterLegacyTrial =>
      '$productIdQuarterTrial.legacy';

  String get _selectedTrialId =>
      _policy.standard ? productIdQuarterTrial : productIdQuarterLegacyTrial;

  static bool _isTrialProduct(String id) =>
      id == productIdQuarterTrial || id == productIdQuarterLegacyTrial;

  Set<String> get _productIds => {
    productIdMonth,
    productIdSixMonths,
    productId3Months,
    if (_policy.standard) productIdQuarterStandard,
    if (_policy.trial) _selectedTrialId,
  };

  final Map<String, ProductDetails> _products = {};
  bool _isAvailable = false;
  String _lastErrorMessage = '';

  bool get isAvailable => _isAvailable;
  Map<String, ProductDetails> get products => _products;
  String get lastErrorMessage => _lastErrorMessage;

  PurchaseFailure _lastFailure = PurchaseFailure.other;
  PurchaseFailure get lastFailure => _lastFailure;
  bool _restoreTimedOut = false;
  String get restoreFailureMessage => switch (_lastFailure) {
    PurchaseFailure.accountMismatch => appL10n.purchaseAccountMismatch,
    PurchaseFailure.legacyOwnerRequired => appL10n.purchaseLegacyOwnerRequired,
    PurchaseFailure.verificationPending => appL10n.purchaseVerificationPending,
    _ when _restoreTimedOut => appL10n.payErrorStoreUnavailable(
      PaymentStore.current == PaymentStore.googlePlay
          ? 'Google Play'
          : 'App Store',
    ),
    _ => appL10n.payRestoreNone,
  };

  void _report(
    String operation, {
    String? code,
    Object? error,
    Map<String, dynamic>? context,
    StackTrace? stack,
  }) => ErrorReporter.report(
    ErrorCategory.purchase,
    operation,
    code: code,
    error: error,
    provider: _store,
    context: context,
    stack: stack,
  );

  Completer<PurchaseResult>? _currentPurchaseCompleter;
  String? _currentPurchaseOwner;
  String? _currentPurchaseProductId;
  String? _currentAppleTransactionId;
  bool _recoveringAppleLaunch = false;
  Completer<bool>? _restoreCompleter;
  String? _restoreOwner;

  Future<void> init() => _initializing ??= _init().whenComplete(() {
    _initializing = null;
  });

  Future<void> _init() async {
    try {
      if (!supportsStoreBilling) return;
      await _loadPriceCache();
      await _loadOwners();
      await _loadRejectedOwners();
      if (!_observingAuth) {
        AuthService.instance.addListener(_onAuthChanged);
        _observingAuth = true;
      }
      // Subscribe before querying availability: StoreKit may replay an
      // unfinished payment as soon as its platform is initialized.
      _subscription ??= _iap.purchaseStream.listen(
        _enqueuePurchases,
        onDone: () => _subscription?.cancel(),
        onError: (error) {
          _report('iap.stream', error: error);
          debugPrint('IapService: stream error: $error');
          _lastErrorMessage = error.toString();
          _safeCompletePurchase(PurchaseResult.error);
          _safeCompleteRestore(false);
        },
      );

      if (!_isAvailable && !await _checkStoreAvailability()) return;
      // Страна аккаунта Play нужна пейволлу: узнаём заранее, чтобы он не ждал.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        unawaited(DeviceRegion.playCountry());
      }
      // Observe pending payments at startup; query prices only when needed.
    } catch (e) {
      debugPrint('IapService: init exception: $e');
      // Startup can share its pending connection with a purchase or restore.
      // Classify at failure time so the active action stays in the short log.
      _report(
        'iap.init',
        error: e,
        context: {'phase': _paymentBusy ? 'store_action' : _loadPhase.name},
      );
      _isAvailable = false;
    }
  }

  Future<bool> _checkStoreAvailability() =>
      _checkingAvailability ??= _probeStoreAvailability()
          .then((available) => _isAvailable = available)
          .whenComplete(() => _checkingAvailability = null);

  Future<bool> _probeStoreAvailability() async {
    final first = Future<bool>.sync(_iap.isAvailable);
    final play = PaymentStore.current == PaymentStore.googlePlay;
    final ready = await first.timeout(
      play ? productQueryTimeout ~/ 2 : productQueryTimeout,
      onTimeout: play
          ? () {
              if (_disposed) return false;
              // A readiness callback can get lost. Check again on the same
              // BillingClient, without disconnecting a slow setup or extending
              // the caller's budget. A late success from either probe counts.
              return Future.any([
                first,
                Future<bool>.sync(_iap.isAvailable),
              ]).timeout(productQueryTimeout ~/ 2);
            }
          : null,
    );
    if (ready || _disposed) return ready;
    if (!await _reconnectAndroidBilling()) return false;
    return Future<bool>.sync(_iap.isAvailable).timeout(productQueryTimeout);
  }

  Future<bool> _reconnectAndroidBilling() async {
    final reconnect = _reconnectPlayStore;
    if (reconnect != null) {
      return reconnect().timeout(productQueryTimeout);
    }
    if (InAppPurchasePlatform.instance is! InAppPurchaseAndroidPlatform) {
      return false;
    }
    // Reset a failed startup BillingClient connection using the public addition
    // API instead of looping forever on the same disconnected client.
    await _iap
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .setBillingChoice(BillingChoiceMode.playBillingOnly)
        .timeout(productQueryTimeout);
    return true;
  }

  Future<ProductDetailsResponse> _queryStoreProducts(Set<String> ids) =>
      _queryPlayProducts?.call(ids) ?? _iap.queryProductDetails(ids);

  static String? playPlatformErrorCode(PlatformException error) {
    const knownTokens = {
      'BILLING_UNAVAILABLE': 'billing_unavailable',
      'FEATURE_NOT_SUPPORTED': 'billing_unavailable',
      'SERVICE_UNAVAILABLE': 'service_unavailable',
      'SERVICE_DISCONNECTED': 'service_unavailable',
      'SERVICE_TIMEOUT': 'timeout',
      'NETWORK_ERROR': 'network',
      'DEVELOPER_ERROR': 'developer_error',
      'ITEM_UNAVAILABLE': 'item_unavailable',
    };
    final text = '${error.code} ${error.message ?? ''}';
    for (final entry in knownTokens.entries) {
      if (text.contains(entry.key)) return entry.value;
    }
    final mapped = ErrorReporter.codeFor(error);
    return mapped == 'sdk_error' ? null : mapped;
  }

  Future<String?> _diagnoseEmptyPlayProducts(_StoreProductQuery query) async {
    final probe = _checkPlayProductFailure;
    if (probe != null) return probe();
    if (InAppPurchasePlatform.instance is! InAppPurchaseAndroidPlatform) {
      return null;
    }
    // in_app_purchase_android drops non-OK BillingResponse codes on product
    // queries and returns an empty list with error == null. Probe readiness,
    // subscription support, and Play billing config before blaming the catalog.
    if (!await Future<bool>.sync(
      _iap.isAvailable,
    ).timeout(productQueryTimeout)) {
      _isAvailable = false;
      if (await _reconnectAndroidBilling() &&
          await Future<bool>.sync(
            _iap.isAvailable,
          ).timeout(productQueryTimeout)) {
        _isAvailable = true;
        return 'service_unavailable';
      }
      return 'store_unavailable';
    }
    final addition = _iap
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    if (!await addition
        .isFeatureSupported(BillingClientFeature.subscriptions)
        .timeout(productQueryTimeout)) {
      query.context['sdkSource'] = 'google_play';
      return 'billing_unavailable';
    }
    try {
      await _iap.countryCode().timeout(productQueryTimeout);
      return null;
    } on PlatformException catch (error) {
      query.context['sdkSource'] = 'google_play';
      final known = playPlatformErrorCode(error);
      if (known != null) return known;
      query.context['sdkCodeHash'] = sha256
          .convert(utf8.encode(error.code))
          .toString()
          .substring(0, 16);
      return 'sdk_error';
    } on TimeoutException {
      return 'timeout';
    } catch (error) {
      return ErrorReporter.codeFor(error);
    }
  }

  void _enqueuePurchases(List<PurchaseDetails> purchases) {
    // StoreKit's stream and the unfinished-transaction lookup may deliver
    // the same receipt before the server has finished verifying it.
    if (purchases.isNotEmpty && _currentPurchaseProductId != null) {
      purchases = purchases.where((purchase) {
        if (purchase is! SK2PurchaseDetails ||
            purchase.productID != _currentPurchaseProductId) {
          return true;
        }
        final owner = _applePurchaseOwner(purchase);
        if (owner != null && !_ownerMatches(owner, _currentPurchaseOwner)) {
          // A separate Ask to Buy must not reserve the active checkout.
          return purchase.status != PurchaseStatus.pending;
        }
        if (owner == null ||
            purchase.status != PurchaseStatus.purchased ||
            purchase.purchaseID?.isNotEmpty != true) {
          return true;
        }
        if (purchase.purchaseID == _currentAppleTransactionId) return false;
        _currentAppleTransactionId = purchase.purchaseID;
        return true;
      }).toList();
      if (purchases.isEmpty) return;
    }
    // Capture ownership when StoreKit delivers the event. Queue processing
    // may wait for another verification while the signed-in account changes.
    final ownedPurchases = purchases.map((purchase) {
      final product = purchase.productID;
      final reservedOwner = _pendingStoreOwners[product];
      final storeOwner =
          _playPurchaseOwner(purchase) ?? _applePurchaseOwner(purchase);
      final owner =
          storeOwner ??
          reservedOwner ??
          (purchase.productID == _currentPurchaseProductId
              ? _currentPurchaseOwner
              : _restoreOwner ?? AuthService.instance.currentUser?.id);
      if (purchase.status == PurchaseStatus.pending) {
        _pendingProducts.add(purchase.productID);
      } else {
        _pendingProducts.remove(purchase.productID);
      }
      final matchesReservation =
          reservedOwner != null &&
          (storeOwner == null || _ownerMatches(storeOwner, reservedOwner));
      // Play's past-purchases query marks deliveries as restored, including
      // unfinished payments after a restart. Acknowledged purchases and
      // StoreKit restores are not evidence of a new checkout.
      final isNewDelivery = purchase is GooglePlayPurchaseDetails
          ? purchase.pendingCompletePurchase
          : purchase.status == PurchaseStatus.purchased;
      final onboardingOwner =
          isNewDelivery && _pendingOnboarding.contains(product)
          ? reservedOwner
          : null;
      if (purchase.status == PurchaseStatus.pending && owner != null) {
        // Ask to Buy can complete after a temporary purchase-stream error.
        if (!matchesReservation) _pendingOnboarding.remove(product);
        _pendingStoreOwners[product] =
            reservedOwner != null && matchesReservation ? reservedOwner : owner;
        unawaited(
          _saveOwners().catchError(
            (Object error) => _report('iap.owner', error: error),
          ),
        );
      }
      return (purchase, owner, onboardingOwner);
    }).toList();
    _enqueuePurchaseWork(() => _onPurchaseUpdated(ownedPurchases));
  }

  // Play binds new purchases to the app account at checkout. A stale local
  // product reservation must never override the account on a delivered receipt.
  String? _playPurchaseOwner(PurchaseDetails purchase) {
    if (purchase is! GooglePlayPurchaseDetails) return null;
    final account = purchase.billingClientPurchase.obfuscatedAccountId;
    return account == null || account.isEmpty ? null : 'googleplay:$account';
  }

  static final _uuidPattern = RegExp(
    r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
  );
  static const _zeroUuid = '00000000-0000-0000-0000-000000000000';

  // StoreKit 2 and StoreKit 1 can attach the initiating account's token to a
  // delivered or restored transaction; ignore empty or zero placeholders.
  String? _applePurchaseOwner(PurchaseDetails purchase) {
    final token = switch (purchase) {
      SK2PurchaseDetails(:final appAccountToken) => appAccountToken,
      AppStorePurchaseDetails(:final skPaymentTransaction) =>
        skPaymentTransaction.payment.applicationUsername,
      _ => null,
    };
    if (token == null || !_uuidPattern.hasMatch(token)) return null;
    final normalized = token.toLowerCase();
    return normalized == _zeroUuid ? null : 'appstore:$normalized';
  }

  bool _ownerMatches(String? owner, String? userId) {
    if (owner == userId) return true;
    if (userId == null || owner == null) return false;
    if (owner == 'googleplay:${sha256.convert(utf8.encode(userId))}') {
      return true;
    }
    final appleToken = _appleAccountTokens[userId];
    return appleToken != null && owner == 'appstore:$appleToken';
  }

  PurchaseResult _accountMismatch({bool report = true}) {
    _lastFailure = PurchaseFailure.accountMismatch;
    _lastErrorMessage = appL10n.purchaseAccountMismatch;
    if (report) _report('iap.buy', code: 'purchase_account_mismatch');
    debugPrint('IapService: purchase blocked by another account owner');
    return PurchaseResult.error;
  }

  Future<PurchaseResult?> _reconcilePlayOwner(
    String productId, {
    bool allPlans = false,
  }) async {
    bool matches(String id) =>
        id == productId ||
        (allPlans &&
            PremiumTier.values.any((tier) => _isProductForTier(id, tier)));
    try {
      final response =
          await (_queryPlayPurchases?.call() ??
                  _iap
                      .getPlatformAddition<
                        InAppPurchaseAndroidPlatformAddition
                      >()
                      .queryPastPurchases())
              .timeout(productQueryTimeout);
      if (response.error != null) {
        _report('iap.owner', code: ErrorReporter.sdkCode(response.error!.code));
        return PurchaseResult.storeUnavailable;
      }
      final purchases = response.pastPurchases
          .where((purchase) => matches(purchase.productID))
          .toList();
      if (purchases.isNotEmpty) {
        // Reuse delivery/verification, and return its result instead of opening
        // a second payment after successfully restoring the first one.
        final completer = Completer<PurchaseResult>();
        _currentPurchaseCompleter = completer;
        try {
          _enqueuePurchases(purchases);
          await _purchaseQueue;
          if (completer.isCompleted) return await completer.future;
          final owner =
              _playPurchaseOwner(purchases.first) ??
              _pendingStoreOwners[purchases.first.productID];
          if (owner != null &&
              !_ownerMatches(owner, AuthService.instance.currentUser?.id)) {
            return _accountMismatch();
          }
          _lastFailure = PurchaseFailure.paymentPending;
          return PurchaseResult.error;
        } finally {
          if (identical(_currentPurchaseCompleter, completer)) {
            _currentPurchaseCompleter = null;
          }
        }
      }
      await _purchaseQueue;
      if (_pendingVerification.values.any(
            (entry) => matches(entry.$1.productID),
          ) ||
          _pendingProducts.any(matches)) {
        return _accountMismatch();
      }
      for (final id in _pendingStoreOwners.keys.where(matches).toList()) {
        await _clearOwner(id);
        debugPrint('IapService: cleared stale Play reservation for $id');
      }
      return null;
    } catch (error) {
      _report('iap.owner', error: error);
      return PurchaseResult.storeUnavailable;
    }
  }

  void _enqueuePurchaseWork(Future<void> Function() work) {
    final next = _purchaseQueue.then((_) => work());
    _purchaseQueue = next.catchError((Object error) {
      _report('iap.process', error: error);
      _safeCompletePurchase(PurchaseResult.error);
      _safeCompleteRestore(false);
    });
  }

  void _onAuthChanged() {
    if (AuthService.instance.hasServerSession) {
      retryPendingPurchases();
    }
  }

  bool _retryQueued = false;

  /// Retry unacknowledged payments after reconnecting or signing in. The
  /// store remains the durable queue across app restarts; no receipt is
  /// persisted in application preferences.
  void retryPendingPurchases() {
    _retryTimer?.cancel();
    _retryTimer = null;
    if (_retryQueued ||
        _pendingVerification.isEmpty ||
        !supportsStoreBilling ||
        !AuthService.instance.hasServerSession) {
      return;
    }
    _retryQueued = true;
    _enqueuePurchaseWork(() async {
      _retryQueued = false;
      // The previous queue item can finish a receipt before this retry runs.
      // Re-read both pending receipts and the current owner at execution time.
      final auth = AuthService.instance;
      if (!auth.hasServerSession) return;
      final currentUserId = auth.currentUser?.id;
      if (currentUserId != null &&
          _pendingVerification.values.any(
            (entry) => entry.$2?.startsWith('appstore:') == true,
          ) &&
          _appleAccountTokens[currentUserId] == null) {
        await _ensureAppleAccountToken(currentUserId);
      }
      if (!auth.hasServerSession || auth.currentUser?.id != currentUserId) {
        return;
      }
      final purchases = _pendingVerification.values
          .where(
            (entry) =>
                entry.$2 == null ||
                _ownerMatches(entry.$2, currentUserId) ||
                (entry.$2!.startsWith('appstore:') &&
                    _appleAccountTokens[currentUserId] == null),
          )
          .toList();
      if (purchases.isNotEmpty) await _onPurchaseUpdated(purchases);
    });
  }

  /// Pauses before re-checking an unconfirmed payment. A fixed 30 seconds
  /// re-sent the same receipt every minute while the server was still busy
  /// with the previous check; the pause now grows to ten minutes.
  static const _retryDelays = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
    Duration(minutes: 5),
    Duration(minutes: 10),
  ];
  int _retryRound = 0;

  @visibleForTesting
  Duration get nextRetryDelay =>
      _retryDelays[_retryRound.clamp(0, _retryDelays.length - 1)];

  void _scheduleRetry() {
    if (_retryTimer != null || !AuthService.instance.hasServerSession) return;
    final delay = nextRetryDelay;
    _retryRound++;
    _retryTimer = Timer(delay, retryPendingPurchases);
  }

  /// Сколько раз запрашиваем тарифы, прежде чем сообщить о сбое.
  static const _productAttempts = 3;

  /// Пауза перед повтором запроса тарифов: 2 с, затем 4 с. В тестах — ноль.
  @visibleForTesting
  static Duration productRetryUnit = const Duration(seconds: 2);

  Future<void>? _loadingProducts;
  bool get loadingProducts => _loadingProducts != null;
  _StoreProductQuery? _storeProductQuery;
  bool _disposed = false;
  String? _purchaseProductId;
  ProductLoadPhase _loadPhase = ProductLoadPhase.background;
  Map<String, dynamic> _productContext = {};
  @visibleForTesting
  static Duration productQueryTimeout = const Duration(seconds: 10);

  Future<void> loadProducts({
    ProductLoadPhase phase = ProductLoadPhase.background,
    PremiumTier? purchaseTier,
  }) {
    if (_disposed) return Future.value();
    if (_loadingProducts == null) {
      // Share a slow native query within one bounded load cycle. Once that
      // cycle ends, keep accepting its late success until a new load starts;
      // then allow recovery even if the previous native query never returns.
      _storeProductQuery = null;
    }
    if (_loadingProducts == null || phase.index > _loadPhase.index) {
      _loadPhase = phase;
    }
    if (phase == ProductLoadPhase.purchase && purchaseTier != null) {
      _purchaseProductId = _productIdForTier(purchaseTier);
    }
    return _loadingProducts ??= Future<void>.microtask(_loadProducts)
        .whenComplete(() {
          _loadingProducts = null;
          _loadPhase = ProductLoadPhase.background;
          _purchaseProductId = null;
          if (!_disposed) notifyListeners();
        });
  }

  void _reportProducts(String code, {StackTrace? stack}) {
    final context = DiagnosticContext.sanitize({
      ..._productContext,
      'phase': _loadPhase.name,
    });
    _onProductDiagnostic?.call(code, context);
    _report('iap.products', code: code, stack: stack, context: context);
  }

  Future<void> _loadProducts() async {
    if (_disposed || !supportsStoreBilling) return;
    if (_readPolicy != null) _policy = await _loadPolicy();
    if (_disposed) return;
    for (var attempt = 1; !_isAvailable; attempt++) {
      _productContext = {'stage': 'availability', 'attempt': attempt};
      String? failure;
      StackTrace? failureStack;
      try {
        if (await _checkStoreAvailability()) break;
        failure = 'store_unavailable';
      } catch (error, stack) {
        _lastErrorMessage = error.toString();
        failure = ErrorReporter.codeFor(error);
        failureStack = stack;
      }
      if (_disposed) return;
      if (attempt >= _productAttempts || _permanentProductFailure(failure)) {
        _reportProducts(failure, stack: failureStack);
        return;
      }
      await Future<void>.delayed(productRetryUnit * attempt);
    }
    var queryAttempt = 0;
    for (var wait = 1; ; wait++) {
      if (_disposed) return;
      if (_storeProductQuery == null) queryAttempt++;
      final query = _storeProductQuery ?? _startProductQuery();
      _productContext = {
        'stage': 'query',
        'attempt': queryAttempt,
        'requestedCount': query.ids.length,
      };
      final failure = await _queryProducts(query);
      if (failure == null) return;
      if (wait == _productAttempts || _permanentProductFailure(failure)) {
        _reportProducts(failure);
        return;
      }
      await Future<void>.delayed(productRetryUnit * wait);
    }
  }

  // Configuration/eligibility failures need user or console action, not a loop.
  static bool _permanentProductFailure(String code) => {
    'developer_error',
    'billing_unavailable',
    'item_unavailable',
  }.contains(code);

  Future<String?> _queryProducts(_StoreProductQuery query) async {
    try {
      // Bound the caller's wait, not the native query. A slow success remains
      // usable by the next wait and also updates an already-open paywall.
      final failure = await query.result.timeout(productQueryTimeout);
      if (_disposed) return null;
      _productContext.addAll(query.context);
      if (identical(_storeProductQuery, query)) _storeProductQuery = null;
      return failure;
    } on TimeoutException catch (error, stack) {
      if (_disposed) return null;
      _lastErrorMessage = error.toString();
      _productContext['frames'] = DiagnosticContext.frames(stack);
      return 'timeout';
    }
  }

  _StoreProductQuery _startProductQuery() {
    final query = _StoreProductQuery(Set.unmodifiable(_productIds));
    _storeProductQuery = query;
    // A previously loaded ProductDetails may contain an expired Google Play
    // offer token. Keep display prices separately, never buy from old details.
    final hadProducts = _products.isNotEmpty;
    _products.clear();
    _trialOffer = null;
    query.result = _fetchProducts(query);
    if (hadProducts) notifyListeners();
    return query;
  }

  Future<String?> _fetchProducts(_StoreProductQuery query) async {
    try {
      var response = await _queryStoreProducts(query.ids);
      if (_disposed || !identical(_storeProductQuery, query)) return null;
      if (response.error == null &&
          response.productDetails.isEmpty &&
          query.ids.length > 3) {
        final baseIds = {productIdMonth, productId3Months, productIdSixMonths};
        if (baseIds.length < query.ids.length) {
          response = await _queryStoreProducts(baseIds);
          if (_disposed || !identical(_storeProductQuery, query)) return null;
        }
      }
      final products = response.productDetails
          .where((product) => query.ids.contains(product.id))
          .toList();
      final regular = <String, ProductDetails>{};
      for (final product in products) {
        if (!_isTrialProduct(product.id) &&
            IapOffer.isRegularPlan(
              product,
              months: product.id == productIdMonth
                  ? 1
                  : product.id == productIdSixMonths
                  ? 6
                  : 3,
            )) {
          regular.putIfAbsent(product.id, () => product);
        }
      }
      final quarter =
          regular[productIdQuarterStandard] ?? regular[productId3Months];
      final missing = {
        if (!regular.containsKey(productIdMonth)) productIdMonth,
        if (!regular.containsKey(productIdSixMonths)) productIdSixMonths,
        if (quarter == null) productId3Months,
      };
      final returnedIds = products.map((product) => product.id).toSet();
      final missingIds = query.ids.difference(returnedIds);
      query.context.addAll({
        'returnedCount': returnedIds.length,
        'missingCount': missingIds.length,
        'missingIds': missingIds.toList(),
      });
      final error = response.error;
      if (error != null) {
        _lastErrorMessage = error.message;
        query.context.addAll({
          'sdkSource': error.source,
          'sdkCodeHash': sha256
              .convert(utf8.encode(error.code))
              .toString()
              .substring(0, 16),
        });
        return ErrorReporter.sdkCode(error.code);
      }
      IapOffer? trial;
      if (quarter != null && _policy.trial) {
        for (final product in products.where((p) => p.id == _selectedTrialId)) {
          try {
            final offer = await IapOffer.trialFor(
              product,
              appleEligible: _appleEligible,
            ).timeout(const Duration(seconds: 2));
            if (offer != null && offer.sameRenewal(IapOffer.paid(quarter))) {
              trial = offer;
              break;
            }
          } catch (_) {
            // Store eligibility is optional; the regular plans remain usable.
          }
        }
      }
      if (_disposed || !identical(_storeProductQuery, query)) return null;
      _products.addAll(regular);
      if (trial != null) {
        _products[trial.product.id] = trial.product;
        _trialOffer = trial;
      }
      _lastErrorMessage = '';
      if (_products.isNotEmpty) {
        notifyListeners();
        unawaited(_savePriceCache());
      }
      if (_purchaseProductId != null &&
          (_products.containsKey(_purchaseProductId) ||
              (_purchaseProductId == productId3Months && quarter != null))) {
        return null;
      }
      if (_products.isEmpty) {
        return await _diagnoseEmptyPlayProducts(query) ?? 'products_not_found';
      }
      if (missing.isNotEmpty) return 'products_incomplete';
      return null;
    } catch (e, stack) {
      if (_disposed || !identical(_storeProductQuery, query)) return null;
      _lastErrorMessage = e.toString();
      query.context['frames'] = DiagnosticContext.frames(stack);
      if (e is PlatformException) {
        query.context['sdkCodeHash'] = sha256
            .convert(utf8.encode(e.code))
            .toString()
            .substring(0, 16);
      }
      return ErrorReporter.codeFor(e);
    }
  }

  ProductDetails? _findProductForTier(PremiumTier tier) {
    if (tier == PremiumTier.threeMonths && _policy.standard) {
      return _products[productIdQuarterStandard] ?? _products[productId3Months];
    }
    return _products[_productIdForTier(tier)];
  }

  static String _productIdForTier(PremiumTier tier) => switch (tier) {
    PremiumTier.weekly => productIdWeek,
    PremiumTier.monthly => productIdMonth,
    PremiumTier.threeMonths => productId3Months,
    PremiumTier.sixMonths => productIdSixMonths,
  };

  IapOffer? storeOffer(PremiumTier tier) {
    final regular = _findProductForTier(tier);
    if (regular == null) return null;
    final trial = _trialOffer;
    if (tier == PremiumTier.threeMonths &&
        trial != null &&
        identical(_products[trial.product.id], trial.product)) {
      return trial;
    }
    return IapOffer.paid(regular);
  }

  bool _isProductForTier(String id, PremiumTier tier) =>
      id == _productIdForTier(tier) ||
      (tier == PremiumTier.threeMonths &&
          (id == productIdQuarterStandard || _isTrialProduct(id)));

  static const _priceCacheKey = 'iap_store_prices';
  final Map<String, String> _cachedPrices = {};

  Future<void> _loadPriceCache() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(
        _priceCacheKey,
      );
      final data = raw == null ? null : jsonDecode(raw);
      if (data is! Map) return;
      for (final tier in PremiumTier.values) {
        final price = data[tier.name];
        if (price is String && price.isNotEmpty) {
          _cachedPrices.putIfAbsent(tier.name, () => price);
        }
      }
    } catch (_) {
      // Без запомненных цен экран просто дождётся ответа магазина.
    }
  }

  Future<void> _savePriceCache() async {
    for (final tier in PremiumTier.values) {
      final product = _findProductForTier(tier);
      if (product != null) _cachedPrices[tier.name] = product.price;
    }
    try {
      await (await SharedPreferences.getInstance()).setString(
        _priceCacheKey,
        jsonEncode(_cachedPrices),
      );
    } catch (_) {}
  }

  @visibleForTesting
  void debugClearPriceCache() => _cachedPrices.clear();

  /// Есть ли сейчас товары магазина, которые можно купить.
  bool hasProductFor(PremiumTier tier) => _findProductForTier(tier) != null;

  bool get hasStoreProducts => _products.isNotEmpty;

  /// A partial response must not stop the paywall retry for the missing tier.
  bool get hasCompleteStoreProducts => PremiumTier.offered.every(hasProductFor);

  /// Цена тарифа для показа: из ответа магазина, а пока он не пришёл — та,
  /// что этот же магазин называл на этом устройстве в прошлый раз (строка
  /// магазина в валюте покупателя, не придуманная нами). null — магазин ещё
  /// ни разу не ответил. Само окно оплаты магазина всегда показывает
  /// актуальную цену.
  String? storePrice(PremiumTier tier) =>
      _findProductForTier(tier)?.price ?? _cachedPrices[tier.name];

  String getProductPrice(PremiumTier tier, String defaultPrice) {
    final product = _findProductForTier(tier);
    if (product != null) {
      return product.price;
    }

    // Store policy: the price shown must be the store's own, in the buyer's
    // currency — no price is invented from another product's currency.
    return defaultPrice;
  }

  String get _store => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
      ? 'appstore'
      : 'googleplay';

  String _verificationError = 'verification_unavailable';

  Future<bool> _verificationAvailable() async {
    _verificationError = 'verification_unavailable';
    if (!AuthService.instance.hasServerSession || !BackendConfig.hasNotifier) {
      return false;
    }
    try {
      final response = await NotifierApi.get(
        '/api/user/store/status',
        query: {'store': _store},
        headers: AuthService.instance.serverHeaders,
      );
      return response.statusCode == 200 &&
          jsonDecode(response.body)['configured'] == true;
    } catch (error) {
      _verificationError = ErrorReporter.codeFor(error);
      return false;
    }
  }

  bool _paymentBusy = false;
  Timer? _storeWaitTimer;
  bool _storeResponseDelayed = false;

  /// Allow the user to leave a stalled sheet without releasing the checkout
  /// lock. The original stream, account reservation and verification stay live.
  bool get storeResponseDelayed => _storeResponseDelayed;

  Future<PurchaseResult> buyProduct(
    PremiumTier tier, {
    IapOffer? expectedOffer,
    bool fromOnboarding = false,
  }) async {
    if (_paymentBusy) {
      _report('iap.buy', code: 'purchase_in_progress');
      return PurchaseResult.error;
    }
    _paymentBusy = true;
    try {
      // A delivered receipt takes priority over a failed availability probe.
      // Otherwise the paywall could offer another payment via SBP.
      if (_retryDeliveredProduct(tier)) return PurchaseResult.error;
      final result = await _buyNative(
        tier,
        expectedOffer,
        fromOnboarding: fromOnboarding,
      );
      if ((result == PurchaseResult.storeUnavailable ||
              result == PurchaseResult.productNotFound) &&
          _retryDeliveredProduct(tier)) {
        return PurchaseResult.error;
      }
      return result;
    } finally {
      _storeWaitTimer?.cancel();
      _storeWaitTimer = null;
      if (_storeResponseDelayed) {
        _storeResponseDelayed = false;
        if (!_disposed) notifyListeners();
      }
      _paymentBusy = false;
    }
  }

  bool hasDeliveredProduct(PremiumTier tier) => _pendingVerification.values.any(
    (entry) => _isProductForTier(entry.$1.productID, tier),
  );

  bool _retryDeliveredProduct(PremiumTier tier) {
    if (!hasDeliveredProduct(tier)) return false;
    final purchase = _pendingVerification.values.firstWhere(
      (entry) => _isProductForTier(entry.$1.productID, tier),
    );
    final currentUserId = AuthService.instance.currentUser?.id;
    final unknownAppleOwner =
        purchase.$2 != null &&
        purchase.$2!.startsWith('appstore:') &&
        (currentUserId == null || _appleAccountTokens[currentUserId] == null);
    if (purchase.$2 != null &&
        !unknownAppleOwner &&
        !_ownerMatches(purchase.$2, currentUserId)) {
      _accountMismatch();
      return true;
    }
    _lastFailure = PurchaseFailure.verificationPending;
    _lastErrorMessage = appL10n.purchaseVerificationPending;
    retryPendingPurchases();
    return true;
  }

  Future<PurchaseResult> _buyNative(
    PremiumTier tier,
    IapOffer? expectedOffer, {
    required bool fromOnboarding,
  }) async {
    if (!supportsStoreBilling) {
      return PurchaseResult.storeUnavailable;
    }

    final owner = AuthService.instance.currentUser?.id;
    _lastErrorMessage = '';
    _lastFailure = PurchaseFailure.other;
    if (!AuthService.instance.hasServerSession) {
      _report('iap.buy', code: 'session_missing');
      return PurchaseResult.error;
    }
    if (!await _verificationAvailable()) {
      _report('iap.buy', code: _verificationError);
      return PurchaseResult.storeUnavailable;
    }

    if (!_isAvailable || _subscription == null) {
      await init();
      if (!_isAvailable) {
        debugPrint('IapService: Store is not available on this device');
        _report('iap.buy', code: 'store_unavailable');
        return PurchaseResult.storeUnavailable;
      }
    }

    // A display query may have started before the user saw these terms.
    // Checkout must fetch the active policy and eligible offers again.
    if (expectedOffer != null && _loadingProducts != null) {
      await _loadingProducts;
    }
    await loadProducts(phase: ProductLoadPhase.purchase, purchaseTier: tier);
    final offer = storeOffer(tier);
    if (_retryDeliveredProduct(tier)) return PurchaseResult.error;
    if (expectedOffer != null &&
        (offer == null || !expectedOffer.sameTerms(offer))) {
      return PurchaseResult.offerChanged;
    }
    if (offer?.hasTrial == true && expectedOffer == null) {
      return PurchaseResult.offerChanged;
    }
    final product = offer?.product;
    if (product == null) {
      debugPrint('IapService: Product for tier $tier not found in Store');
      _report('iap.buy', code: 'product_not_found');
      return PurchaseResult.productNotFound;
    }

    // Google treats different subscription products independently. Look for any
    // existing Premium purchase before offering a second contract in the
    // expanded catalog, including after reinstall or a change of PDD account.
    if (defaultTargetPlatform == TargetPlatform.android &&
        (expectedOffer != null ||
            _policy.standard ||
            _policy.trial ||
            _pendingOnboarding.contains(product.id))) {
      final result = await _reconcilePlayOwner(product.id, allPlans: true);
      if (result != null) return result;
      if (_retryDeliveredProduct(tier)) return PurchaseResult.error;
    }

    // Do not start a second quarterly SKU while the first awaits store approval.
    final siblingIds = {
      ..._pendingProducts,
      ..._pendingStoreOwners.keys,
    }.where((id) => id != product.id && _isProductForTier(id, tier)).toList();
    for (final id in siblingIds) {
      if (!_pendingProducts.contains(id) &&
          defaultTargetPlatform == TargetPlatform.android) {
        final result = await _reconcilePlayOwner(id);
        if (result != null) return result;
        continue;
      }
      _lastFailure = PurchaseFailure.paymentPending;
      return PurchaseResult.error;
    }
    if (_currentPurchaseCompleter != null) {
      _report('iap.buy', code: 'purchase_in_progress');
      return PurchaseResult.error;
    }
    var pendingOwner = _pendingStoreOwners[product.id];
    if (_pendingProducts.contains(product.id)) {
      if (pendingOwner != null && !_ownerMatches(pendingOwner, owner)) {
        return _accountMismatch();
      }
      _lastFailure = PurchaseFailure.paymentPending;
      return PurchaseResult.error;
    }
    if (pendingOwner != null && !_ownerMatches(pendingOwner, owner)) {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final recovered = await _reconcilePlayOwner(product.id);
        if (recovered != null) return recovered;
        if (_retryDeliveredProduct(tier)) return PurchaseResult.error;
        pendingOwner = _pendingStoreOwners[product.id];
      }
      if (pendingOwner != null && !_ownerMatches(pendingOwner, owner)) {
        return _accountMismatch();
      }
    }

    final completer = Completer<PurchaseResult>();
    _currentPurchaseCompleter = completer;

    if (AuthService.instance.currentUser?.id != owner ||
        !AuthService.instance.hasServerSession) {
      _currentPurchaseCompleter = null;
      _report('iap.buy', code: 'account_changed');
      return PurchaseResult.error;
    }
    String? appleToken;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        appleToken = await _appleAccountToken();
        if (appleToken == null) {
          _safeCompletePurchase(PurchaseResult.storeUnavailable);
          return PurchaseResult.storeUnavailable;
        }
      }
      if (AuthService.instance.currentUser?.id != owner ||
          !AuthService.instance.hasServerSession) {
        _safeCompletePurchase(PurchaseResult.error);
        return PurchaseResult.error;
      }
      _pendingStoreOwners[product.id] = owner!;
      _pendingOnboarding.remove(product.id);
      if (fromOnboarding) _pendingOnboarding.add(product.id);
      // Persist before the OS payment sheet: deferred StoreKit transactions can
      // be delivered after the process dies and another account signs in.
      await _saveOwners();
    } catch (error) {
      _report('iap.owner', error: error);
      _safeCompletePurchase(PurchaseResult.error);
      return PurchaseResult.error;
    }
    final purchaseParam = PurchaseParam(
      productDetails: product,
      applicationUserName:
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? sha256
                .convert(utf8.encode(AuthService.instance.currentUser!.id))
                .toString()
          : appleToken,
    );
    _currentPurchaseOwner = owner;
    _currentPurchaseProductId = product.id;
    _storeWaitTimer = Timer(const Duration(minutes: 1), () {
      if (_disposed) return;
      _storeResponseDelayed = true;
      notifyListeners();
    });
    try {
      final launched = await _iap.buyNonConsumable(
        purchaseParam: purchaseParam,
      );
      if (!launched) {
        // No OS purchase was created. Do not leave a durable reservation that
        // would prevent another signed-in account from opening this product.
        await _clearOwner(product.id);
        _report('iap.buy', code: 'purchase_not_started');
        _lastFailure = PurchaseFailure.storeRefused;
        _safeCompletePurchase(PurchaseResult.error);
        return PurchaseResult.error;
      }
    } catch (e) {
      final appleUnknown =
          appleToken != null && e is PlatformException && e.code == 'unknown';
      _report(
        'iap.buy',
        code: appleUnknown ? 'storekit2_unknown' : null,
        error: e,
        context: {
          'phase': 'purchase',
          if (appleToken != null) 'sdkSource': 'app_store',
        },
      );
      if (appleToken != null &&
          e is PlatformException &&
          (appleUnknown || e.code == 'storekit_duplicate_product_object')) {
        _recoveringAppleLaunch = !completer.isCompleted;
        bool delivered() =>
            completer.isCompleted ||
            _currentAppleTransactionId != null ||
            _pendingProducts.contains(product.id);
        if (!delivered()) {
          final receipt = await _unfinishedAppleReceipt(
            product.id,
            appleToken,
            completer.future,
          );
          if (receipt != null && !delivered()) _enqueuePurchases([receipt]);
        }
        if (delivered()) return completer.future;
      }
      await _clearOwner(product.id);
      _lastErrorMessage = e.toString();
      _safeCompletePurchase(PurchaseResult.error);
      return PurchaseResult.error;
    }

    return completer.future;
  }

  // StoreKit can throw without reporting whether a payment was created.
  // Only read verified, unfinished purchases for the original app account.
  // The regular delivery path still requires server verification before finish.
  Future<SK2PurchaseDetails?> _unfinishedAppleReceipt(
    String productId,
    String token,
    Future<PurchaseResult> streamResult,
  ) async {
    try {
      // A verified stream delivery must not wait for a stalled lookup.
      final transactions = await Future.any([
        _unfinishedApplePurchases(),
        streamResult.then((_) => const <SK2Transaction>[]),
      ]).timeout(const Duration(seconds: 3));
      SK2Transaction? transaction;
      for (final candidate in transactions) {
        if (candidate.productId != productId ||
            candidate.appAccountToken?.toLowerCase() != token ||
            (int.tryParse(candidate.id) ?? 0) <= 0) {
          continue;
        }
        if (transaction == null ||
            (int.tryParse(candidate.purchaseDate) ?? 0) >
                (int.tryParse(transaction.purchaseDate) ?? 0)) {
          transaction = candidate;
        }
      }
      if (transaction == null) return null;
      return SK2PurchaseDetails(
        productID: productId,
        purchaseID: transaction.id,
        appAccountToken: token,
        transactionDate: transaction.purchaseDate,
        status: PurchaseStatus.purchased,
        verificationData: PurchaseVerificationData(
          source: 'app_store',
          localVerificationData: transaction.jsonRepresentation ?? '',
          serverVerificationData: transaction.receiptData ?? '',
        ),
      );
    } catch (error) {
      _report('iap.restore', error: error, context: {'sdkSource': 'app_store'});
      return null;
    }
  }

  Future<bool> restorePurchases() async {
    if (_paymentBusy) return false;
    _paymentBusy = true;
    try {
      return await _restoreNative();
    } finally {
      _paymentBusy = false;
    }
  }

  Future<bool> _restoreNative() async {
    _lastFailure = PurchaseFailure.other;
    _restoreTimedOut = false;
    final owner = AuthService.instance.currentUser?.id;
    if (!supportsStoreBilling || !AuthService.instance.hasServerSession) {
      return false;
    }

    if (_restoreCompleter != null) return false;
    final revision = AuthService.instance.accountRevision;
    final completer = Completer<bool>();
    _restoreCompleter = completer;
    _restoreOwner = owner;
    bool current() =>
        identical(_restoreCompleter, completer) && !completer.isCompleted;
    bool sameSession() =>
        AuthService.instance.accountRevision == revision &&
        AuthService.instance.currentUser?.id == owner &&
        AuthService.instance.hasServerSession;

    // Completion comes from the purchase stream. The platform call itself
    // may never return, or may throw after a subsequent restore has begun.
    Future<void> launch() async {
      try {
        if (!_isAvailable || _subscription == null) await init();
        if (!current()) return;
        if (!_isAvailable || !sameSession()) {
          completer.complete(false);
          return;
        }
        await _iap.restorePurchases();
      } catch (e) {
        if (!current()) return;
        _report('iap.restore', error: e);
        completer.complete(false);
      }
    }

    try {
      unawaited(launch());
      const storeWait = Duration(seconds: 35);
      bool timeout() {
        _restoreTimedOut = true;
        _report('iap.restore', code: 'timeout');
        return false;
      }

      final result = await completer.future.timeout(
        storeWait,
        onTimeout: () {
          // Keep the short deadline for a silent store. Once a receipt has
          // arrived, a slow verification may not even have tried its second
          // route yet. Wait for it instead of prompting another restore.
          if (_pendingVerification.isEmpty ||
              AuthService.instance.currentUser?.id != owner) {
            return timeout();
          }
          return completer.future.timeout(
            NotifierApi.storeVerificationTimeout -
                storeWait +
                const Duration(seconds: 5),
            onTimeout: () {
              _lastFailure = PurchaseFailure.verificationPending;
              return timeout();
            },
          );
        },
      );
      return result && sameSession();
    } finally {
      _restoreCompleter = null;
      _restoreOwner = null;
    }
  }

  PremiumTier _tierFromProductId(String productId) {
    if (productId == productIdMonth) return PremiumTier.monthly;
    if (productId == productIdSixMonths) return PremiumTier.sixMonths;
    final id = productId.toLowerCase();
    if (id.contains('3month') ||
        id.contains('3_month') ||
        id.contains('quarter') ||
        id.contains('3m') ||
        id.contains('month_3') ||
        id.contains('three_month') ||
        id.contains('threemonth')) {
      return PremiumTier.threeMonths;
    }
    return PremiumTier.weekly;
  }

  @visibleForTesting
  static String paymentErrorCode(IAPError? error) {
    if (error?.source == 'google_play') {
      for (final response in BillingResponse.values) {
        if (response.toString() == error?.message) {
          return 'play_${response.name}';
        }
      }
    }
    return ErrorReporter.sdkCode(error?.code);
  }

  Future<void> _clearFailedPurchaseOwner(PurchaseDetails purchase) async {
    final product = purchase.productID.isNotEmpty
        ? purchase.productID
        : _currentPurchaseProductId;
    if (product != null &&
        !_pendingVerification.values.any(
          (entry) => entry.$1.productID == product,
        )) {
      await _clearOwner(product);
      _pendingProducts.remove(product);
    }
  }

  Future<void> _onPurchaseUpdated(
    List<_PendingVerification> purchaseDetailsList,
  ) async {
    if (purchaseDetailsList.isEmpty) {
      _safeCompleteRestore(false);
      return;
    }
    PurchaseFailure? failedRestore;
    for (final (purchaseDetails, owner, onboardingOwner)
        in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // In progress
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          if ([
            'purchase_cancelled',
            'purchase_canceled',
            'user_canceled',
          ].contains(purchaseDetails.error?.code)) {
            await _clearFailedPurchaseOwner(purchaseDetails);
            _safeCompletePurchase(PurchaseResult.canceled);
            _safeCompleteRestore(false);
            if (purchaseDetails.pendingCompletePurchase) {
              await _iap.completePurchase(purchaseDetails);
            }
            continue;
          }
          _report('iap.payment', code: paymentErrorCode(purchaseDetails.error));
          await _clearFailedPurchaseOwner(purchaseDetails);
          debugPrint('IapService: purchase error: ${purchaseDetails.error}');
          _lastErrorMessage =
              purchaseDetails.error?.message ?? appL10n.payErrorGeneric;
          _lastFailure = PurchaseFailure.storeRefused;
          _safeCompletePurchase(PurchaseResult.error);
          _safeCompleteRestore(false);
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          final key =
              '${purchaseDetails.productID}:${purchaseDetails.purchaseID ?? purchaseDetails.verificationData.serverVerificationData}';
          final auth = AuthService.instance;
          var pending = _pendingVerification.putIfAbsent(
            key,
            () => (purchaseDetails, owner, onboardingOwner),
          );
          // StoreKit 2 sets pendingCompletePurchase only on purchased events.
          // A restore can replay the very same unverified transaction as
          // restored. Keep the original object that still requires finish(),
          // even if a retry or a failed acknowledgement comes after restore.
          final sameAppleTransaction =
              purchaseDetails is SK2PurchaseDetails &&
              pending.$1 is SK2PurchaseDetails &&
              purchaseDetails.purchaseID?.isNotEmpty == true;
          if (sameAppleTransaction &&
              purchaseDetails.pendingCompletePurchase &&
              !pending.$1.pendingCompletePurchase) {
            pending = (purchaseDetails, pending.$2, pending.$3);
            _pendingVerification[key] = pending;
          }
          final toFinish = sameAppleTransaction ? pending.$1 : purchaseDetails;
          final currentUserId = auth.currentUser?.id;
          final revision = auth.accountRevision;
          var foreignOwner = false;
          if (pending.$2 != null) {
            if (pending.$2!.startsWith('appstore:')) {
              if (auth.hasServerSession && currentUserId != null) {
                final token = await _ensureAppleAccountToken(currentUserId);
                if (token != null &&
                    !_ownerMatches(pending.$2, currentUserId)) {
                  foreignOwner = true;
                }
              }
            } else if (!_ownerMatches(pending.$2, currentUserId)) {
              foreignOwner = true;
            }
          }
          if (foreignOwner) {
            if (_recoveringAppleLaunch &&
                pending.$2?.startsWith('appstore:') == true &&
                !_ownerMatches(pending.$2, _currentPurchaseOwner)) {
              // A different account's stream replay must not consume this
              // attempt. Keep its unfinished receipt queued for that owner.
              if (!toFinish.pendingCompletePurchase) {
                _pendingVerification.remove(key);
              }
              continue;
            }
            if (purchaseDetails.productID.isNotEmpty &&
                _ownerMatches(
                  _pendingStoreOwners[purchaseDetails.productID],
                  currentUserId,
                )) {
              await _clearOwner(purchaseDetails.productID);
            }
            if (purchaseDetails.status == PurchaseStatus.restored &&
                !toFinish.pendingCompletePurchase) {
              _pendingVerification.remove(key);
            }
            final userInitiated =
                _currentPurchaseCompleter != null || _restoreCompleter != null;
            _accountMismatch(report: userInitiated);
            _safeCompletePurchase(PurchaseResult.error);
            failedRestore = PurchaseFailure.accountMismatch;
            continue;
          }
          final userInitiated =
              _currentPurchaseCompleter != null || _restoreCompleter != null;
          await _loadRejectedOwners();
          if (!userInitiated && _isRejectedForUser(currentUserId, key)) {
            _pendingVerification.remove(key);
            if (purchaseDetails.productID.isNotEmpty &&
                _ownerMatches(
                  _pendingStoreOwners[purchaseDetails.productID],
                  currentUserId,
                )) {
              await _clearOwner(purchaseDetails.productID);
            }
            continue;
          }
          final tier = _tierFromProductId(purchaseDetails.productID);
          // The receipt may be a restore or renewal. The visible offer is not
          // evidence of the amount billed for this transaction.
          final price = _isTrialProduct(purchaseDetails.productID)
              ? ''
              : _products[purchaseDetails.productID]?.price ?? '';
          final store = _store;

          // Owner lookup and rejection storage can both yield to a sign-in.
          // Do not send this receipt with the next account's credentials.
          final verified =
              revision == auth.accountRevision &&
              await PremiumService.instance.recordPurchase(
                tier: tier,
                price: price,
                store: store,
                transactionId: purchaseDetails.purchaseID,
                fromOnboarding:
                    currentUserId != null &&
                    _ownerMatches(pending.$3, currentUserId) &&
                    _ownerMatches(pending.$2, currentUserId),
                productId: purchaseDetails.productID,
                purchaseToken:
                    purchaseDetails.verificationData.serverVerificationData,
              );
          if (!verified) {
            final failure = revision == auth.accountRevision
                ? PremiumService.instance.purchaseVerificationFailure
                : PurchaseVerificationFailure.unavailable;
            _lastFailure = switch (failure) {
              PurchaseVerificationFailure.accountMismatch =>
                PurchaseFailure.accountMismatch,
              PurchaseVerificationFailure.legacyOwnerRequired =>
                PurchaseFailure.legacyOwnerRequired,
              PurchaseVerificationFailure.unavailable ||
              null => PurchaseFailure.verificationPending,
              _ => PurchaseFailure.other,
            };
            _lastErrorMessage = _lastFailure == PurchaseFailure.other
                ? appL10n.payErrorGeneric
                : restoreFailureMessage;
            if (failedRestore == null ||
                _lastFailure == PurchaseFailure.accountMismatch ||
                (failedRestore == PurchaseFailure.other ||
                        failedRestore == PurchaseFailure.verificationPending) &&
                    _lastFailure == PurchaseFailure.legacyOwnerRequired) {
              failedRestore = _lastFailure;
            }
            // Do not acknowledge a payment we could not deliver. The store
            // can redeliver it; the user can retry restoration after reconnecting.
            if (_lastFailure == PurchaseFailure.verificationPending) {
              _scheduleRetry();
            } else {
              // A rejected or expired subscription is not a network retry.
              // Leave it unfinished in the store for an explicit restore.
              if (failure == PurchaseVerificationFailure.accountMismatch ||
                  failure == PurchaseVerificationFailure.legacyOwnerRequired) {
                await _markRejectedOwner(currentUserId, key);
              }
              _pendingVerification.remove(key);
              if (purchaseDetails.productID.isNotEmpty &&
                  _ownerMatches(
                    _pendingStoreOwners[purchaseDetails.productID],
                    currentUserId,
                  )) {
                await _clearOwner(purchaseDetails.productID);
              }
            }
            _safeCompletePurchase(PurchaseResult.error);
            continue;
          }
          _retryRound = 0;
          final isRestored = purchaseDetails.status == PurchaseStatus.restored;
          final isTrial = _isTrialProduct(purchaseDetails.productID);
          final product = _products[purchaseDetails.productID];
          final userInitiatedPurchase =
              !isRestored && _currentPurchaseCompleter != null;
          AnalyticsService.instance.trackPurchaseCompleted(
            tier: tier.name,
            method: store,
            restored: isRestored,
            trial: isTrial,
            price: userInitiatedPurchase && !isTrial ? product?.rawPrice : null,
            currency: userInitiatedPurchase && !isTrial
                ? product?.currencyCode
                : null,
            productId: purchaseDetails.productID,
            transactionId: purchaseDetails.purchaseID,
          );
          // StoreKit can report an already owned subscription as restored
          // while the user is waiting for the purchase button to finish.
          _safeCompletePurchase(PurchaseResult.success);
          _safeCompleteRestore(true);
          if (toFinish.pendingCompletePurchase) {
            try {
              await _iap.completePurchase(toFinish);
            } catch (error) {
              _report('iap.complete', error: error);
              _scheduleRetry();
              continue;
            }
          }
          _pendingVerification.remove(key);
          await _clearRejectedOwner(currentUserId, key);
          await _clearOwner(purchaseDetails.productID);
          continue;
        } else if (purchaseDetails.status == PurchaseStatus.canceled) {
          await _clearFailedPurchaseOwner(purchaseDetails);
          _safeCompletePurchase(PurchaseResult.canceled);
          _safeCompleteRestore(false);
        }

        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      }
    }
    // A restore can replay several transactions. Give an owned, active receipt
    // in the same batch a chance to confirm access before returning a failure.
    if (failedRestore != null && _restoreCompleter?.isCompleted == false) {
      _lastFailure = failedRestore;
      _safeCompleteRestore(false);
    }
  }

  void _safeCompletePurchase(PurchaseResult result) {
    if (_currentPurchaseCompleter != null &&
        !_currentPurchaseCompleter!.isCompleted) {
      _currentPurchaseCompleter!.complete(result);
    }
    _currentPurchaseCompleter = null;
    _currentPurchaseOwner = null;
    _currentPurchaseProductId = null;
    _currentAppleTransactionId = null;
    _recoveringAppleLaunch = false;
  }

  void _safeCompleteRestore(bool result) {
    if (_restoreCompleter != null && !_restoreCompleter!.isCompleted) {
      _restoreCompleter!.complete(result);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _storeWaitTimer?.cancel();
    _storeProductQuery = null;
    _appleAccountTokens.clear();
    _retryTimer?.cancel();
    if (_observingAuth) AuthService.instance.removeListener(_onAuthChanged);
    _subscription?.cancel();
    super.dispose();
  }
}
