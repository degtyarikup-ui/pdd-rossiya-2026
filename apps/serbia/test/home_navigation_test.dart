import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/main.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;

  setUpAll(() async => catalog = await SerbiaCatalog.load());

  testWidgets(
    'opens native-language learning, reference and progress screens',
    (tester) async {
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
      await tester.pumpWidget(
        SerbiaApp(loadController: () async => controller),
      );
      await tester.pumpAndSettle();
      expect(find.text('Probni ispit'), findsOneWidget);
      final settings = find.byTooltip('Podešavanja');
      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(find.text('Izgled'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Priručnik').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saobraćajni znakovi'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'nonexistent-sign-999');
      await tester.pumpAndSettle();
      expect(find.text('Nema rezultata.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Napredak').last);
      await tester.pumpAndSettle();
      expect(find.text('Istorija ispita'), findsOneWidget);
    },
  );
}
