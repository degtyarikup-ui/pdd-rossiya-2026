import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/main.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;

  setUpAll(() async => catalog = await SerbiaCatalog.load());

  test(
    'the Adobe switch fallback retains transparent, red and dark pixels',
    () async {
      final sign = catalog.signs.values
          .expand((group) => group)
          .singleWhere((sign) => sign.number == 'I-13');
      expect(sign.imageAsset, endsWith('/I-13.png'));
      final source = await rootBundle.loadString(
        sign.imageAsset.replaceFirst('.png', '.svg'),
      );
      expect(source, contains('<switch'));

      final png = await rootBundle.load(sign.imageAsset);
      final codec = await ui.instantiateImageCodec(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      final bytes = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      var red = 0;
      var ink = 0;
      var transparent = 0;
      final pixels = bytes!.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
      for (var index = 0; index < pixels.length; index += 4) {
        final r = pixels[index];
        final g = pixels[index + 1];
        final b = pixels[index + 2];
        final alpha = pixels[index + 3];
        if (alpha == 0) transparent++;
        if (alpha < 200) continue;
        if (r > 140 && g < 90 && b < 90) red++;
        if (r < 90 && g < 90 && b < 90) ink++;
      }
      expect(red, greaterThan(1000));
      expect(ink, greaterThan(700));
      expect(transparent, greaterThan(1000));
      frame.image.dispose();
      codec.dispose();
    },
  );

  testWidgets('shows the raster sign and keeps the simple SVG as vector', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    final controller = SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
    await tester.pumpWidget(SerbiaApp(loadController: () async => controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Priručnik').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saobraćajni znakovi'));
    await tester.pumpAndSettle();

    final query = find.byType(TextField);
    await tester.enterText(query, 'Odronjavanje');
    await tester.pumpAndSettle();
    expect(find.text('Odronjavanje kamenja'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName.endsWith('/I-13.png'),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);

    await tester.enterText(query, 'Klizav kolovoz');
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
  });
}
