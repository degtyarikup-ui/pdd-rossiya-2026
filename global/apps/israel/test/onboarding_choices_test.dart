import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/services/onboarding_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_personalize_step.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_smart_practice_step.dart';

Widget _app(Widget step, {bool dark = false}) => MaterialApp(
  theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
  locale: const Locale('ru'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(body: step),
);

void main() {
  testWidgets('Four practice topics use their onboarding illustrations', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const OnboardingSmartPracticeStep()));
    await tester.pumpAndSettle();

    final images = tester.widgetList<Image>(find.byType(Image));
    expect(images.map((image) => (image.image as AssetImage).assetName), [
      'assets/images/onboarding/crossroads.webp',
      'assets/images/onboarding/regulator.webp',
      'assets/images/onboarding/parking.webp',
      'assets/images/onboarding/road_signs.webp',
    ]);
    expect(find.byIcon(Icons.traffic_rounded), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('All six classes share one selection style (dark: $dark)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(dark ? 320 : 390, dark ? 568 : 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var current = TicketCategory.b;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => OnboardingPersonalizeStep(
              selectedCategory: current,
              selectedPace: OnboardingPace.optimal,
              onCategoryChanged: (next) => setState(() => current = next),
              onPaceChanged: (_) {},
            ),
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      final colors = AppColors.of(
        tester.element(find.byType(OnboardingPersonalizeStep)),
      );
      for (final category in TicketCategory.values) {
        final id = switch (category) {
          TicketCategory.b => 'ab',
          TicketCategory.c => 'cd',
          _ => category.name,
        };
        final card = find.byKey(ValueKey('onboarding-category-$id'));
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(current, category);
        final mark = find.descendant(
          of: card,
          matching: find.byIcon(Icons.check_circle_rounded),
        );
        expect(tester.widget<Icon>(mark).color, colors.accent);
        final surface = tester.widget<Material>(
          find.descendant(of: card, matching: find.byType(Material)).first,
        );
        expect(surface.color, colors.lightAccent);
        expect(surface.borderRadius, BorderRadius.circular(20));
        expect(
          find.byIcon(Icons.radio_button_unchecked_rounded),
          findsNWidgets(7),
        );
      }
    });
  }
}
