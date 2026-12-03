import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:pdd_serbia/billing.dart';
import 'package:pdd_serbia/play_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const week = SerbiaOffer(
  productId: serbiaWeek,
  basePlanId: 'weekly',
  price: '149 RSD',
  period: 'P1W',
);

class TestStore implements SerbiaStore {
  final stream = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  List<PurchaseDetails> inventory = [];
  bool online = true;
  bool catalogFailed = false;
  bool inventoryFailed = false;
  SerbiaOffer? selected;

  @override
  Stream<List<PurchaseDetails>> get updates => stream.stream;
  @override
  Future<bool> available() async => online;
  @override
  Future<List<SerbiaOffer>> loadOffers() async {
    if (catalogFailed) throw StateError('catalog error');
    return [week];
  }

  @override
  Future<List<PurchaseDetails>> owned() async {
    if (inventoryFailed) throw StateError('inventory error');
    return inventory;
  }

  @override
  Future<bool> launch(SerbiaOffer offer) async {
    selected = offer;
    return true;
  }
}

PurchaseDetails receipt(
  PurchaseStatus status, {
  String id = serbiaWeek,
  String token = 'play-token',
}) => PurchaseDetails(
  productID: id,
  status: status,
  transactionDate: null,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: token,
    source: 'google_play',
  ),
);

Future<void> untilStatus(
  SerbiaBilling billing,
  BillingStatus status,
  void Function() trigger,
) async {
  final done = Completer<void>();
  void listener() {
    if (!done.isCompleted && billing.status == status) done.complete();
  }

  billing.addListener(listener);
  try {
    trigger();
    await done.future.timeout(const Duration(seconds: 2));
  } finally {
    billing.removeListener(listener);
  }
}

GooglePlayProductDetails product(
  String id, {
  int amount = 599000000,
  String currency = 'RSD',
  int freeCycles = 1,
}) {
  final trial = id == serbiaQuarterTrial;
  final details = ProductDetailsWrapper(
    productType: ProductType.subs,
    productId: id,
    name: id,
    title: id,
    description: id,
    subscriptionOfferDetails: [
      SubscriptionOfferDetailsWrapper(
        basePlanId: id == serbiaWeek ? 'weekly' : 'three-months',
        offerId: trial ? 'trial-3-days' : null,
        offerTags: const [],
        offerIdToken: 'offer-$id',
        pricingPhases: [
          if (trial)
            PricingPhaseWrapper(
              billingCycleCount: freeCycles,
              billingPeriod: 'P3D',
              formattedPrice: '0',
              priceAmountMicros: 0,
              priceCurrencyCode: currency,
              recurrenceMode: RecurrenceMode.finiteRecurring,
            ),
          PricingPhaseWrapper(
            billingCycleCount: 0,
            billingPeriod: id == serbiaWeek ? 'P1W' : 'P3M',
            formattedPrice: '599 RSD',
            priceAmountMicros: amount,
            priceCurrencyCode: currency,
            recurrenceMode: RecurrenceMode.infiniteRecurring,
          ),
        ],
      ),
    ],
  );
  return GooglePlayProductDetails.fromProductDetails(details).single;
}

