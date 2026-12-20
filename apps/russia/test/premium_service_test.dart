import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/gemini_ai_service.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PremiumService Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await AuthService.instance.signOut();
      final service = PremiumService.instance;
      await service.init();
    });

    test(
      'Unauthenticated guest user has 5 daily feed cards and no AI access',
      () async {
        final service = PremiumService.instance;
        expect(AuthService.instance.isAuthenticated, false);
        expect(service.dailyFreeLimit, 5);
        expect(service.isPremium, false);
        expect(service.dailyCardsCount, 0);
        expect(service.remainingFreeCards, 5);
        expect(service.canAccessFeed, true);
        expect(service.aiFreeLimit, 0);
        expect(service.aiMessagesCount, 0);
        expect(service.remainingAiMessages, 0);
        expect(service.canSendAiMessage, false);
      },
    );

    test('Guest user feed limit reaches 0 after 5 cards', () async {
      final service = PremiumService.instance;

      for (int i = 0; i < 4; i++) {
        await service.recordCardCompleted();
      }
      expect(service.dailyCardsCount, 4);
      expect(service.remainingFreeCards, 1);
      expect(service.canAccessFeed, true);

      await service.recordCardCompleted();
      expect(service.dailyCardsCount, 5);
      expect(service.remainingFreeCards, 0);
      expect(service.canAccessFeed, false);
    });

    test(
      'Free devices ignore legacy AI allowances and cannot send a chat request',
      () async {
        final service = PremiumService.instance;
        service.applyAiQuota({'remaining': 10, 'limit': 10});
        expect(service.hasServerAiQuota, isFalse);
        expect(service.aiDailyLimit, 0);
        expect(service.canSendAiMessage, isFalse);
        await expectLater(
          GeminiAiService.instance.askAiQuestion(
            questionId: 'q',
            questionText: 'question',
            answers: ['yes'],
            correctAnswerIndex: 0,
            officialExplanation: null,
            conversationHistory: [],
            userMessage: 'why',
          ),
          throwsA(
            isA<AiServiceException>().having(
              (e) => e.premiumRequired,
              'PRO required',
              true,
            ),
          ),
        );
      },
    );

    test(
      'Signing in grants 10 feed cards, legacy message counts never unlock AI',
      () async {
        final service = PremiumService.instance;

        // Simulate a legacy account with cached AI usage.
        for (int i = 0; i < 5; i++) {
          await service.recordCardCompleted();
        }
        for (int i = 0; i < 10; i++) {
          await service.recordAiMessageSent();
        }
        expect(service.remainingFreeCards, 0);
        expect(service.remainingAiMessages, 0);

        // User logs in
        final testUser = UserProfile(
          id: 'test_user_123',
          name: 'Test User',
          email: 'test@example.com',
          provider: AuthProviderType.google,
          createdAt: DateTime.now(),
        );

        await service.onAuthChanged(testUser);

        // The feed has its own allowance.
        expect(service.dailyFreeLimit, 10);
        expect(service.dailyCardsCount, 0);
        expect(service.remainingFreeCards, 10);
        expect(service.canAccessFeed, true);

        expect(service.aiFreeLimit, 0);
        expect(service.aiMessagesCount, 0);
        expect(service.remainingAiMessages, 0);
        expect(service.canSendAiMessage, false);

        // Load usage from the old policy and answer three cards.
        await service.recordCardCompleted();
        await service.recordCardCompleted();
        await service.recordCardCompleted();
        await service.recordAiMessageSent();
        await service.recordAiMessageSent();
        expect(service.dailyCardsCount, 3);
        expect(service.remainingFreeCards, 7);
        expect(service.aiMessagesCount, 2);
        expect(service.remainingAiMessages, 0);

        // User logs out -> returns to guest state (5 cards used, 10 AI used)
        await service.onAuthChanged(null);
        expect(service.dailyFreeLimit, 5);
        expect(service.dailyCardsCount, 5);
        expect(service.remainingFreeCards, 0);
        expect(service.aiMessagesCount, 10);
        expect(service.remainingAiMessages, 0);

        // User logs back in -> restores user state (3 cards used, 2 AI used)
        await service.onAuthChanged(testUser);
        expect(service.dailyFreeLimit, 10);
        expect(service.dailyCardsCount, 3);
        expect(service.remainingFreeCards, 7);
        expect(service.aiMessagesCount, 2);
        expect(service.remainingAiMessages, 0);
      },
    );

    for (final tier in PremiumTier.values) {
      test('Unverified $tier purchase cannot activate premium', () async {
        final service = PremiumService.instance;
        final success = await service.recordPurchase(
          tier: tier,
          price: 'test',
          store: 'googleplay',
          productId: 'unverified',
          purchaseToken: 'unverified',
        );
        expect(success, false);
        expect(service.isPremium, false);
        expect(service.expiresAt, isNull);
      });
    }
  });
}
