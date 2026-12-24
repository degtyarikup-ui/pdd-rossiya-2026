import 'package:pdd_israel/data/services/onboarding_service.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/models/exam_question_bank.dart';
import 'package:pdd_israel/data/models/feed_item.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/repositories/feed_repository.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/data/sources/questions_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = QuestionsDataSource();
  late ProgressDataSource progress;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await initAppDateFormatting();
    updateAppLocale(const Locale('ru'));
    progress = ProgressDataSource();
    await progress.init();
  });
  test(
    'Every licence class, language, exam and feed loads from the Israeli bank',
    () async {
      final rules = CountryConfig.current.examRules;
      expect(rules.passThreshold(30), 26);
      expect(rules.totalSeconds, 2400);
      expect(rules.hasAdditionalPhase || rules.hasBlockRule, isFalse);
      for (final lang in ['ru', 'he', 'en']) {
        for (final c in TicketCategory.values) {
          final bank = await source.loadTickets(c, lang);
          expect(bank.length, c.questionCount(lang), reason: '$lang / $c');
          expect(bank.map((e) => e.id).toSet().length, bank.length);
          expect(
            bank.every(
              (e) =>
                  !heldQuestions.contains(e.id) &&
                  e.answers.where((a) => a.isCorrect).length == 1,
            ),
            isTrue,
          );
          final topics = await source.loadTopics(c, lang);
          expect(
            topics.map((topic) => topic['topicId']),
            unorderedEquals(['traffic_laws', 'safety', 'vehicle', 'signs']),
            reason: '$lang / $c',
          );
          final exam = ExamQuestionBank([
            for (final q in bank) {'id': q.id},
          ], rules).mainQuestions(Random(2));
          expect(exam.map((e) => e['id']).toSet().length, 30);
          final items = await FeedRepository(
            source,
            progress,
          ).generateFeedItems(category: c, lang: lang);
          expect(items, hasLength(60));
          expect(
            items.every(
              (e) =>
                  e.type == FeedItemType.ticketQuestion &&
                  e.answers.isNotEmpty &&
                  e.correctAnswerIndex >= 0 &&
                  e.explanation == null,
            ),
            isTrue,
          );
        }
      }
    },
  );
  test(
    'Study progress and saved items are separate for every licence',
    () async {
      for (final c in TicketCategory.values) {
        expect(await progress.isFavorite('il_0010', c), isFalse);
        expect(await progress.isQuestionAnswered('il_0010', c), isFalse);
        await progress.toggleFavorite('il_0010', c);
        await progress.saveAnswer(
          questionId: 'il_0010',
          isCorrect: true,
          selectedAnswerIndex: 0,
          category: c,
        );
      }
      final snapshot = progress.exportProgressSnapshot();
      SharedPreferences.setMockInitialValues({});
      final restored = ProgressDataSource();
      await restored.init();
      await restored.importProgressSnapshot(snapshot);
      for (final c in TicketCategory.values) {
        expect(await restored.isFavorite('il_0010', c), isTrue);
        expect(await restored.isQuestionAnswered('il_0010', c), isTrue);
      }
    },
  );
  testWidgets('Training, feed, profile, achievements and settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await source.loadTickets(TicketCategory.b);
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
    Future<void> render(String name) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(tester.takeException(), isNull);
    }

    await render('home');
    expect(find.text('Игры'), findsNothing);
    expect(find.text(appL10n.tickets), findsWidgets);
    await tester.tap(find.text(appL10n.video).last);
    await render('feed');
    await tester.tap(find.text(appL10n.profile).last);
    await render('profile');
    expect(find.text(appL10n.achievements), findsWidgets);
    await tester.tap(find.byTooltip(appL10n.settings).first);
    await render('settings');
    expect(find.text(appL10n.languageSetting), findsWidgets);
    for (final entry in {
      'he': 'עברית',
      'ru': 'Русский',
      'en': 'English',
    }.entries) {
      await tester.tap(find.text(appL10n.languageSetting).first);
      await render('language picker');
      await tester.tap(find.text(entry.value).last);
      await render('localised settings');
      final strings = lookupAppLocalizations(Locale(entry.key));
      final title = find.text(strings.settings);
      expect(title, findsWidgets);
      expect(find.text(strings.ticketCategorySetting), findsOneWidget);
      expect(
        Directionality.of(tester.element(title.first)),
        entry.key == 'he' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect((await progress.loadAppSettings()).languageCode, entry.key);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });
  testWidgets(
    'First run offers all licence classes, then opens the study plan',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      OnboardingService.instance.resetForTest(shouldShow: true);
      addTearDown(() => OnboardingService.instance.resetForTest());
      await progress.saveAppSettings(
        (await progress.loadAppSettings()).copyWith(languageCode: 'ru'),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressDataSourceProvider.overrideWithValue(progress),
            questionsDataSourceProvider.overrideWithValue(source),
          ],
          child: const PddApp(),
        ),
      );
      Future<void> step() async {
        await tester.pump();
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
      }

      await step();
      expect(find.text(appL10n.onboardingHeroTitle), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text(appL10n.onboardingContinue).last);
        await step();
      }
      for (final c in TicketCategory.values) {
        expect(find.text(c.label), findsWidgets);
      }
      await tester.tap(find.text('C1').last);
      await step();
      await tester.tap(find.text(appL10n.onboardingSeePlan));
      await step();
      expect(find.textContaining('1394'), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    },
  );
}
