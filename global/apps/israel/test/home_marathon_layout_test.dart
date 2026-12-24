import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/data/models/question.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/home/home_screen.dart';
import 'package:pdd_israel/presentation/screens/training/marathon_entry.dart';
import 'package:pdd_israel/presentation/widgets/home_card_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const capture = bool.fromEnvironment('PDD_CAPTURE_MARATHON');
  setUpAll(() async {
    // Use the shipped font for layout assertions as well as exported previews.
    // Ahem's square glyphs distort the existing exam badges at large text sizes.
    {
      final fonts = FontLoader(AppTheme.fontFamily);
      fonts.addFont(rootBundle.load('assets/fonts/Onest-Regular.ttf'));
      await fonts.load();
      await (FontLoader('NotoSansHebrew')..addFont(
            rootBundle.load('assets/fonts/NotoSansHebrew-Regular.ttf'),
          ))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });

  Future<void> screenshot(
    WidgetTester tester,
    GlobalKey key,
    String name,
  ) async {
    if (!capture) return;
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('../../../../output/Israel/study/$name.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final config in [
    (
      name: 'phone',
      size: const Size(390, 844),
      scale: 1.0,
      lang: 'ru',
      dark: false,
    ),
    (
      name: 'compact-resume',
      size: const Size(320, 568),
      scale: 1.0,
      lang: 'ru',
      dark: false,
    ),
    for (final lang in ['ru', 'en', 'he'])
      (
        name: lang == 'he' ? 'compact-large-text' : 'compact-large-text-$lang',
        size: const Size(320, 568),
        scale: 2.0,
        lang: lang,
        dark: false,
      ),
    (
      name: 'landscape',
      size: const Size(844, 390),
      scale: 1.0,
      lang: 'en',
      dark: false,
    ),
    (
      name: 'hebrew',
      size: const Size(390, 844),
      scale: 1.0,
      lang: 'he',
      dark: false,
    ),
    (
      name: 'dark',
      size: const Size(414, 896),
      scale: 1.0,
      lang: 'ru',
      dark: true,
    ),
  ]) {
    testWidgets('home cards and resume actions fit ${config.name}', (
      tester,
    ) async {
      updateAppLocale(Locale(config.lang));
      addTearDown(() => updateAppLocale(const Locale('ru')));
      tester.view.physicalSize = config.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'notification_prompt_shown': true,
        'home_exam_concept_index': 1,
        'favorites_ab': config.dark ? '["removed"]' : '["saved","removed"]',
      });
      final source = ProgressDataSource();
      await source.init();
      final key = GlobalKey();
      final navigator = GlobalKey<NavigatorState>();
      final total = TicketCategory.b.questionCount(config.lang);
      final resume = config.name == 'compact-resume';
      final insets = EdgeInsets.only(top: resume ? 24 : 44, bottom: 24);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressDataSourceProvider.overrideWithValue(source),
            isAuthenticatedProvider.overrideWithValue(false),
            currentUserProvider.overrideWithValue(null),
            statsProvider.overrideWith(
              (_) async => {
                'correctAnswers': 138,
                'answeredQuestions': 252,
                'wrongQuestions': config.dark ? 0 : 114,
                'passedTickets': 1,
                'totalQuestions': total,
                'totalTickets': 43,
              },
            ),
            ticketsProvider.overrideWith(
              (_) async => [
                {
                  'number': 1,
                  'questions': [
                    Question(id: 'saved', question: 'Saved', answers: []),
                  ],
                },
              ],
            ),
            unfinishedSessionProvider.overrideWith(
              (_) async =>
                  resume ? {'title': 'Билет 1', 'index': 4, 'total': 30} : null,
            ),
          ],
          child: MaterialApp(
            navigatorKey: navigator,
            debugShowCheckedModeBanner: false,
            theme: config.dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            locale: Locale(config.lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(config.scale),
                padding: insets,
                viewPadding: insets,
              ),
              child: RepaintBoundary(key: key, child: child!),
            ),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (capture) {
        final imageContext = tester.element(find.byType(HomeScreen));
        await tester.runAsync(() async {
          for (final name in ['topics', 'tickets', 'errors', 'favorites']) {
            await precacheImage(
              AssetImage('assets/images/home_icon_$name.png'),
              imageContext,
            );
          }
        });
        await tester.pumpAndSettle();
      }
      final context = tester.element(find.byType(HomeScreen));
      final l10n = AppLocalizations.of(context);
      expect(
        find.widgetWithText(Badge, '114'),
        config.dark ? findsNothing : findsOneWidget,
      );
      expect(
        find.widgetWithText(Badge, '1'),
        config.dark ? findsNothing : findsOneWidget,
      );
      expect(find.widgetWithText(Badge, '0'), findsNothing);
      if (!config.dark) {
        final examBadgeFinder = find.widgetWithText(Badge, 'B');
        final examBadge = tester.widget<Badge>(examBadgeFinder);
        final examBadgeSize = tester.getSize(examBadgeFinder);
        for (final label in const ['114', '1']) {
          final countFinder = find.widgetWithText(Badge, label);
          final countBadge = tester.widget<Badge>(countFinder);
          final countSize = tester.getSize(countFinder);
          expect(countBadge.padding, HomeCardBadge.padding);
          expect(countBadge.padding, examBadge.padding);
          expect(countBadge.textStyle?.fontSize, examBadge.textStyle?.fontSize);
          expect(
            countBadge.textStyle?.fontWeight,
            examBadge.textStyle?.fontWeight,
          );
          expect(
            countBadge.textStyle?.letterSpacing,
            examBadge.textStyle?.letterSpacing,
          );
          expect(countSize.height, closeTo(examBadgeSize.height, 0.1));
          expect(countSize.width, greaterThanOrEqualTo(countSize.height - 0.1));
        }
      }
      expect(find.text(l10n.rateUs), findsOneWidget);
      expect(find.text(l10n.marathon), findsOneWidget);
      final ratePosition = tester.getBottomLeft(find.text(l10n.rateUs));
      final marathonPosition = tester.getBottomLeft(find.text(l10n.marathon));
      expect(ratePosition.dy, closeTo(marathonPosition.dy, 0.1));
      expect(
        ratePosition.dx,
        config.lang == 'he'
            ? greaterThan(marathonPosition.dx)
            : lessThan(marathonPosition.dx),
      );
      if (config.scale == 1 && config.size.height > config.size.width) {
        if (resume) expect(find.text(l10n.continueSession), findsOneWidget);
        final scroll = Scrollable.of(tester.element(find.text(l10n.marathon)));
        expect(scroll.position.maxScrollExtent, lessThanOrEqualTo(.5));
        final pill = tester.getRect(
          find.byKey(const ValueKey('navigation-pill')),
        );
        expect(marathonPosition.dy, lessThan(pill.top));
        expect(find.text(l10n.marathon).hitTestable(), findsOneWidget);
        expect(find.text(l10n.rateUs).hitTestable(), findsOneWidget);
      }
      await screenshot(tester, key, 'home-${config.name}');
      await tester.ensureVisible(find.text(l10n.marathon));
      await tester.pumpAndSettle();
      expect(find.text(l10n.marathon).hitTestable(), findsOneWidget);
      expect(find.text(l10n.rateUs).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      final dialog = showDialog<bool>(
        context: context,
        builder: (_) => MarathonResumeDialog(answered: 16, total: total),
      );
      await tester.pumpAndSettle();
      final primary = find.widgetWithText(ElevatedButton, l10n.continueButton);
      await tester.ensureVisible(primary);
      await tester.pumpAndSettle();
      expect(primary.hitTestable(), findsOneWidget);
      final style = Theme.of(
        tester.element(primary),
      ).elevatedButtonTheme.style!;
      expect(
        style.backgroundColor!.resolve({}),
        AppColors.of(context).accentFill,
      );
      expect(style.foregroundColor!.resolve({}), AppColors.of(context).white);
      await screenshot(tester, key, 'resume-${config.name}');
      await tester.ensureVisible(find.text(l10n.marathonRestart));
      await tester.pumpAndSettle();
      expect(find.text(l10n.marathonRestart).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byTooltip(l10n.close));
      await tester.tap(find.byTooltip(l10n.close));
      expect(await dialog, isNull);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
