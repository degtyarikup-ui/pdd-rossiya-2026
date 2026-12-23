import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/profile_photo.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/premium_banner_card.dart';
import 'package:pdd_israel/presentation/widgets/profile_modal_sheet.dart';
import 'package:pdd_israel/presentation/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Uint8List> thumbnail() async {
  final asset = await rootBundle.load('assets/images/default_avatar.webp');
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
  late Map<String, dynamic> server;
  late List<Map<String, dynamic>> requests;
  final owner = UserProfile(
    id: 'apple_test',
    name: 'Анна',
    email: 'sample@example.invalid',
    provider: AuthProviderType.apple,
    createdAt: DateTime.utc(2026, 1, 1),
  );

  MockClient client() => MockClient((request) async {
    expect(request.url.path, '/api/user/profile');
    expect(request.headers['authorization'], 'Bearer sample-session');
    final body =
        jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, dynamic>;
    expect(body['id'], owner.id);
    requests.add(body);
    server['revision'] = (server['revision'] as int) + 1;
    if (body.containsKey('nickname')) server['nickname'] = body['nickname'];
    if (body.containsKey('avatar')) {
      server['avatarId'] = body['avatar'] == 'photo' ? 'avatar-test' : null;
      server['photo'] = body['photo'];
      server['useDefaultAvatar'] = body['avatar'] == 'default';
    }
    return http.Response.bytes(
      utf8.encode(jsonEncode({'ok': true, 'profile': server})),
      200,
    );
  });

  void useAccount(UserProfile user) => auth.setSessionForTesting(
    user: user,
    token: 'sample-session',
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );

  setUp(() {
    updateAppLocale(const Locale('ru'));
    SharedPreferences.setMockInitialValues({});
    requests = [];
    server = {'id': owner.id, 'revision': 0};
    useAccount(owner);
  });
  tearDown(() => auth.setSessionForTesting());

  testWidgets('banner car is cropped on the outside edge in RTL and LTR', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        app(
          Directionality(
            textDirection: direction,
            child: const Center(
              child: SizedBox(
                width: 150,
                height: 90,
                child: PremiumBannerArtwork(isPremium: false),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final slot = tester.getRect(find.byType(PremiumBannerArtwork));
      final car = tester.getRect(
        find.byKey(const ValueKey('premium-car-arrival')),
      );
      if (direction == TextDirection.rtl) {
        expect(car.left, lessThan(slot.left));
        expect(car.right, lessThanOrEqualTo(slot.right));
      } else {
        expect(car.left, greaterThanOrEqualTo(slot.left));
        expect(car.right, greaterThan(slot.right));
      }
    }
  });

  test(
    'thumbnail is a square PNG, owner-scoped and cached after save',
    () async {
      final photo = await thumbnail();
      final info = ByteData.sublistView(photo);
      expect(info.getUint32(0), 0x89504e47);
      expect(info.getUint32(16), 160);
      expect(info.getUint32(20), 160);
      expect(photo.length, lessThan(128 * 1024));
      final revision = auth.accountRevision;
      await http.runWithClient(() async {
        expect(
          await auth.editProfile(
            owner: owner.id,
            accountRevision: revision,
            name: 'נועה 🚗',
            avatar: 'photo',
            photo: photo,
          ),
          isTrue,
        );
        final prefs = await SharedPreferences.getInstance();
        final cached = UserProfile.fromJson(
          prefs.getString('auth_user_profile')!,
        );
        expect(cached.name, 'נועה 🚗');
        expect(cached.providerName, 'Анна');
        expect(cached.photo, photo);
        expect(
          requests.single.keys,
          unorderedEquals(['id', 'nickname', 'avatar', 'photo']),
        );
        expect(
          await auth.applyProfileSettings({
            'id': owner.id,
            'revision': 2,
            'nickname': 'Nome',
            'avatarId': 'avatar-test',
          }, revision),
          isTrue,
        );
        expect(auth.currentUser!.photo, photo);
        expect(
          await auth.applyProfileSettings({
            'id': owner.id,
            'revision': 1,
            'nickname': 'Old',
          }, revision),
          isFalse,
        );
        expect(
          await auth.applyProfileSettings({
            'id': owner.id,
            'revision': 3,
            'nickname': 'Other',
            'avatarId': 'new',
          }, revision),
          isFalse,
        );
        expect(
          await auth.applyProfileSettings({
            'id': 'apple_other',
            'revision': 3,
            'nickname': 'Other',
          }, revision),
          isFalse,
        );
        expect(
          await auth.applyProfileSettings({
            'id': owner.id,
            'revision': 3,
            'nickname': 'Old',
          }, revision - 1),
          isFalse,
        );
        expect(auth.currentUser!.name, 'Nome');
        server['revision'] = 2;
        expect(
          await auth.editProfile(
            owner: owner.id,
            accountRevision: revision,
            avatar: 'default',
            name: 'Анна',
          ),
          isTrue,
        );
        expect(requests.last['nickname'], isNull);
        expect(auth.currentUser!.useDefaultAvatar, isTrue);
        expect(auth.currentUser!.photo, isNull);
        expect(auth.currentUser!.name, 'Анна');
        useAccount(
          UserProfile.fromMap({...owner.toMap(), 'id': 'apple_other'}),
        );
        expect(
          await auth.editProfile(
            owner: owner.id,
            accountRevision: revision,
            name: 'Wrong',
          ),
          isFalse,
        );
        expect(requests, hasLength(2));
        expect(auth.currentUser!.photo, isNull);
        expect(auth.currentUser!.nickname, isNull);
      }, client);
    },
  );
  test(
    'a late save after signing out cannot restore the old photo or user',
    () async {
      final clientAuth = AuthService.forTesting(
        writeSession: (data) async {},
        clearSession: () async {},
      );
      addTearDown(clientAuth.dispose);
      clientAuth.setSessionForTesting(
        user: owner,
        token: 'sample-session',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      final photo = await thumbnail();
      final oldRevision = clientAuth.accountRevision;
      final response = Completer<http.Response>();
      final started = Completer<void>();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_user_profile', owner.toJson());
      await http.runWithClient(
        () async {
          final saving = clientAuth.editProfile(
            owner: owner.id,
            accountRevision: oldRevision,
            avatar: 'photo',
            photo: photo,
          );
          await started.future;
          await clientAuth.signOut();
          expect(clientAuth.accountRevision, greaterThan(oldRevision));
          expect(clientAuth.currentUser, isNull);
          expect(prefs.getString('auth_user_profile'), isNull);
          clientAuth.setSessionForTesting(
            user: owner,
            token: 'new-session',
            expiresAt: DateTime.now().add(const Duration(hours: 1)),
          );
          response.complete(
            http.Response.bytes(
              utf8.encode(
                jsonEncode({
                  'ok': true,
                  'profile': {
                    'id': owner.id,
                    'revision': 1,
                    'avatarId': 'old',
                    'photo': base64Encode(photo),
                  },
                }),
              ),
              200,
            ),
          );
          expect(await saving, isFalse);
          expect(clientAuth.currentUser!.photo, isNull);
          expect(prefs.getString('auth_user_profile'), isNull);
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/user/profile') {
            started.complete();
            return response.future;
          }
          expect(request.url.path, '/api/auth/logout');
          return http.Response('{}', 200);
        }),
      );
    },
  );

  test(
    'the profile on sign-in takes precedence over local choices and stale settings',
    () async {
      auth.setSessionForTesting();
      final clientAuth = AuthService.forTesting(writeSession: (data) async {});
      addTearDown(clientAuth.dispose);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('default_avatar_${owner.id}', true);
      final photo = await thumbnail();
      final ok = await http.runWithClient(
        () => clientAuth.completeSignInForTesting(owner, 'credential'),
        () => MockClient((request) async {
          if (request.url.path != '/api/auth/session') {
            return http.Response('{}', 200);
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'user': owner.toMap(),
                'profile': {
                  'id': owner.id,
                  'nickname': 'נועה',
                  'revision': 3,
                  'useDefaultAvatar': false,
                  'avatarId': 'current',
                  'photo': base64Encode(photo),
                },
                'token': 'sample-session',
                'expiresAt': DateTime.now()
                    .toUtc()
                    .add(const Duration(hours: 1))
                    .toIso8601String(),
              }),
            ),
            200,
          );
        }),
      );
      expect(ok, isTrue);
      final user = clientAuth.currentUser!;
      expect(user.name, 'נועה');
      expect(user.providerName, 'Анна');
      expect(user.useDefaultAvatar, isFalse);
      expect(user.photo, photo);
      expect(user.profileRevision, 3);
      expect(
        UserProfile.fromJson(prefs.getString('auth_user_profile')!).photo,
        photo,
      );
    },
  );

  test('failed edit does not alter the local profile', () async {
    final ok = await http.runWithClient(
      () => auth.editProfile(
        owner: owner.id,
        accountRevision: auth.accountRevision,
        name: 'Another',
      ),
      () => MockClient((_) async => http.Response('{}', 503)),
    );
    expect(ok, isFalse);
    expect(auth.currentUser, same(owner));
    expect(owner.withServerProfile(null), isNull);
    expect(
      owner.withServerProfile({
        'id': owner.id,
        'revision': 1,
        'avatarId': 'bad',
        'photo': 'bad!',
      }),
      isNull,
    );
    expect(
      () => UserProfile.fromMap({...owner.toMap(), 'provider': 'unsupported'}),
      throwsFormatException,
    );
  });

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
    expect(find.text(appL10n.profileVisibility), findsOneWidget);
    await http.runWithClient(() async {
      await tester.tap(find.text(appL10n.profileSave));
      await tester.pumpAndSettle();
    }, client);
    await tester.pumpAndSettle();
    expect(auth.currentUser!.name, 'Лиса');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Лиса'), findsOneWidget);
    expect(auth.currentUser!.email, owner.email);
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
    expect(find.text(appL10n.profileVisibility), findsOneWidget);
    await http.runWithClient(() async {
      await tester.tap(find.text(appL10n.profileSave));
      await tester.pumpAndSettle();
    }, client);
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
      }
    },
  );
  for (final language in ['ru', 'en', 'he']) {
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
        updateAppLocale(locale);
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
        await tester.enterText(find.byType(TextField), 'נועה');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(strings.profileSave));
        await tester.pumpAndSettle();
        expect(find.text(strings.profileSave).hitTestable(), findsOneWidget);
        if (language == 'he') {
          final context = tester.element(find.text(strings.profileSave));
          expect(
            DefaultTextStyle.of(context).style.fontFamilyFallback,
            contains('NotoSansHebrew'),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
