import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/lava_subscription.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/subscription_management_sheet.dart';

void main() {
  const owner = 'google_fixture';
  test('handoff only carries a fresh account check in the fragment', () {
    final uri = LavaSubscription.checkout(owner, android: true);
    expect(uri.removeFragment().toString(), 'https://pdd-drive.app/lava/');
    expect(uri.toString(), isNot(contains(owner)));
    final fields = Uri.splitQueryString(uri.fragment);
    expect(fields['from'], 'android');
    final pair = fields['match']!.split('.');
    expect(pair.first.length, 32);
    expect(
      pair.last,
      sha256.convert(utf8.encode('${pair.first}:$owner')).toString(),
    );
    expect(LavaSubscription.checkout(owner, android: true), isNot(uri));
  });

  testWidgets(
    'cancellation requires confirmation and the current server reference',
    (tester) async {
      final auth = AuthService.instance;
      auth.setSessionForTesting(
        user: UserProfile(
          id: owner,
          name: 'User',
          email: 'u@example.org',
          provider: AuthProviderType.google,
          createdAt: DateTime(2026),
        ),
        token: 'fixture',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      addTearDown(() => auth.setSessionForTesting());
      var cancelled = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: Scaffold(body: LavaManagement())),
          );
          await tester.pumpAndSettle();
          expect(find.text(appL10n.lavaOn), findsOneWidget);
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          expect(cancelled, 0);
          expect(find.text(appL10n.lavaConfirm), findsOneWidget);
          await tester.tap(find.text(appL10n.lavaStop));
          await tester.pumpAndSettle();
          expect(cancelled, 1);
          expect(find.text(appL10n.lavaOff), findsOneWidget);
        },
        () => MockClient((request) async {
          expect(request.url.path, '/api/user/lava');
          final data = jsonDecode(request.body);
          expect(data['userId'], owner);
          if (data['action'] == 'cancel') {
            expect(data['reference'], 'current');
            cancelled++;
          }
          return http.Response(
            jsonEncode({
              'state': 'paid',
              'renewing': cancelled == 0,
              'reference': 'current',
            }),
            200,
          );
        }),
      );
    },
  );
}
