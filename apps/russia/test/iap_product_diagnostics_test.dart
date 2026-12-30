import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DiagnosticStore extends InAppPurchasePlatform {
  int queries = 0;
  int availabilityChecks = 0;
  Completer<bool>? availability;
  Completer<ProductDetailsResponse>? pending;
  bool hang = false;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => const Stream.empty();
  @override
  Future<bool> isAvailable() async {
    availabilityChecks++;
    final check = availability;
    return check == null ? true : await check.future;
  }

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async {
    queries++;
    if (hang) return Completer<ProductDetailsResponse>().future;
    if (pending != null) return pending!.future;
    return ProductDetailsResponse(
      productDetails: const [],
      notFoundIDs: ['ru.pdd.pddapp.sub.1month', 'secret@example.com'],
      error: IAPError(
        source: 'app_store',
        code: 'channel-error',
        message: 'TOP_SECRET',
        details: 'TOP_SECRET',
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DiagnosticStore store;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    store = DiagnosticStore();
    InAppPurchasePlatform.instance = store;
    IapService.productRetryUnit = Duration.zero;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    IapService.productQueryTimeout = const Duration(seconds: 10);
  });
  test('startup keeps the payment stream without fetching prices', () async {
    final iap = IapService.forTesting();
    addTearDown(iap.dispose);
    await iap.init();
    expect(store.queries, 0);
    expect(iap.isAvailable, isTrue);
  });
  test(
    'startup and paywall share one pending store connection check',
    () async {
      store.availability = Completer<bool>();
      final iap = IapService.forTesting();
      addTearDown(iap.dispose);
      final startup = iap.init();
      final paywall = iap.loadProducts(phase: ProductLoadPhase.paywall);
      await Future<void>.delayed(Duration.zero);
      expect(store.availabilityChecks, 1);
      store.availability!.complete(true);
      await Future.wait([startup, paywall]);
      expect(store.availabilityChecks, 1);
      expect(store.queries, 3);
    },
  );

  for (final result in ['first', 'second', 'timeout']) {
    testWidgets(
      'Play readiness probes share a single startup deadline ($result)',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final first = Completer<bool>();
        final second = Completer<bool>();
        store.availability = first;
        final iap = IapService.forTesting();
        try {
          var finished = false;
          final init = iap.init().then((_) => finished = true);
          await tester.pump();
          expect(store.availabilityChecks, 1);
          store.availability = second;
          await tester.pump(const Duration(seconds: 5));
          expect(store.availabilityChecks, 2);
          expect(finished, isFalse);
          if (result == 'first') first.complete(true);
          if (result == 'second') second.complete(true);
          await tester.pump();
          expect(finished, result != 'timeout');
          await tester.pump(const Duration(seconds: 5));
          expect(finished, isTrue);
          await init;
          expect(iap.isAvailable, result != 'timeout');
          expect(store.queries, 0);
          // Late failures and successes cannot clobber a new attempt.
          if (result == 'timeout') {
            store.availability = null;
            await iap.init();
          }
          if (!first.isCompleted) first.complete(false);
          if (!second.isCompleted) {
            second.completeError(TimeoutException('late'));
          }
          await tester.pump();
          expect(iap.isAvailable, isTrue);
          expect(tester.takeException(), isNull);
        } finally {
          iap.dispose();
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }

  test(
    'foreground failure reports final attempt, counts and only known missing IDs',
    () async {
      final events = <Map<String, dynamic>>[];
      final iap = IapService.forTesting(
        onProductDiagnostic: (code, context) =>
            events.add({'code': code, ...context}),
      );
      addTearDown(iap.dispose);
      await iap.loadProducts(phase: ProductLoadPhase.paywall);
      expect(store.queries, 3);
      expect(events, hasLength(1));
      expect(events.single['phase'], 'paywall');
      expect(events.single['stage'], 'query');
      expect(events.single['attempt'], 3);
      expect(events.single['returnedCount'], 0);
      expect(events.single['missingCount'], 3);
      expect(events.single['requestedCount'], 3);
      expect(events.single['missingIds'], [
        'ru.pdd.pddapp.sub.1month',
        'ru.pdd.pddapp.sub.6months',
        'ru.pdd.pddapp.sub.3months',
      ]);
      expect(events.single.toString(), isNot(contains('TOP_SECRET')));
      expect(events.single.toString(), isNot(contains('secret@example.com')));
    },
  );
  test(
    'all five missing products are retained when trial pricing is enabled',
    () async {
      final events = <Map<String, dynamic>>[];
      final iap = IapService.forTesting(
        readPolicy: (_) async => (standard: true, trial: true),
        onProductDiagnostic: (code, context) => events.add(context),
      );
      addTearDown(iap.dispose);
      await iap.loadProducts(phase: ProductLoadPhase.paywall);
      expect(events.single['missingCount'], 5);
      expect(events.single['missingIds'], hasLength(5));
      expect(events.single.toString(), isNot(contains('secret@example.com')));
    },
  );
  test('missing product counts include every requested product ID', () async {
    store.pending = Completer<ProductDetailsResponse>()
      ..complete(
        ProductDetailsResponse(productDetails: const [], notFoundIDs: const []),
      );
    final events = <Map<String, dynamic>>[];
    final iap = IapService.forTesting(
      readPolicy: (_) async => (standard: true, trial: false),
      onProductDiagnostic: (code, context) =>
          events.add({'code': code, ...context}),
    );
    addTearDown(iap.dispose);
    await iap.loadProducts(phase: ProductLoadPhase.paywall);
    expect(events.single['code'], 'products_not_found');
    expect(events.single['requestedCount'], 4);
    expect(events.single['returnedCount'], 0);
    expect(events.single['missingCount'], 4);
    expect(events.single['missingIds'], [
      IapService.productIdMonth,
      IapService.productIdSixMonths,
      IapService.productId3Months,
      IapService.productIdQuarterStandard,
    ]);
  });
  test(
    'purchase promotes an in-flight prefetch, shares its query and reports foreground failure',
    () async {
      store.pending = Completer<ProductDetailsResponse>();
      final events = <Map<String, dynamic>>[];
      final iap = IapService.forTesting(
        onProductDiagnostic: (code, context) => events.add(context),
      );
      addTearDown(iap.dispose);
      final background = iap.loadProducts();
      final foreground = iap.loadProducts(phase: ProductLoadPhase.purchase);
      await Future<void>.delayed(Duration.zero);
      expect(store.queries, 1);
      store.pending!.complete(
        ProductDetailsResponse(productDetails: const [], notFoundIDs: const []),
      );
      await Future.wait([background, foreground]);
      expect(store.queries, 3);
      expect(events.single['phase'], 'purchase');
    },
  );
  test(
    'purchase joining an in-flight paywall query can buy its returned tier without waiting for the other',
    () async {
      store.pending = Completer<ProductDetailsResponse>();
      final codes = <String>[];
      final iap = IapService.forTesting(
        onProductDiagnostic: (code, _) => codes.add(code),
      );
      addTearDown(iap.dispose);
      final paywall = iap.loadProducts(phase: ProductLoadPhase.paywall);
      await Future<void>.delayed(Duration.zero);
      final purchase = iap.loadProducts(
        phase: ProductLoadPhase.purchase,
        purchaseTier: PremiumTier.monthly,
      );
      store.pending!.complete(
        ProductDetailsResponse(
          productDetails: [
            ProductDetails(
              id: 'ru.pdd.pddapp.sub.1month',
              title: 'Month',
              description: 'Month',
              price: '99 RUB',
              rawPrice: 99,
              currencyCode: 'RUB',
            ),
          ],
          notFoundIDs: const [],
        ),
      );
      await Future.wait([paywall, purchase]);
      expect(store.queries, 1);
      expect(codes, isEmpty);
      expect(iap.storePrice(PremiumTier.monthly), '99 RUB');
      expect(iap.hasCompleteStoreProducts, isFalse);
    },
  );
  test(
    'a hung product query finishes with a bounded timeout diagnostic',
    () async {
      store.hang = true;
      IapService.productQueryTimeout = const Duration(milliseconds: 1);
      final codes = <String>[];
      final attempts = <int>[];
      final iap = IapService.forTesting(
        onProductDiagnostic: (code, context) {
          codes.add(code);
          attempts.add(context['attempt'] as int);
        },
      );
      addTearDown(iap.dispose);
      await iap.loadProducts(phase: ProductLoadPhase.paywall);
      expect(store.queries, 1);
      expect(codes, ['timeout']);
      expect(attempts, [1]);
    },
  );
  test(
    'reconnects when Android store initially reports unavailable and succeeds on second check',
    () async {
      var checks = 0;
      store.availability = Completer<bool>()..complete(false);
      var reconnects = 0;
      final events = <String>[];
      final iap = IapService.forTesting(
        reconnectPlayStore: () async {
          reconnects++;
          store.availability = Completer<bool>()..complete(true);
          return true;
        },
        queryPlayProducts: (ids) async {
          checks++;
          return ProductDetailsResponse(
            productDetails: [
              for (final id in ids)
                ProductDetails(
                  id: id,
                  title: id,
                  description: id,
                  price: '99 RUB',
                  rawPrice: 99,
                  currencyCode: 'RUB',
                ),
            ],
            notFoundIDs: const [],
          );
        },
        onProductDiagnostic: (code, _) => events.add(code),
      );
      addTearDown(iap.dispose);
      await iap.loadProducts(phase: ProductLoadPhase.paywall);
      expect(reconnects, 1);
      expect(checks, 1);
      expect(events, isEmpty);
      expect(iap.isAvailable, isTrue);
    },
  );
  test(
    'empty Android query diagnoses Play billing status instead of reporting products_not_found',
    () async {
      final codes = <String>[];
      final attempts = <int>[];
      final iap = IapService.forTesting(
        queryPlayProducts: (ids) async => ProductDetailsResponse(
          productDetails: const [],
          notFoundIDs: ids.toList(),
        ),
        checkPlayProductFailure: () async => 'billing_unavailable',
        onProductDiagnostic: (code, context) {
          codes.add(code);
          attempts.add(context['attempt'] as int);
        },
      );
      addTearDown(iap.dispose);
      await iap.loadProducts(phase: ProductLoadPhase.paywall);
      expect(codes, ['billing_unavailable']);
      expect(attempts, [1]);
    },
  );
  test(
    'expanded SKU query returning empty falls back to base 2-SKU query and loads plans',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final requestedBatches = <Set<String>>[];
      final codes = <String>[];
      final iap = IapService.forTesting(
        readPolicy: (_) async => (standard: true, trial: true),
        queryPlayProducts: (ids) async {
          requestedBatches.add(ids);
          if (ids.length > 3) {
            return ProductDetailsResponse(
              productDetails: const [],
              notFoundIDs: ids.toList(),
            );
          }
          return ProductDetailsResponse(
            productDetails: [
              ProductDetails(
                id: IapService.productIdMonth,
                title: 'Month',
                description: 'Month',
                price: '99 RUB',
                rawPrice: 99,
                currencyCode: 'RUB',
              ),
              ProductDetails(
                id: IapService.productIdSixMonths,
                title: '6M',
                description: '6M',
                price: '690 RUB',
                rawPrice: 690,
                currencyCode: 'RUB',
              ),
              ProductDetails(
                id: IapService.productId3Months,
                title: '3M',
                description: '3M',
                price: '299 RUB',
                rawPrice: 299,
                currencyCode: 'RUB',
              ),
            ],
            notFoundIDs: const [],
          );
        },
        onProductDiagnostic: (code, _) => codes.add(code),
      );
      addTearDown(iap.dispose);
      await iap.loadProducts(phase: ProductLoadPhase.paywall);
      expect(requestedBatches, hasLength(2));
      expect(requestedBatches.first.length, 5);
      expect(requestedBatches.last, {
        IapService.productIdMonth,
        IapService.productIdSixMonths,
        IapService.productId3Months,
      });
      expect(codes, isEmpty);
      expect(iap.storePrice(PremiumTier.monthly), '99 RUB');
      expect(iap.storePrice(PremiumTier.threeMonths), '299 RUB');
    },
  );
  test(
    'playPlatformErrorCode maps BillingResponse tokens without leaking raw message',
    () {
      expect(
        IapService.playPlatformErrorCode(
          PlatformException(
            code: 'ERROR',
            message: 'BillingResult: BILLING_UNAVAILABLE user@example.com',
          ),
        ),
        'billing_unavailable',
      );
      expect(
        IapService.playPlatformErrorCode(
          PlatformException(code: 'SERVICE_UNAVAILABLE'),
        ),
        'service_unavailable',
      );
      expect(
        IapService.playPlatformErrorCode(
          PlatformException(code: 'NETWORK_ERROR'),
        ),
        'network',
      );
      expect(
        IapService.playPlatformErrorCode(
          PlatformException(code: 'UNKNOWN_SECRET', message: 'secret'),
        ),
        isNull,
      );
    },
  );
}
