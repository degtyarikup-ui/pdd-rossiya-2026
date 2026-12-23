import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'offline restart preserves premium only for the verified account owner',
    () async {
      final expiry = DateTime.now().add(const Duration(days: 2));
      final user = UserProfile(
        id: 'google_123',
        name: 'Test',
        email: '',
        provider: AuthProviderType.google,
        createdAt: DateTime(2026),
      );
      SharedPreferences.setMockInitialValues({
        'auth_user_profile': user.toJson(),
        'premium_owner_id': user.id,
        'premium_is_active': true,
        'premium_expires_at': expiry.millisecondsSinceEpoch,
      });
      FlutterSecureStorage.setMockInitialValues({
        'pdd_server_session': jsonEncode({
          'userId': user.id,
          'token': 'test-session',
          'expiresAt': expiry.toIso8601String(),
        }),
      });
      await http.runWithClient(() async {
        await PremiumService.instance.init();
        expect(
          PremiumService.instance.isPremium,
          isFalse,
          reason: 'owner not verified yet',
        );
        expect(PremiumService.instance.expiresAt, isNull);
        await AuthService.instance.init();
        expect(PremiumService.instance.isPremium, isTrue);
        var unavailableResponses = 0;
        await http.runWithClient(
          () async {
            await PremiumService.instance.syncWithServer();
            expect(PremiumService.instance.isPremium, isTrue);
            expect(AuthService.instance.currentUser?.id, user.id);
            final prefs = await SharedPreferences.getInstance();
            expect(prefs.getBool('premium_is_active'), isTrue);
            expect(
              prefs.getInt('premium_expires_at'),
              expiry.millisecondsSinceEpoch,
            );
          },
          () => MockClient((_) async {
            unavailableResponses++;
            return http.Response('{}', 503);
          }),
        );
        expect(unavailableResponses, greaterThan(0));
        await PremiumService.instance.onAuthChanged(
          UserProfile(
            id: 'google_other',
            name: 'Other',
            email: '',
            provider: AuthProviderType.google,
            createdAt: DateTime(2026),
          ),
        );
        expect(PremiumService.instance.isPremium, isFalse);
      }, () => MockClient((_) async => throw http.ClientException('offline')));
    },
  );

  test(
    'A → B → A keeps verified access while offline and discards a delayed grant',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = PremiumService.instance;
      final auth = AuthService.instance;
      addTearDown(() => auth.setSessionForTesting());
      final expires = DateTime.now().toUtc().add(const Duration(days: 5));
      Future<void> login(String id) async {
        final user = UserProfile(
          id: id,
          name: 'Test',
          email: '',
          provider: AuthProviderType.google,
          createdAt: DateTime(2026),
        );
        auth.setSessionForTesting(
          user: user,
          token: 'fixture-$id',
          expiresAt: expires,
        );
        await service.onAuthChanged(user);
      }

      final sent = Completer<void>();
      final delayed = Completer<http.Response>();
      var online = true;
      await http.runWithClient(
        () async {
          await login('google_offline_a');
          expect(service.isPremium, isTrue);
          expect(service.hasPendingGrant, isTrue);
          service.applyAiQuota({'remaining': 21, 'limit': 50});
          expect(service.remainingAiMessages, 21);
          final lateGrant = service.checkForGrant();
          await sent.future;
          online = false;
          await login('google_offline_b');
          expect(service.isPremium, isFalse);
          expect(service.purchaseStore, isNull);
          expect(service.grantMessage, isNull);
          expect(service.remainingAiMessages, 3);
          delayed.complete(
            http.Response(
              jsonEncode({
                'isPremium': true,
                'premiumExpiresAt': null,
                'premiumSource': 'admin_grant',
                'grantNotice': {
                  'at': DateTime.now().toIso8601String(),
                  'message': 'late',
                },
              }),
              200,
            ),
          );
          expect(await lateGrant, isFalse);
          expect(service.hasPendingGrant, isFalse);
          expect(service.isPremium, isFalse);
          await login('google_offline_a');
          expect(service.isPremium, isTrue);
          expect(service.expiresAt, expires);
          expect(service.purchaseStore, 'appstore');
          expect(service.hasServerAiQuota, isFalse);
          auth.setSessionForTesting();
          expect(service.isPremium, isFalse);
          expect(service.expiresAt, isNull);
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/user/status') {
            sent.complete();
            return delayed.future;
          }
          if (!online) return http.Response('{}', 403);
          return http.Response(
            jsonEncode({
              'ok': true,
              'isPremium': true,
              'premiumSource': 'appstore',
              'premiumExpiresAt': expires.toIso8601String(),
              'grantNotice': {
                'at': DateTime.now().toIso8601String(),
                'message': 'personal',
              },
            }),
            200,
          );
        }),
      );
    },
  );

  test(
    'Israeli review pass is valid only for the issuing login session',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = PremiumService.instance;
      final auth = AuthService.instance;
      addTearDown(() => auth.setSessionForTesting());
      final expires = DateTime.now().toUtc().add(const Duration(days: 1));
      final user = UserProfile(
        id: 'apple_review',
        name: 'Test',
        email: '',
        provider: AuthProviderType.apple,
        createdAt: DateTime(2026),
      );
      void session(String token) => auth.setSessionForTesting(
        user: user,
        token: token,
        expiresAt: expires,
      );
      var online = true;
      await http.runWithClient(
        () async {
          session('fixture-1');
          await service.onAuthChanged(user);
          expect(service.isPremium, isTrue);
          expect(service.entitlementHeaders.values, contains('review-proof'));
          online = false;
          session('fixture-2');
          expect(service.isPremium, isFalse);
          expect(
            service.entitlementHeaders.values,
            isNot(contains('review-proof')),
          );
          await service.onAuthChanged(user);
          expect(service.isPremium, isFalse);
          expect(
            service.entitlementHeaders.values,
            isNot(contains('review-proof')),
          );
          session('fixture-1');
          await service.onAuthChanged(user);
          expect(service.isPremium, isTrue);
          await service.forgetDeletedAccount(
            await SharedPreferences.getInstance(),
            user.id,
          );
          expect(service.isPremium, isFalse);
          await service.onAuthChanged(null);
          await service.onAuthChanged(user);
          expect(service.isPremium, isFalse);
        },
        () => MockClient((_) async {
          if (!online) return http.Response('{}', 403);
          return http.Response(
            jsonEncode({
              'ok': true,
              'isPremium': true,
              'premiumSource': 'appstore',
              'premiumExpiresAt': expires.toIso8601String(),
              'sandboxPass': 'review-proof',
            }),
            200,
          );
        }),
      );
    },
  );
}
