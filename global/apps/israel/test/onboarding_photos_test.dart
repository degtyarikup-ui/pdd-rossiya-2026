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

  for (final (lang, height, scale, count) in [
    ('ru', 700.0, 1.0, 2),
    ('he', 700.0, 1.0, 2),
    ('en', 700.0, 1.0, 2),
    ('en', 460.0, 1.0, 1),
    ('he', 700.0, 1.8, 1),
    ('ru', 500.0, 1.0, 2),
  ]) {
    testWidgets(
      '$count lazy portrait strips in $lang at height $height, scale $scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(height < 500 ? 320 : 390, height);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const Scaffold(body: OnboardingLearnersStep()),
          ),
        );
        await tester.pumpAndSettle();

        final strips = find.byType(ListView);
        expect(strips, findsNWidgets(count));
        final rows = CountryConfig.onboardingLearnerRows;
        expect(
          tester.getSize(strips.first).height,
          count == 1
              ? (height * 0.30).clamp(118.0, 172.0)
              : ((height - 266) / 2).clamp(138.0, 250.0),
        );
        for (var i = 0; i < count; i++) {
          final strip = tester.widget<ListView>(strips.at(i));
          expect(strip.scrollDirection, Axis.horizontal);
          final row = count == 1 ? rows.expand((strip) => strip) : rows[i];
          expect(strip.semanticChildCount, row.length);
          final images = find.descendant(
            of: strips.at(i),
            matching: find.byType(Image),
          );
          expect(images.evaluate().length, inInclusiveRange(1, row.length - 1));
          String assetOf(Finder image) {
            final resized = tester.widget<Image>(image).image as ResizeImage;
            return (resized.imageProvider as AssetImage).assetName;
          }

          expect(assetOf(images.first), row.first);
          final controller = strip.controller!;
          controller.jumpTo(controller.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(assetOf(images.last), row.last);
        }
      },
    );
  }
}
