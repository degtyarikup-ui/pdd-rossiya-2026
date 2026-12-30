import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/iap_service.dart';
import 'package:pdd_app/data/services/pending_payment.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/progress_sync_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/data/sources/profile_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

final auth = AuthService.instance;
final premium = PremiumService.instance;
final expiry = DateTime.now().add(const Duration(days: 90));
UserProfile login(String id) {
  final user = UserProfile(
    id: id,
    name: 'Test',
    email: '',
    provider: AuthProviderType.google,
    createdAt: DateTime.now(),
  );
  auth.setSessionForTesting(user: user, token: 'fixture', expiresAt: expiry);
  return user;
}

http.Response reply(Map<String, dynamic> data) =>
    http.Response(jsonEncode(data), 200);

class SilentStore extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final release = Completer<void>();
  int calls = 0;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> restorePurchases({String? applicationUserName}) {
    calls++;
    return release.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Test',
      packageName: 'example.test',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  tearDown(() => auth.setSessionForTesting());

  test(
    'Old answers are not sent back after confirmed removal and signup with the same provider ID',
    () async {
      final sent = Completer<dynamic>();
      var removed = false;
      final source = ProgressDataSource();
      await source.init();
      final sync = ProgressSyncService.forTesting(auth: auth);
      addTearDown(sync.dispose);
      await http.runWithClient(
        () async {
          login('google_fixture');
          sync.init(source);
          await source.saveAnswer(
            category: TicketCategory.ab,
            questionId: 'audit-q1',
            isCorrect: true,
            selectedAnswerIndex: 1,
          );
          await source.toggleFavorite('audit-q1', TicketCategory.ab);
          await sync.syncWithServer();
          final before = (await ProfilePreferences.current()).nativeGameSuffix(
            'google_fixture',
          );
          expect(await auth.deleteAccount(), true);
          expect(removed, true);
          expect(auth.currentUser, null);
          expect(
            await source.getAllQuestionProgress(TicketCategory.ab),
            isEmpty,
          );
          login('google_fixture');
          final prefs = await ProfilePreferences.current();
          expect(prefs.nativeGameSuffix('google_fixture'), isNot(before));
          expect(prefs.nativeGameSuffix('another_player'), isEmpty);
          final snapshot = await sent.future.timeout(
            const Duration(seconds: 4),
          );
          expect(snapshot['questionProgressAb'], isNot(contains('audit-q1')));
          expect(snapshot['favoritesAb'], isNot(contains('audit-q1')));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/user/delete') {
            removed = true;
            return reply({'ok': true, 'deleted': 'google_fixture'});
          }
          if (request.url.path == '/api/user/progress/sync') {
            final body = jsonDecode(request.body)['progress'];
            if (removed && !sent.isCompleted) sent.complete(body);
            return reply({'ok': true, 'progress': body});
          }
          return reply({'ok': true});
        }),
      );
    },
  );

  test(
    'Delayed result of order A does not overwrite the newer saved order B',
    () async {
      const a = '11111111-1111-4111-8111-111111111111';
      const b = '22222222-2222-4222-8222-222222222222';
      final owner = login('google_sbp').id;
      final start = Completer<void>(), response = Completer<http.Response>();
      await http.runWithClient(
        () async {
          await PendingPayment.remember(a, ownerId: owner);
          final check = premium.checkPendingPayment();
          await start.future.timeout(const Duration(seconds: 2));
          await PendingPayment.remember(b, ownerId: owner);
          expect(await PendingPayment.current(ownerId: owner), b);
          response.complete(
            reply({'ok': true, 'order': a, 'status': 'creating'}),
          );
          expect(await check, isNull);
          expect(await PendingPayment.current(ownerId: owner), b);
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/user/pay-check') {
            if (!start.isCompleted) start.complete();
            return response.future;
          }
          return reply({'ok': true});
        }),
      );
    },
  );

  for (final activate in [true, false]) {
    test(
      'An older status cannot override the latest sync, activation=$activate',
      () async {
        final user = login('google_grant_$activate');
        final first = Completer<http.Response>(), started = Completer<void>();
        int statusCalls = 0;
        await http.runWithClient(
          () async {
            await premium.onAuthChanged(user);
            final slow = premium.checkForGrant();
            await started.future.timeout(const Duration(seconds: 2));
            expect(await premium.checkForGrant(), true);
            expect(premium.isPremium, activate);
            first.complete(
              reply({
                'ok': true,
                'isPremium': !activate,
                'premiumExpiresAt': activate ? null : expiry.toIso8601String(),
              }),
            );
            await slow;
            expect(premium.isPremium, activate);
            final cache = (await SharedPreferences.getInstance()).getString(
              'premium_entitlement_v2:google_grant_$activate',
            );
            expect(jsonDecode(cache!)['isPremium'], activate);
          },
          () => MockClient((request) async {
            if (request.url.path == '/api/user/status') {
              if (++statusCalls == 1) {
                started.complete();
                return first.future;
              }
              return reply({
                'ok': true,
                'premiumSource': 'web',
                'isPremium': activate,
                'premiumExpiresAt': activate ? expiry.toIso8601String() : null,
              });
            }
            return reply({
              'ok': true,
              'isPremium': !activate,
              'premiumExpiresAt': activate ? null : expiry.toIso8601String(),
            });
          }),
        );
      },
    );
  }
  testWidgets('Silent native restore releases the lock at 35 seconds', (
    tester,
  ) async {
    login('google_recovery');
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    final store = SilentStore();
    InAppPurchasePlatform.instance = store;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final iap = IapService.forTesting();
    try {
      await iap.init();
      bool? first;
      final pending = iap.restorePurchases().then((value) => first = value);
      await tester.pump(const Duration(seconds: 34));
      expect(first, isNull);
      expect(store.calls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(first, isFalse);
      final retry = iap.restorePurchases();
      await tester.pump();
      expect(store.calls, 2);
      store.release.complete();
      store.updates.add([]);
      await tester.pump();
      expect(await retry, isFalse);
      await pending;
    } finally {
      iap.dispose();
      await store.updates.close();
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
