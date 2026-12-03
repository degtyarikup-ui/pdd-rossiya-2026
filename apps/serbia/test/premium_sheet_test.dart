import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/billing.dart';
import 'package:pdd_serbia/l10n/gen/serbia_strings.dart';
import 'package:pdd_serbia/ui/premium.dart';
import 'package:pdd_serbia/ui/theme.dart';

class _Billing extends SerbiaBilling {
  _Billing(this.offers) : super.unavailable();
  @override
  final List<SerbiaOffer> offers;
  SerbiaOffer? requested;
  bool active = false;
  @override
  bool get isPremium => active;
  @override
  BillingStatus get status =>
      offers.isEmpty ? BillingStatus.unavailable : BillingStatus.ready;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> buy(SerbiaOffer offer) async {
    requested = offer;
  }

  @override
  Future<void> restore() async {
    active = true;
    notifyListeners();
  }
}

void main() {
  const quarter = SerbiaOffer(
    productId: 'quarter-trial',
    basePlanId: 'three-months',
    price: '599 RSD',
    period: 'P3M',
    trialDays: 3,
  );
  const weekly = SerbiaOffer(
    productId: 'week',
    basePlanId: 'weekly',
    price: '149 RSD',
    period: 'P1W',
  );

  Future<void> show(
    WidgetTester tester,
    _Billing billing, {
    double scale = 1,
  }) async {
    addTearDown(billing.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: SerbiaStrings.localizationsDelegates,
        supportedLocales: SerbiaStrings.supportedLocales,
        locale: const Locale('sr'),
        theme: serbiaTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: SerbiaPremiumSheet(billing: billing),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'trial discloses renewal and switching plans buys the displayed weekly offer',
    (tester) async {
      final billing = _Billing([quarter, weekly]);
      await show(tester, billing);
      expect(find.textContaining('599 RSD svaka tri meseca'), findsOneWidget);
      expect(find.text('Započni besplatni probni period'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('premium-plan-P1W')));
      await tester.pumpAndSettle();
      expect(find.textContaining('149 RSD svake nedelje'), findsOneWidget);
      final purchase = find.byKey(const ValueKey('premium-purchase'));
      await tester.ensureVisible(purchase);
      await tester.tap(purchase);
      expect(billing.requested, same(weekly));
    },
  );

  testWidgets(
    'an unavailable store never shows a placeholder buy button, and restore updates the sheet',
    (tester) async {
      final billing = _Billing([]);
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await show(tester, billing, scale: 1.8);
      expect(find.byKey(const ValueKey('premium-purchase')), findsNothing);
      expect(find.text('Tri meseca'), findsOneWidget);
      expect(find.text('Nedelju dana'), findsOneWidget);
      final restore = find.text('Vrati kupovine');
      await tester.ensureVisible(restore);
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.text('Premium je aktivan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
