import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/profile_photo.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/profile_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Uint8List> thumbnail() async {
  final asset = await rootBundle.load('assets/images/games/city_cover.webp');
  return prepareProfilePhoto(
    asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes),
  );
}

Widget app(Widget home) => ProviderScope(
  child: MaterialApp(
    locale: const Locale('ru'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.lightTheme,
    home: Scaffold(body: home),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final auth = AuthService.instance;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    AuthService.setDebugSignInAvailableForTesting(true);
    await auth.signInDebug(name: 'Анна');
  });
  tearDown(() async {
    await auth.signOut();
    AuthService.setDebugSignInAvailableForTesting(null);
  });

  test(
    'photo is a square PNG, survives local storage and stays with the account',
    () async {
      final photo = await thumbnail();
      final info = ByteData.sublistView(photo);
      expect(info.getUint32(0), 0x89504e47);
      expect(info.getUint32(16), 160);
      expect(info.getUint32(20), 160);
      expect(photo.length, lessThan(120 * 1024));
      final user = auth.currentUser!;
      final revision = auth.accountRevision;
      expect(
        await auth.editProfile(
          owner: user.id,
          accountRevision: revision,
          name: 'Маша 🚗',
          avatar: 'photo',
          photo: photo,
        ),
        isTrue,
      );
      final prefs = await SharedPreferences.getInstance();
      final cached = UserProfile.fromJson(
        prefs.getString('auth_user_profile')!,
      );
      expect(cached.name, 'Маша 🚗');
      expect(cached.providerName, 'Анна');
      expect(cached.photo, photo);
      await auth.signOut();
      await auth.signInDebug(accountId: 'dev_tester_2');
      expect(auth.currentUser!.photo, isNull);
      expect(auth.currentUser!.nickname, isNull);
      expect(
        await auth.editProfile(
          owner: user.id,
          accountRevision: revision,
          name: 'Wrong',
        ),
        isFalse,
      );
      await auth.signOut();
      await auth.signInDebug(name: 'Анна');
      expect(auth.currentUser!.name, 'Маша 🚗');
      expect(auth.currentUser!.photo, photo);
      expect(
        await auth.editProfile(
          owner: user.id,
          accountRevision: auth.accountRevision,
          avatar: 'cone',
        ),
        isTrue,
      );
      expect(auth.currentUser!.useDefaultAvatar, isTrue);
      expect(auth.currentUser!.photo, isNull);
      expect(auth.currentUser!.name, 'Маша 🚗');
      expect(
        await auth.applyProfileSettings({
          'id': user.id,
          'revision': 1,
          'nickname': 'Old',
        }, auth.accountRevision),
        isFalse,
      );
      expect(
        await auth.applyProfileSettings({
          'id': user.id,
          'revision': 3,
          'nickname': 'Old',
        }, revision),
        isFalse,
      );
      expect(auth.currentUser!.name, 'Маша 🚗');
    },
  );

  testWidgets('nickname validation, cancellation and live profile update', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => ProfileModalSheet.show(context, auth.currentUser!),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text(appL10n.profileSignOutAction), findsOneWidget);
      expect(find.text(appL10n.profileDeleteAccountAction), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-add-photo')), findsOneWidget);
      expect(find.text(appL10n.profileSave), findsNothing);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    for (final nickname in ['  ', '\u200b', '🚙' * 31, '<bad>']) {
      await tester.enterText(field, nickname);
      await tester.pumpAndSettle();
      expect(find.text(appL10n.profileNicknameError), findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
    }
    await tester.enterText(field, 'Черновик');
    Navigator.of(tester.element(field)).pop();
    await tester.pumpAndSettle();
    expect(auth.currentUser!.name, 'Анна');
    await open();
    await tester.pumpAndSettle();
    await tester.enterText(field, '  Лиса  ');
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text(appL10n.profileSave));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(auth.currentUser!.name, 'Лиса');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Лиса'), findsOneWidget);
    expect(auth.currentUser!.email, 'dev_tester_1@example.com');
  });

  testWidgets(
    'without a photo the selected cone and add button are centered together',
    (tester) async {
      final user = auth.currentUser!;
      expect(user.photo, isNull);
      expect(user.avatarUrl, isNull);
      expect(user.useDefaultAvatar, isFalse);
      await tester.pumpWidget(app(UserAvatar.profile(user)));
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as ResizeImage).imageProvider,
        const AssetImage('assets/images/default_avatar.webp'),
      );

      await tester.pumpWidget(app(ProfileModalSheet(profile: user)));
      await tester.pumpAndSettle();
      final cone = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == appL10n.avatarCone,
      );
      expect(tester.widget<Semantics>(cone).properties.selected, isTrue);
      expect(find.byIcon(Icons.person_rounded), findsNothing);
      expect(find.byType(UserAvatar), findsOneWidget);
      final add = find.byKey(const ValueKey('profile-add-photo'));
      final coneCenter = tester.getCenter(cone);
      final addCenter = tester.getCenter(add);
      expect(coneCenter.dy, addCenter.dy);
      expect(coneCenter.dx, lessThan(addCenter.dx));
      expect(
        (coneCenter.dx + addCenter.dx) / 2,
        closeTo(tester.getCenter(find.byType(ProfileModalSheet)).dx, 0.01),
      );
      expect(find.text(appL10n.profileSave), findsNothing);
    },
  );

  testWidgets('cancelled picker preserves preview and only Save commits it', (
    tester,
  ) async {
    final photo = await tester.runAsync(thumbnail);
    expect(photo, isNotNull);
    var calls = 0;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => ProfileModalSheet(
                profile: auth.currentUser!,
                pickPhoto: () async => calls++ == 1 ? photo : null,
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final avatars = find.byType(UserAvatar);
    final add = find.byKey(const ValueKey('profile-add-photo'));
    expect(avatars, findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(avatars, findsOneWidget);
    expect(find.text(appL10n.profileSave), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(avatars, findsNWidgets(2));
      expect(tester.widget<UserAvatar>(avatars.first).photo, photo);
      expect(auth.currentUser!.photo, isNull);
    }
    expect(tester.getCenter(avatars.first).dy, tester.getCenter(add).dy);
    expect(tester.getCenter(avatars.last).dy, tester.getCenter(add).dy);
    expect(
      tester.getCenter(avatars.first).dx,
      lessThan(tester.getCenter(avatars.last).dx),
    );
    expect(
      tester.getCenter(avatars.last).dx,
      lessThan(tester.getCenter(add).dx),
    );
    expect(tester.widget<UserAvatar>(avatars.last).useDefault, isTrue);
    await tester.tap(avatars.last);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.profileSave), findsNothing);
    await tester.tap(avatars.first);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text(appL10n.profileSave));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(auth.currentUser!.photo, photo);
    expect(auth.currentUser!.nickname, isNull);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(avatars, findsNWidgets(2));
    expect(tester.widget<UserAvatar>(avatars.first).photo, photo);
    expect(add, findsOneWidget);
    expect(find.text(appL10n.profileSave), findsNothing);
  });
  testWidgets(
    'the actual service mark appears beside the email without a provider caption',
    (tester) async {
      for (final provider in AuthProviderType.values) {
        final profile = UserProfile.fromMap({
          ...auth.currentUser!.toMap(),
          'provider': provider.name,
        });
        await tester.pumpWidget(
          app(ProfileModalSheet(profile: profile, key: ValueKey(provider))),
        );
        await tester.pumpAndSettle();
        final mark = find.byWidgetPredicate(
          (widget) =>
              widget is SvgPicture &&
              widget.bytesLoader is SvgAssetLoader &&
              (widget.bytesLoader as SvgAssetLoader).assetName ==
                  'assets/icons/auth/${provider.name}.svg',
        );
        expect(mark, findsOneWidget);
        expect(
          tester.getCenter(mark).dx,
          lessThan(tester.getTopLeft(find.text(profile.email)).dx),
        );
        expect(find.text(appL10n.profileProviderGoogle), findsNothing);
        expect(find.text(appL10n.profileProviderYandex), findsNothing);
      }
    },
  );
  for (final language in ['ru', 'en', 'kk']) {
    testWidgets(
      'keyboard and small screen keep the save button reachable in $language',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        final locale = Locale(language);
        final strings = lookupAppLocalizations(locale);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.darkTheme,
            home: Scaffold(
              resizeToAvoidBottomInset: false,
              body: ProfileModalSheet(profile: auth.currentUser!),
            ),
          ),
        );
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Жүргізуші');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(strings.profileSave));
        await tester.pumpAndSettle();
        expect(find.text(strings.profileSave).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
