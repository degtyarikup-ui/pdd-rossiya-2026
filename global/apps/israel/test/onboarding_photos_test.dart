import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_learners_step.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('The two rows use all 16 bundled portraits exactly once', () async {
    final rows = CountryConfig.onboardingLearnerRows;
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final portraits = manifest.listAssets().where(
      (asset) => asset.startsWith('assets/images/onboarding/learner_'),
    );
    expect(portraits, hasLength(16));
    expect(rows.expand((row) => row), unorderedEquals(portraits));
  });

  for (final lang in ['ru', 'he', 'en']) {
    testWidgets('Two lazy rows of eight portraits in $lang', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = lang == 'en'
          ? const Size(320, 460)
          : const Size(390, 700);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: OnboardingLearnersStep()),
        ),
      );
      await tester.pumpAndSettle();

      final strips = find.byType(ListView);
      expect(strips, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        final strip = tester.widget<ListView>(strips.at(i));
        expect(strip.scrollDirection, Axis.horizontal);
        expect(strip.semanticChildCount, 8);
        final images = find.descendant(
          of: strips.at(i),
          matching: find.byType(Image),
        );
        expect(images.evaluate().length, inInclusiveRange(1, 7));
        String assetOf(Finder image) {
          final resized = tester.widget<Image>(image).image as ResizeImage;
          return (resized.imageProvider as AssetImage).assetName;
        }

        final row = CountryConfig.onboardingLearnerRows[i];
        expect(assetOf(images.first), row.first);
        final controller = strip.controller!;
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(assetOf(images.last), row.last);
      }
    });
  }
}
