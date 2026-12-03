import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/auth.dart';
import 'package:pdd_serbia/l10n/gen/serbia_strings.dart';
import 'package:pdd_serbia/ui/account.dart';
import 'package:pdd_serbia/ui/theme.dart';

class _Auth extends SerbiaAuth {
  SerbiaUser? _user;
  @override
  SerbiaUser? get user => _user;

  SerbiaAuthResult nextSignIn = SerbiaAuthResult.success;
  int deletions = 0;

  @override
  Future<SerbiaAuthResult> signIn() async {
    if (nextSignIn == SerbiaAuthResult.success) {
      _user = const SerbiaUser(
        id: 'test-user',
        name: 'Ana',
        email: 'ana@example.com',
      );
      notifyListeners();
    }
    return nextSignIn;
  }

  @override
  Future<SerbiaAuthResult> signOut() async {
    _user = null;
    notifyListeners();
    return SerbiaAuthResult.success;
  }

  @override
  Future<SerbiaAuthResult> deleteAccount() async {
    deletions++;
    return signOut();
  }
}

void main() {
  Future<void> show(WidgetTester tester, _Auth auth) async {
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: SerbiaStrings.localizationsDelegates,
        supportedLocales: SerbiaStrings.supportedLocales,
        locale: const Locale('sr'),
        theme: serbiaTheme(Brightness.light),
        home: Scaffold(
          body: ListView(children: [SerbiaAccountPanel(auth: auth)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a cancelled chooser leaves the guest profile in place; the next attempt signs in and can sign out',
    (tester) async {
      final auth = _Auth()..nextSignIn = SerbiaAuthResult.cancelled;
      await show(tester, auth);
      final button = find.byKey(const ValueKey('serbia-google-sign-in'));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      auth.nextSignIn = SerbiaAuthResult.success;
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('ana@example.com'), findsOneWidget);
      await tester.tap(find.text('Ana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Odjavi se'));
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
      expect(auth.deletions, 0);
    },
  );

  testWidgets(
    'deletion requires explicit confirmation and returns to a guest profile',
    (tester) async {
      final auth = _Auth();
      await auth.signIn();
      await show(tester, auth);
      for (final confirm in [false, true]) {
        await tester.tap(find.text('Ana'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Obriši nalog'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(find.text(confirm ? 'Obriši nalog' : 'Otkaži'));
        await tester.pumpAndSettle();
        expect(auth.deletions, confirm ? 1 : 0);
      }
      expect(
        find.byKey(const ValueKey('serbia-google-sign-in')),
        findsOneWidget,
      );
    },
  );
}
