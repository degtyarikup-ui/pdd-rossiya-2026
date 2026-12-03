import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/games/serbia_games.dart';
import 'package:pdd_serbia/main.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:pdd_serbia/ui/feed.dart';
import 'package:pdd_serbia/ui/study_progress.dart';
import 'package:pdd_ui/exam_hero.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;

  setUpAll(() async => catalog = await SerbiaCatalog.load());

  testWidgets('keeps the study dashboard and four product destinations', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    final controller = SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
    tester.view.physicalSize = const Size(412, 865);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SerbiaApp(loadController: () async => controller));
    await tester.pumpAndSettle();

    final tabs = tester.widgetList<NavigationDestination>(
      find.byType(NavigationDestination),
    );
    expect(tabs.map((item) => item.label), [
      'Učenje',
      'Igre',
      'Pitanja',
      'Profil',
    ]);
    final gauge = find.byType(ReadinessGauge);
    final exam = find.text('Probni ispit');
    final topics = find.text('Oblasti');
    final tests = find.text('Testovi').last;
    expect(gauge, findsOneWidget);
    expect(exam, findsOneWidget);
    expect(tester.getTopLeft(gauge).dy, lessThan(tester.getTopLeft(exam).dy));
    expect(tester.getTopLeft(exam).dy, lessThan(tester.getTopLeft(topics).dy));
    expect(tester.getTopLeft(topics).dy, tester.getTopLeft(tests).dy);
    expect(tester.getTopLeft(topics).dx, lessThan(tester.getTopLeft(tests).dx));
    expect(find.text('Oceni aplikaciju'), findsOneWidget);
    expect(find.text('Maraton'), findsOneWidget);

    await tester.tap(find.text('Igre').last);
    await tester.pumpAndSettle();
    expect(find.byType(SerbiaGames), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );

    await tester.tap(find.text('Pitanja').last);
    await tester.pumpAndSettle();
    expect(find.byType(SerbiaFeed), findsOneWidget);

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    final settingsText = find.text('Podešavanja');
    final settings = settingsText.evaluate().isNotEmpty
        ? settingsText.last
        : find.byTooltip('Podešavanja').first;
    await tester.ensureVisible(settings);
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.text('Izgled'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final reference = find.text('Priručnik').last;
    await tester.ensureVisible(reference);
    await tester.tap(reference);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saobraćajni znakovi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nonexistent-sign-999');
    await tester.pumpAndSettle();
    expect(find.text('Nema rezultata.'), findsOneWidget);
  });
  testWidgets('keeps the home and tickets usable at 320 dp and 200% text', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    final first = catalog.questions.first;
    await store.toggleFavorite(first.id);
    await store.saveSession(
      SerbiaSession(questionIds: [first.id], title: 'Test 1'),
    );
    final controller = SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(SerbiaApp(loadController: () async => controller));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Nastavi učenje'), findsOneWidget);
    final dismiss = find.byTooltip('Ukloni sesiju');
    await tester.ensureVisible(dismiss);
    await tester.tap(dismiss);
    await tester.pumpAndSettle();
    final progress = await store.load();
    expect(progress.session, isNull);
    expect(progress.favorites, contains(first.id));

    final tickets = find.text('Testovi');
    await tester.ensureVisible(tickets);
    await tester.tap(tickets);
    await tester.pumpAndSettle();
    expect(find.text('№1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('keeps the short landscape home beside the three study rows', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    final controller = SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SerbiaApp(loadController: () async => controller));
    await tester.pumpAndSettle();
    final hero = find.byType(PddExamHeroCard);
    final topics = find.text('Oblasti');
    expect(tester.widget<PddExamHeroCard>(hero).height, 140);
    expect(tester.getTopLeft(hero).dx, lessThan(tester.getTopLeft(topics).dx));
    expect(tester.takeException(), isNull);
  });
}
