import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_personalize_step.dart';
import 'package:pdd_israel/presentation/widgets/license_category_grid.dart';
import 'package:pdd_israel/presentation/widgets/study_topic_art.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initAppDateFormatting();
    for (final family in ['Onest', 'NotoSansHebrew']) {
      final loader = FontLoader(family);
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        loader.addFont(rootBundle.load('assets/fonts/$family-$weight.ttf'));
      }
      await loader.load();
    }
  });

  for (final language in ['he', 'ru', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Setup at 320px: $language, text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final locale = Locale(language);
        final l10n = lookupAppLocalizations(locale);
        final rules = CountryConfig.current.examRules;
        updateAppLocale(locale);
        addTearDown(() => updateAppLocale(const Locale('ru')));
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: scale == 1 ? AppTheme.lightTheme : AppTheme.darkTheme,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(top: 20),
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: scale > 1,
                ),
                child: child!,
              ),
              home: OnboardingScreen(
                preview: true,
                now: DateTime(2026, 8, 31),
                onCompleted: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final next = find.byKey(const ValueKey('onboarding-primary-cta'));
        Future<void> tap(Finder target) async {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        expect(find.text('${rules.mainCount}'), findsOneWidget);
        expect(find.text('${rules.totalMinutes}'), findsOneWidget);
        expect(
          find.text(l10n.onboardingMistakeLimit(rules.maxMistakes)),
          findsOneWidget,
        );
        await tap(next);
        expect(find.byType(StudyTopicArt), findsNWidgets(scale == 1 ? 4 : 0));
        await tap(next);
        expect(find.byType(LicenseVehicleArt), findsNWidgets(6));
        final tile = find.byKey(const ValueKey('license-category-tractor'));
        final pace = find.byKey(const ValueKey('onboarding-pace-30'));
        if (scale == 1) {
          expect(
            tester.getBottomLeft(pace).dy,
            lessThan(tester.getTopLeft(next).dy),
          );
          expect(tile.hitTestable(), findsOneWidget);
        }
        await tap(tile);
        await tap(pace);
        await tap(next);
        const category = TicketCategory.tractor;
        final count = category.questionCount(language);
        expect(
          find.text(
            l10n.onboardingPlanItemTickets(
              (count / rules.mainCount).ceil(),
              count,
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.text(l10n.onboardingPlanReadySubtitle(category.label, 30)),
          findsOneWidget,
        );
        final plot = tester.widget<Transform>(
          find.byKey(const ValueKey('onboarding-forecast-plot')),
        );
        expect(plot.transform.entry(0, 0), language == 'he' ? -1 : 1);
        await tap(find.byKey(const ValueKey('onboarding-back')));
        final state = tester.widget<OnboardingPersonalizeStep>(
          find.byType(OnboardingPersonalizeStep),
        );
        expect(state.selectedCategory, category);
        expect(state.selectedPace.minutesPerDay, 30);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
