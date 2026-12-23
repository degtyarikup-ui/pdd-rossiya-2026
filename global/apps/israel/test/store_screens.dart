// Capture the production widgets into a local store kit, outside Git.
// flutter test --no-pub --dart-define=SCHOOL_PILOT=false -r expanded test/store_screens.dart
import 'dart:io';
import 'package:pdd_israel/presentation/widgets/progress_panel_card.dart';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/onboarding_service.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/data/sources/questions_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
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
    for (final pair in {
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    }.entries) {
      await (FontLoader(pair.key)..addFont(rootBundle.load(pair.value))).load();
    }
    await initAppDateFormatting();
  });
  for (final spec in [
    ('play', 1080.0, 1920.0, 2.75),
    ('iphone', 1320.0, 2868.0, 3.0),
    ('ipad', 2064.0, 2752.0, 2.0),
  ]) {
    for (final lang in ['he', 'ru', 'en']) {
      testWidgets('${spec.$1} $lang', (tester) async {
        SharedPreferences.setMockInitialValues({});
        OnboardingService.instance.resetForTest();
        final source = QuestionsDataSource();
        final progress = ProgressDataSource();
        await progress.init();
        await progress.saveAppSettings(
          (await progress.loadAppSettings()).copyWith(languageCode: lang),
        );
        updateAppLocale(Locale(lang));
        tester.view.physicalSize = Size(spec.$2, spec.$3);
        tester.view.devicePixelRatio = spec.$4;
        tester.platformDispatcher.localeTestValue = Locale(lang);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearLocaleTestValue);
        debugDefaultTargetPlatformOverride = spec.$1 == 'play'
            ? TargetPlatform.android
            : TargetPlatform.iOS;
        try {
          await tester.runAsync(() async {
            await source.loadTickets(TicketCategory.b, lang);
          });
          final key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: ProviderScope(
                overrides: [
                  progressDataSourceProvider.overrideWithValue(progress),
                  questionsDataSourceProvider.overrideWithValue(source),
                ],
                child: const PddApp(),
              ),
            ),
          );
          Future<void> render([String? name]) async {
            for (var i = 0; i < 14; i++) {
              await tester.pump(const Duration(milliseconds: 150));
              if (i == 2 || i == 9) {
                await tester.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 160)),
                );
              }
            }
            expect(tester.takeException(), isNull);
            if (name == null) return;
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: spec.$4);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              const out = String.fromEnvironment('IL_QA_OUTPUT',defaultValue: '../../../../output/Israel/Store');
              final path = File(
                '$out/$lang/${spec.$1}/$name.png',
              );
              await path.parent.create(recursive: true);
              await path.writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }

          await render();
          final later = find.text(appL10n.notificationPromptLater);
          if (later.evaluate().isNotEmpty) await tester.tap(later.last);
          await render('01-home');
          if (const bool.hasEnvironment('IL_QA_OUTPUT')) {
            await tester.tap(find.byType(ProgressPanelCard).first);
            await render('07-statistics');
            expect(find.text(appL10n.studyStatistics), findsOneWidget);
            Navigator.of(tester.element(find.text(appL10n.studyStatistics).first)).pop();
            await render();
          }
          await tester.tap(find.text(appL10n.topics).first);
          await render('03-topics');
          Navigator.of(tester.element(find.text(appL10n.topics).first)).pop();
          await render();
          await tester.tap(find.text(appL10n.tickets).last);
          await render('04-sets');
          Navigator.of(tester.element(find.text(appL10n.tickets).first)).pop();
          await render();
          await tester.tap(find.text(appL10n.video).last);
          await render('02-feed');
          await tester.tap(find.text(appL10n.profile).last);
          await render('05-profile');
          await tester.tap(find.byTooltip(appL10n.settings).first);
          await render('06-settings');
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 5));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  }
}
