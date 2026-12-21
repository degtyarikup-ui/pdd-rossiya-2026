import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/pending_payment.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('незавершённый заказ запоминается и возвращается', () async {
    final now = DateTime(2026, 10, 9, 12);
    await PendingPayment.remember('order-1', now: now);
    expect(await PendingPayment.current(now: now), 'order-1');
    expect(
      await PendingPayment.current(now: now.add(const Duration(hours: 1))),
      'order-1',
    );
  });

  test('заказ старше двух часов считается устаревшим и удаляется', () async {
    final now = DateTime(2026, 10, 9, 12);
    await PendingPayment.remember('order-1', now: now);
    expect(
      await PendingPayment.current(now: now.add(const Duration(hours: 3))),
      isNull,
    );
    expect(await PendingPayment.current(now: now), isNull);
  });

  test('после clear заказа нет', () async {
    final now = DateTime(2026, 10, 9, 12);
    await PendingPayment.remember('order-1', now: now);
    await PendingPayment.clear();
    expect(await PendingPayment.current(now: now), isNull);
  });

  test('без записи возвращается null', () async {
    expect(await PendingPayment.current(), isNull);
  });

  test(
    'independent SBP orders survive switching and a delayed clear',
    () async {
      await PendingPayment.remember('first', ownerId: 'a');
      await PendingPayment.remember('second', ownerId: 'b');
      expect(await PendingPayment.current(ownerId: 'a'), 'first');
      expect(await PendingPayment.current(ownerId: 'b'), 'second');
      expect(await PendingPayment.current(), isNull);
      await PendingPayment.remember('later', ownerId: 'a');
      await PendingPayment.clear(ownerId: 'a', order: 'first');
      expect(await PendingPayment.current(ownerId: 'a'), 'later');
      await PendingPayment.clear(ownerId: 'b');
      expect(await PendingPayment.current(ownerId: 'b'), isNull);
      expect(await PendingPayment.current(ownerId: 'a'), 'later');
    },
  );

  test('another account cannot displace a pending legacy order', () async {
    SharedPreferences.setMockInitialValues({
      'pending_sbp_order': 'legacy',
      'pending_sbp_owner': 'a',
      'pending_sbp_at': 12345,
      'pending_sbp_keep_until_resolved': true,
    });
    await PendingPayment.remember('new', ownerId: 'b');
    expect(await PendingPayment.current(ownerId: 'a'), 'legacy');
    await PendingPayment.clear(ownerId: 'a');
    expect(await PendingPayment.current(ownerId: 'b'), 'new');
    expect(await PendingPayment.current(ownerId: 'a'), isNull);
  });
}
