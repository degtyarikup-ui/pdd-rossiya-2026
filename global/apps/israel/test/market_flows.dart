import 'package:pdd_israel/presentation/screens/exam/exam_screen.dart';
import 'package:pdd_israel/presentation/screens/training/training_screen.dart';
import 'package:pdd_israel/data/services/iap_service.dart';
import 'package:pdd_israel/presentation/widgets/premium_plans_sheet.dart';
import 'package:pdd_israel/presentation/widgets/premium_plan_card.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'israel_test_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        InAppPurchase.instance;
        InAppPurchasePlatform.instance = IsraelTestStore();
        debugDefaultTargetPlatformOverride = spec.$1 == 'play'
            ? TargetPlatform.android
            : TargetPlatform.iOS;
        try {
          final bank = (await tester.runAsync(
            () => source.loadTickets(TicketCategory.b, lang),
          ))!;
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
          Future<void> render() async {
            for (var i = 0; i < 12; i++) {
              await tester.pump(const Duration(milliseconds: 150));
              if (i == 2 || i == 9) {
                await tester.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 45)),
                );
              }
            }
            expect(tester.takeException(), isNull);
          }

          await render();
          final later = find.text(appL10n.notificationPromptLater);
          if (later.evaluate().isNotEmpty) await tester.tap(later.last);
          await render();
          final nav = Navigator.of(
            tester.element(find.text(appL10n.topics).first),
          );
          final questions = bank.take(30).map((q) => q.toMap()).toList();
          nav.push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  TrainingScreen(questions: questions, title: appL10n.training),
            ),
          );
          await render();
          expect(find.byType(TrainingScreen), findsOneWidget);
          nav.pop();
          await render();
          nav.push(
            MaterialPageRoute<void>(
              builder: (_) => ExamScreen(
                allQuestions: questions,
                resume: {
                  'questions': questions,
                  'answers': List<int?>.filled(30, null),
                  'index': 0,
                  'remainingSeconds': 2398,
                },
              ),
            ),
          );
          await render();
          expect(find.byType(ExamScreen), findsOneWidget);
          nav.pop();
          await render();
          // The sheet discards stale offers on open. Exercise its actual query,
          // including the first cold start without any cached prices.
          addTearDown(IapService.instance.products.clear);
          PremiumPlansSheet.show(
            tester.element(find.text(appL10n.topics).first),
          );
          await render();
          expect(IapService.instance.hasCompleteStoreProducts, isTrue);
          expect(find.textContaining('39.90'), findsWidgets);
          expect(find.textContaining('99.90'), findsWidgets);
          expect(find.text(appL10n.paywallPlanMonth), findsWidgets);
          final cards = find.byType(PremiumPlanCard);
          expect(cards, findsNWidgets(2));
          expect(tester.widget<PremiumPlanCard>(cards.first).selected, isTrue);
          Future<void> capturePlan(String period) async {
            const out = String.fromEnvironment('IL_QA_OUTPUT');
            if (out.isEmpty || lang != 'he' || spec.$1 != 'iphone') return;
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: spec.$4);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                '$out/$period.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }

          await capturePlan('month');
          await tester.tap(find.text(appL10n.paywallPlanHalfYear).first);
          await render();
          expect(tester.widget<PremiumPlanCard>(cards.last).selected, isTrue);
          await capturePlan('six-months');
          nav.pop();
          await render();
          await tester.tap(find.text(appL10n.topics).first);
          await render();
          Navigator.of(tester.element(find.text(appL10n.topics).first)).pop();
          await render();
          await tester.tap(find.text(appL10n.tickets).last);
          await render();
          Navigator.of(tester.element(find.text(appL10n.tickets).first)).pop();
          await render();
          await tester.tap(find.text(appL10n.video).last);
          await render();
          await tester.tap(find.text(appL10n.profile).last);
          await render();
          await tester.tap(find.byTooltip(appL10n.settings).first);
          await render();
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 5));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  }
}
