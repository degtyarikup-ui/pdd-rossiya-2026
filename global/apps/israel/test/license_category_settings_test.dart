import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/settings/settings_screen.dart';
import 'package:pdd_israel/presentation/widgets/license_category_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final lang in ['ru', 'en', 'he']) {
    testWidgets('settings classes, $lang, 200% dark theme', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final source = ProgressDataSource();
      await source.init();
      final locale = Locale(lang);
      updateAppLocale(locale);
      addTearDown(() => updateAppLocale(const Locale('ru')));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressDataSourceProvider.overrideWithValue(source)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final category in TicketCategory.values) {
        final open = find.text(appL10n.ticketCategorySetting);
        if (open.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            open,
            250,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await Scrollable.ensureVisible(tester.element(open), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(find.byType(LicenseCategoryGrid), findsOneWidget);
        final tile = find.byKey(ValueKey('license-category-${category.name}'));
        await Scrollable.ensureVisible(tester.element(tile), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(find.byType(LicenseCategoryGrid), findsNothing);
        expect((await source.loadAppSettings()).ticketCategory, category);
        expect(find.text(category.label), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
