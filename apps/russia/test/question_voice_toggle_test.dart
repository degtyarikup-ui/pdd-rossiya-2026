import 'helpers/achievement_awards.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/services/sound_effects_service.dart';
import 'package:pdd_app/presentation/widgets/ai_explanation_sheet.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'question_video_stage_test.dart' show TestDecoder;
import 'helpers/video_library.dart';
import 'package:pdd_app/data/models/marathon_progress.dart';
import 'package:pdd_app/presentation/widgets/question_video_ticket.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';
import 'package:pdd_app/presentation/screens/exam/exam_review_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/data/models/app_settings.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/exam/exam_screen.dart';
import 'package:pdd_app/presentation/screens/settings/settings_screen.dart';
import 'package:pdd_app/presentation/screens/training/training_screen.dart';
import 'package:pdd_app/presentation/widgets/question_voice_toggle.dart';
import 'package:pdd_app/presentation/widgets/question_video_hint_button.dart';
import 'package:pdd_app/presentation/widgets/premium_badge.dart';
import 'package:pdd_app/presentation/widgets/premium_benefits_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingTts implements TtsService {
  final questions = <String?>[];
  var stops = 0;

  @override
  final status = ValueNotifier<NarrationStatus>(NarrationStatus.idle);

  @override
  Future<void> configure({
    required bool enabled,
    required double speed,
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> setAppActive(bool active) async {}

  @override
  Future<void> resume() async {}

  @override
  Future<Duration?> remainingPlaybackDuration() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> speakQuestion({
    String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) async => questions.add(rawQuestionId);

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> dispose() async {}

  @override
  Future<void> updateLanguage(String lang) async {}

  @override
  Future<Duration?> speakOrPlayFeedItem({
    required String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) async => null;
}

final _premiumAccess = StateProvider<bool>((ref) => true);

List<Map<String, dynamic>> _questions() => List.generate(
  60,
  (i) => {
    'id': 'q$i',
    'question': 'Тестовый вопрос ${i + 1}',
    'answers': [
      {'text': 'Первый ответ', 'correct': true},
      {'text': 'Второй ответ', 'correct': false},
    ],
    'ticketNumber': i ~/ 20 + 1,
  },
);

Widget _training() =>
    TrainingScreen(questions: _questions(), title: appL10n.examAdditionalTitle);

Future<void> _show(
  WidgetTester tester,
  ProviderContainer container,
  Widget screen, {
  bool dark = false,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(
          brightness: dark ? Brightness.dark : Brightness.light,
          extensions: [dark ? AppThemeColors.dark : AppThemeColors.light],
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.3)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  Future<(ProgressDataSource, ProviderContainer, _RecordingTts)> setup(
    WidgetTester tester, {
    String language = 'ru',
    bool voiceEnabled = false,
    bool premium = true,
    VideoLibraryFixture? videos,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final source = ProgressDataSource();
    await source.init();
    await source.saveAppSettings(
      AppSettings(languageCode: language, voiceEnabled: voiceEnabled),
    );
    updateAppLocale(Locale(language));
    final tts = _RecordingTts();
    final container = ProviderContainer(
      overrides: [
        noAchievementAwards,
        videoLibraryProvider.overrideWithValue(
          videos == null
              ? openVideoFixture
              : ({
                  required category,
                  required premium,
                  required owner,
                  required authorized,
                  required denied,
                }) => videos,
        ),
        progressDataSourceProvider.overrideWithValue(source),
        ttsServiceProvider.overrideWithValue(tts),
        _premiumAccess.overrideWith((ref) => premium),
        isPremiumProvider.overrideWith((ref) => ref.watch(_premiumAccess)),
      ],
    );
    await container.read(appSettingsProvider.notifier).ready;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      container.dispose();
      updateAppLocale(const Locale('ru'));
    });
    return (source, container, tts);
  }

  for (final mode in [
    UsageFeature.tickets,
    UsageFeature.topics,
    UsageFeature.marathon,
    UsageFeature.favorites,
    UsageFeature.mistakes,
  ]) {
    testWidgets('Only published questions get video in ${mode.name}', (
      tester,
    ) async {
      final library = VideoLibraryFixture(false);
      final (_, container, _) = await setup(
        tester,
        premium: false,
        videos: library,
      );
      final marathon = mode == UsageFeature.marathon;
      final questions = marathon
          ? _questions()
          : _questions().take(20).toList();
      questions[13]['id'] = questionId;
      await _show(
        tester,
        container,
        TrainingScreen(
          questions: questions,
          title: 'Билет 9',
          startIndex: 13,
          usageFeature: mode,
          marathonProgress: marathon
              ? MarathonProgress(
                  answers: {for (int i = 0; i < 13; i++) 'q$i': 0},
                  currentQuestionId: questionId,
                )
              : null,
          marathonCategory: mode == UsageFeature.marathon
              ? TicketCategory.ab
              : null,
        ),
      );
      expect(library.calls.single.first, questionId);
      expect(library.calls.single.length, 20);
      expect(library.cache, isNull);
      expect(find.byType(QuestionVideoHintButton), findsOneWidget);
      await tester.drag(
        find.byType(PageView).first,
        Offset(marathon ? 690 : -690, 0),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuestionVideoHintButton), findsNothing);
      expect(library.calls, hasLength(marathon ? 2 : 1));
      await tester.drag(
        find.byType(PageView).first,
        Offset(marathon ? -690 : 690, 0),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuestionVideoHintButton), findsOneWidget);
    });
  }

  testWidgets(
    'Unpublishing removes 9/14 and neither exam screen fetches video',
    (tester) async {
      final library = VideoLibraryFixture(false, published: false);
      final (_, container, _) = await setup(
        tester,
        premium: false,
        videos: library,
      );
      final questions = _questions().take(20).toList();
      questions.first['id'] = questionId;
      await _show(
        tester,
        container,
        TrainingScreen(questions: questions, title: 'Билет 9'),
      );
      expect(library.calls, hasLength(1));
      expect(find.byType(QuestionVideoHintButton), findsNothing);
      library.published = true;
      await _show(
        tester,
        container,
        TrainingScreen(
          key: const ValueKey('exam'),
          questions: questions,
          title: 'Экзамен',
          isExam: true,
        ),
      );
      expect(find.byType(QuestionVideoHintButton), findsNothing);
      await _show(
        tester,
        container,
        ExamReviewScreen(
          questions: questions,
          savedAnswers: List.filled(20, 1),
        ),
      );
      expect(find.byType(QuestionVideoHintButton), findsNothing);
      expect(library.calls, hasLength(1));
    },
  );

  testWidgets(
    'Locked video and the voice badge share the same lime in both themes',
    (tester) async {
      final (_, container, _) = await setup(tester, premium: false);
      final questions = _questions();
      questions.first['id'] = '340eda677b699654d088c6951e2b884c';
      for (final dark in [false, true]) {
        await _show(
          tester,
          container,
          TrainingScreen(questions: questions, title: 'Билет 9'),
          dark: dark,
        );
        final voice = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(QuestionVoiceToggle),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final video = tester.widget<Material>(
          find.descendant(
            of: find.byType(QuestionVideoHintButton),
            matching: find.byType(Material),
          ),
        );
        expect(
          (voice.decoration! as BoxDecoration).color,
          dark ? AppThemeColors.dark.cardBackground : AppThemeColors.dark.gray,
        );
        expect(video.color, AppColors.premiumLime);
        final tags = find.descendant(
          of: find.byType(PremiumBadge),
          matching: find.byType(DecoratedBox),
        );
        expect(tags, findsOneWidget);
        for (final tag in tester.widgetList<DecoratedBox>(tags)) {
          final style = tag.decoration as BoxDecoration;
          expect(style.color, AppColors.premiumLime);
          expect(style.border, isNull);
        }
      }
    },
  );

  testWidgets(
    'Video and AI open contextual Premium, the text hint stays free',
    (tester) async {
      final (_, container, _) = await setup(tester, premium: false);
      final questions = _questions();
      questions.first['id'] = '340eda677b699654d088c6951e2b884c';
      questions.first['comment'] = 'Объяснение к вопросу';
      await _show(
        tester,
        container,
        TrainingScreen(questions: questions, title: 'Билет 9'),
      );
      expect(find.text('PRO'), findsNWidgets(3));
      await tester.tap(find.byTooltip(appL10n.showHint));
      await tester.pumpAndSettle();
      expect(find.byTooltip(appL10n.hideHint), findsOneWidget);
      await tester.tap(find.byTooltip(appL10n.videoHintPremiumRequired));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(PremiumBenefitsScreen), findsOneWidget);
      expect(find.text(appL10n.videoHintPremiumRequired), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('premium-close-benefits')));
      await tester.pumpAndSettle();
      expect(find.byTooltip(appL10n.hideHint), findsOneWidget);
      expect(find.text('PRO'), findsNWidgets(3));
      await tester.tap(find.byTooltip(appL10n.aiTutorPremiumRequired));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(PremiumBenefitsScreen), findsOneWidget);
      expect(find.text(appL10n.aiTutorPremiumRequired), findsOneWidget);
      expect(find.byType(AiExplanationSheet), findsNothing);
      await tester.tap(find.byKey(const ValueKey('premium-close-benefits')));
      await tester.pumpAndSettle();
      expect(find.byTooltip(appL10n.hideHint), findsOneWidget);
    },
  );

  testWidgets('Video silences narration and reveals an unscored hint', (
    tester,
  ) async {
    final saved = VideoPlayerPlatform.instance;
    final decoder = TestDecoder();
    final effects = SoundEffectsService.instance;
    final enabled = effects.isEnabled;
    effects.setEnabled(false);
    VideoPlayerPlatform.instance = decoder;
    addTearDown(() {
      VideoPlayerPlatform.instance = saved;
      effects.setEnabled(enabled);
    });
    final (source, container, tts) = await setup(tester, voiceEnabled: true);
    final questions = _questions();
    questions.first['id'] = questionId;
    questions.first['comment'] = 'Объяснение к вопросу';
    await _show(
      tester,
      container,
      TrainingScreen(questions: questions, title: 'Билет 9'),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tts.questions, [questionId]);
    final before = tts.stops;
    await tester.tap(find.byType(QuestionVideoHintButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    expect(tts.stops, greaterThan(before));
    expect(decoder.plays, [0]);
    decoder.events.single.add(VideoEvent(eventType: VideoEventType.completed));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byTooltip(appL10n.hideHint), findsOneWidget);
    expect(find.text('Объяснение к вопросу'), findsOneWidget);
    expect(tts.questions, [questionId]);
    expect(
      await source.getQuestionProgress(questionId, TicketCategory.ab),
      isNull,
    );
  });

  for (final exam in [false, true]) {
    for (final language in ['ru', 'en', 'kk']) {
      testWidgets(
        'voice toggle playback and narrow header: exam=$exam $language',
        (tester) async {
          tester.view.physicalSize = const Size(320, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final (source, container, tts) = await setup(
            tester,
            language: language,
          );
          await _show(
            tester,
            container,
            exam ? ExamScreen(allQuestions: _questions()) : _training(),
            dark: language == 'en',
          );

          expect(find.byTooltip(appL10n.gameVoiceOff), findsOneWidget);
          expect(find.byIcon(Icons.voice_over_off_rounded), findsOneWidget);
          expect(tts.questions, isEmpty);
          expect(tester.getTopRight(find.byType(QuestionVoiceToggle)).dx, 300);
          expect(tester.getSize(find.byType(QuestionVoiceToggle)).height, 40);
          if (exam) {
            final timer = find
                .ancestor(
                  of: find.byIcon(Icons.timer_outlined),
                  matching: find.byType(Container),
                )
                .first;
            expect(tester.getSize(timer).height, 40);
            final box =
                tester.widget<Container>(timer).decoration! as BoxDecoration;
            expect(box.borderRadius, BorderRadius.circular(12));
          }
          expect(tester.takeException(), isNull);

          await tester.tap(find.byType(QuestionVoiceToggle));
          await tester.pumpAndSettle();
          expect(container.read(appSettingsProvider).voiceEnabled, isTrue);
          expect((await source.loadAppSettings()).voiceEnabled, isTrue);
          expect(find.byTooltip(appL10n.gameVoiceOn), findsOneWidget);
          expect(tts.questions, hasLength(1));

          // Timer rebuilds must not restart the current question.
          await tester.pump(const Duration(seconds: 1));
          expect(tts.questions, hasLength(1));
          tester
              .widget<PageView>(find.byType(PageView))
              .controller!
              .jumpToPage(1);
          await tester.pumpAndSettle();
          expect(tts.questions, hasLength(2));
          expect(tts.questions.first, isNot(tts.questions.last));

          final stopsBefore = tts.stops;
          await tester.tap(find.byType(QuestionVoiceToggle));
          await tester.pumpAndSettle();
          expect(tts.stops, greaterThan(stopsBefore));
          expect(container.read(appSettingsProvider).voiceEnabled, isFalse);
          expect((await source.loadAppSettings()).voiceEnabled, isFalse);
          tester
              .widget<PageView>(find.byType(PageView))
              .controller!
              .jumpToPage(2);
          await tester.pumpAndSettle();
          expect(tts.questions, hasLength(2));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('voice controls stay in questions and persist across sessions', (
    tester,
  ) async {
    final (source, container, tts) = await setup(tester);
    expect(const AppSettings().voiceEnabled, isFalse);
    expect(AppSettings.fromJson({}).voiceEnabled, isFalse);
    await _show(tester, container, const SettingsScreen());
    await tester.scrollUntilVisible(find.text(appL10n.soundEffects), 80);
    expect(find.byType(QuestionVoiceToggle), findsNothing);
    expect(find.text(appL10n.voiceSpeed), findsNothing);
    expect(find.text('Тактильный отклик'), findsNothing);
    expect(find.text('Подтверждать ответ'), findsNothing);

    await _show(tester, container, ExamScreen(allQuestions: _questions()));
    await tester.tap(find.byType(QuestionVoiceToggle));
    await tester.pumpAndSettle();

    await _show(tester, container, _training());
    expect(find.byIcon(Icons.record_voice_over_rounded), findsOneWidget);
    expect(tts.questions, hasLength(2));

    await tester.longPress(find.byType(QuestionVoiceToggle));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice-speed-1.4')));
    await tester.pumpAndSettle();
    expect((await source.loadAppSettings()).voiceSpeed, 1.4);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(QuestionVoiceToggle));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.voice_over_off_rounded), findsOneWidget);
    expect(tts.questions, hasLength(2));
    expect((await source.loadAppSettings()).voiceEnabled, isFalse);

    await tester.tap(find.byType(QuestionVoiceToggle));
    await tester.pumpAndSettle();
    final reloaded = ProviderContainer(
      overrides: [
        noAchievementAwards,
        progressDataSourceProvider.overrideWithValue(source),
      ],
    );
    addTearDown(reloaded.dispose);
    await reloaded.read(appSettingsProvider.notifier).ready;
    expect(reloaded.read(appSettingsProvider).voiceEnabled, isTrue);
    expect(reloaded.read(appSettingsProvider).voiceSpeed, 1.4);
    expect(tester.takeException(), isNull);
  });

  for (final exam in [false, true]) {
    testWidgets(
      'free narration is locked despite saved enabled flag: exam=$exam',
      (tester) async {
        final (_, container, tts) = await setup(
          tester,
          premium: false,
          voiceEnabled: true,
        );
        await _show(
          tester,
          container,
          exam ? ExamScreen(allQuestions: _questions()) : _training(),
        );
        expect(tts.questions, isEmpty);
        expect(find.text('PRO'), findsNWidgets(exam ? 1 : 2));
        expect(find.byIcon(Icons.lock_rounded), findsNothing);
        await tester.tap(find.byType(QuestionVoiceToggle));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(find.byType(PremiumBenefitsScreen), findsOneWidget);
        expect(tts.questions, isEmpty);
        expect(container.read(appSettingsProvider).voiceEnabled, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'revoking Premium stops current and future narration: exam=$exam',
      (tester) async {
        final (_, container, tts) = await setup(tester, voiceEnabled: true);
        await _show(
          tester,
          container,
          exam ? ExamScreen(allQuestions: _questions()) : _training(),
        );
        expect(tts.questions, hasLength(1));
        final stops = tts.stops;
        container.read(_premiumAccess.notifier).state = false;
        await tester.pumpAndSettle();
        expect(tts.stops, greaterThan(stops));
        tester
            .widget<PageView>(find.byType(PageView))
            .controller!
            .jumpToPage(1);
        await tester.pumpAndSettle();
        expect(tts.questions, hasLength(1));
        expect(find.text('PRO'), findsNWidgets(exam ? 1 : 2));
        expect(find.byIcon(Icons.lock_rounded), findsNothing);
      },
    );

    testWidgets(
      'speed changes do not restart narration; locale changes do: exam=$exam',
      (tester) async {
        final (_, container, tts) = await setup(tester, voiceEnabled: true);
        await _show(
          tester,
          container,
          exam ? ExamScreen(allQuestions: _questions()) : _training(),
        );
        expect(tts.questions, hasLength(1));
        await container.read(appSettingsProvider.notifier).setVoiceSpeed(1.5);
        await tester.pumpAndSettle();
        expect(tts.questions, hasLength(1));
        expect(find.text('1.5x'), findsOneWidget);
        await container
            .read(appSettingsProvider.notifier)
            .setLanguageCode('en');
        await tester.pumpAndSettle();
        expect(tts.questions, hasLength(2));
        await container
            .read(appSettingsProvider.notifier)
            .setLanguageCode('kk');
        await tester.pumpAndSettle();
        expect(tts.questions, hasLength(3));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final language in ['ru', 'en', 'kk']) {
    testWidgets('holding opens speed picker without toggling: $language', (
      tester,
    ) async {
      final (source, container, tts) = await setup(tester, language: language);
      await _show(tester, container, _training());
      expect(find.text('1x'), findsOneWidget);
      await tester.longPress(find.byType(QuestionVoiceToggle));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('voice-speed-slider')), findsOneWidget);
      expect(container.read(appSettingsProvider).voiceEnabled, isFalse);
      for (final speed in AppSettings.voiceSpeeds) {
        await tester.tap(find.byKey(ValueKey('voice-speed-$speed')));
        await tester.pumpAndSettle();
        expect(container.read(appSettingsProvider).voiceSpeed, speed);
        expect((await source.loadAppSettings()).voiceSpeed, speed);
      }
      expect(tts.questions, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