void main() {
  test(
    'shows the eligible trial, its real renewal price and its exact native offer',
    () {
      final weekly = product(serbiaWeek);
      final quarter = product(serbiaQuarter);
      final trial = product(serbiaQuarterTrial);
      final catalog = selectSerbiaOffers([weekly, trial, quarter], 'RS');
      final selected = catalog.keys.first;
      expect(catalog.keys.last.productId, serbiaWeek);
      expect(selected.productId, serbiaQuarterTrial);
      expect(selected.trialDays, 3);
      expect(selected.price, '599 RSD');
      expect(selected.period, 'P3M');
      expect(catalog[selected]!.offerToken, 'offer-$serbiaQuarterTrial');
      for (final country in ['', 'RU']) {
        expect(
          selectSerbiaOffers([quarter, trial], country).keys.single.trialDays,
          0,
        );
      }
      for (final invalid in [
        product(serbiaQuarterTrial, amount: 700000000),
        product(serbiaQuarterTrial, currency: 'USD'),
        product(serbiaQuarterTrial, freeCycles: 2),
      ]) {
        expect(
          selectSerbiaOffers([quarter, invalid], 'RS').keys.single.productId,
          serbiaQuarter,
        );
      }
      expect(selectSerbiaOffers([trial], 'RS'), isEmpty);
    },
  );

  test(
    'verification requires a matching server response and treats network failures as retryable',
    () async {
      Future<DateTime?> response(int status, Object body) => http.runWithClient(
        () => verifySerbiaPurchase(serbiaWeek, 'receipt'),
        () => MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.scheme, 'https');
          expect(request.url.path, '/api/serbia/google-play/verify');
          expect(jsonDecode(request.body), {
            'productId': serbiaWeek,
            'purchaseToken': 'receipt',
          });
          return http.Response(jsonEncode(body), status);
        }),
      );
      final date = DateTime.utc(2027);
      expect(
        await response(200, {
          'productId': serbiaWeek,
          'active': true,
          'expiresAt': date.toIso8601String(),
        }),
        date,
      );
      expect(
        await response(200, {
          'productId': serbiaWeek,
          'active': false,
          'expiresAt': null,
        }),
        isNull,
      );
      expect(await response(422, {}), isNull);
      for (final code in [403, 404, 429, 503]) {
        await expectLater(response(code, {}), throwsStateError);
      }
      await expectLater(
        response(200, {'productId': serbiaQuarter, 'active': true}),
        throwsFormatException,
      );
    },
  );

  group('Google Play purchases', () {
    late DateTime clock;
    late DateTime? expiry;
    late TestStore store;
    late SharedPreferences prefs;
    late SerbiaBilling billing;
    bool verificationFailed = false;
    int verifications = 0;
    SerbiaBilling instance() => SerbiaBilling(
      store: store,
      prefs: prefs,
      now: () => clock,
      verify: (id, token) async {
        verifications++;
        if (verificationFailed) throw StateError('temporarily unavailable');
        return expiry;
      },
    );
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      clock = DateTime.utc(2027, 1, 1);
      expiry = clock.add(const Duration(days: 7));
      verificationFailed = false;
      verifications = 0;
      store = TestStore();
      billing = instance();
      await billing.start();
    });
    tearDown(() async {
      billing.dispose();
      await store.stream.close();
    });

    test(
      'purchase targets selected offer; pending does not grant, verified event grants and survives restart',
      () async {
        await billing.buy(week);
        expect(store.selected, same(week));
        expect(billing.busy, isTrue);
        await untilStatus(billing, BillingStatus.pending, () {
          store.stream.add([receipt(PurchaseStatus.pending)]);
        });
        expect(billing.isPremium, isFalse);
        expect(verifications, 0);
        await untilStatus(billing, BillingStatus.restored, () {
          store.stream.add([receipt(PurchaseStatus.purchased)]);
        });
        expect(verifications, 1);
        expect(billing.expiresAt, expiry);
        expect(
          prefs.getKeys().map(prefs.get).join(' '),
          isNot(contains('play-token')),
        );
        billing.dispose();
        store.online = false;
        billing = instance();
        await billing.start();
        expect(billing.isPremium, isTrue);
        clock = expiry!;
        expect(billing.isPremium, isFalse);
      },
    );

    test(
      'user can cancel the Play sheet with empty product ID and retry',
      () async {
        await billing.buy(week);
        await untilStatus(billing, BillingStatus.canceled, () {
          store.stream.add([receipt(PurchaseStatus.canceled, id: '')]);
        });
        expect(billing.isPremium, isFalse);
        expect(billing.busy, isFalse);
        expect(verifications, 0);
        await billing.buy(week);
        expect(billing.status, BillingStatus.purchasing);
      },
    );

    test(
      'valid ownership restores without catalog; temporary errors preserve only matching owned access',
      () async {
        store.inventory = [receipt(PurchaseStatus.purchased)];
        store.catalogFailed = true;
        await billing.restore();
        expect(billing.status, BillingStatus.restored);
        expect(billing.isPremium, isTrue);
        verificationFailed = true;
        await billing.restore();
        expect(billing.status, BillingStatus.error);
        expect(billing.isPremium, isTrue);
        store.inventoryFailed = true;
        await billing.restore();
        expect(billing.isPremium, isTrue);
        store.inventoryFailed = false;
        store.inventory = [
          receipt(PurchaseStatus.purchased, token: 'another-account-token'),
        ];
        await billing.restore();
        expect(billing.isPremium, isFalse);
      },
    );

    test(
      'a temporarily unverified purchase blocks a second checkout but restore stays available',
      () async {
        store.inventory = [receipt(PurchaseStatus.purchased)];
        verificationFailed = true;
        await billing.restore();
        expect(billing.isPremium, isFalse);
        expect(billing.awaitingVerification, isTrue);
        await billing.buy(week);
        expect(store.selected, isNull);
        verificationFailed = false;
        await billing.restore();
        expect(billing.awaitingVerification, isFalse);
        expect(billing.isPremium, isTrue);
      },
    );

    test(
      'successful empty inventory after account change and revoked token remove access',
      () async {
        store.inventory = [receipt(PurchaseStatus.purchased)];
        await billing.restore();
        expect(billing.isPremium, isTrue);
        expiry = null;
        await billing.restore();
        expect(billing.isPremium, isFalse);
        expiry = clock.add(const Duration(days: 1));
        await billing.restore();
        expect(billing.isPremium, isTrue);
        store.inventory = [];
        await billing.restore();
        expect(billing.status, BillingStatus.empty);
        expect(billing.isPremium, isFalse);
      },
    );
    test('unrecognized products cannot be verified or grant access', () async {
      store.inventory = [receipt(PurchaseStatus.purchased, id: 'foreign.id')];
      await billing.restore();
      expect(verifications, 0);
      expect(billing.isPremium, isFalse);
    });
    test(
      'unverified purchase fails visibly and can be recovered via restore',
      () async {
        expiry = null;
        await billing.buy(week);
        await untilStatus(billing, BillingStatus.error, () {
          store.stream.add([receipt(PurchaseStatus.purchased)]);
        });
        expect(billing.busy, isFalse);
        expect(billing.isPremium, isFalse);
        expiry = clock.add(const Duration(days: 1));
        store.inventory = [receipt(PurchaseStatus.purchased)];
        await billing.restore();
        expect(billing.isPremium, isTrue);
      },
    );
  });
}
