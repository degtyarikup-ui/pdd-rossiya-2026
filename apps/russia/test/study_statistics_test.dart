import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/models/app_settings.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/statistics/statistics_screen.dart';
import 'package:pdd_app/presentation/screens/statistics/study_statistics.dart';
import 'package:pdd_app/presentation/screens/training/training_screen.dart';
import 'package:pdd_app/presentation/widgets/question_number_chip.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/achievement_awards.dart';

class _SilentVoice extends Fake implements TtsService {
  @override
  final status = ValueNotifier(NarrationStatus.idle);
  @override
  Future<void> stop() async {}
}

final _bank = List.generate(
  40,
  (i) => List.generate(
    20,
    (j) => Question(
      id: 'q$i-$j',
      ticketNumber: i + 1,
      questionNumber: j + 1,
      question: 'Вопрос $i-$j',
      answers: const [
        Answer(text: 'Первый', isCorrect: true),
        Answer(text: 'Второй', isCorrect: false),
      ],
    ),
  ),
);
final _tickets = [
  for (final (i, questions) in _bank.indexed)
    <String, dynamic>{'number': i + 1, 'questions': questions},
];
final _topics = [
  for (final (i, name) in [
    'Дорожные знаки',
    'Проезд перекрёстков',
    'Остановка и стоянка',
    'Движение по автомагистралям',
    'Скорость движения',
    'Дорожная разметка',
    'Буксировка механических транспортных средств',
    'Сигналы светофора и регулировщика',
  ].indexed)
    <String, dynamic>{'name': name, 'questions': _bank[i]},
];

final _progress = {
  for (final (i, n) in [
    20,
    20,
    20,
    19,
    18,
    20,
    20,
    14,
    10,
    5,
    10,
    7,
    13,
    19,
    20,
    20,
    20,
    19,
    20,
    16,
    13,
    12,
    9,
    14,
    20,
    20,
    19,
    12,
    7,
    10,
    6,
    0,
    3,
    5,
    11,
    12,
    15,
    18,
    20,
    20,
  ].indexed)
    for (var j = 0; j < (n >= 18 ? 20 : n); j++) 'q$i-$j': {'isCorrect': j < n},
  'q27-15': {'isCorrect': false, 'answeredAt': '2026-01-02T11:20:30'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initAppDateFormatting();
    final fonts = FontLoader(AppTheme.fontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/Onest-$weight.ttf'));
    }
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    UsageReporter.setInstanceForTest(UsageReporter(endpoint: ''));
  });
  tearDownAll(() => UsageReporter.setInstanceForTest(null));
  tearDown(() => updateAppLocale(const Locale('ru')));

  test(
    'coverage uses distinct slots, including wrong answers, and sorts by fraction',
    () {
      final list = [
        for (var i = 0; i < 4; i++)
          <String, dynamic>{
            'name': '$i',
            'questions': _bank[i].take(i == 2 ? 2 : 10).toList(),
          },
      ];
      final data = StudyStatistics.fromBank(_tickets, list, {
        'q2-0': {'isCorrect': false, 'attemptsCount': 16},
        'q0-0': {'isCorrect': true, 'answeredAt': 200},
        'q1-0': {'isCorrect': true, 'answeredAt': 400},
        'q1-1': {'isCorrect': false},
      });
      expect(data.topics.map((t) => t.index), [2, 1, 0, 3]);
      expect(data.topics.first.answered, 1);
      expect(data.latestTicketIndex, 1);
      expect(data.passed, 0);
      final demo = StudyStatistics.fromBank(_tickets, _topics, _progress);
      expect(demo.latestTicketIndex, 27);
      expect(demo.passed, 19);
      expect(demo.tickets[27].results[15], isFalse);
      expect(demo.tickets[27].results.last, isNull);
    },
  );

  Future<void> show(
    WidgetTester tester, {
    String locale = 'ru',
    Size size = const Size(390, 844),
    double scale = 1,
    bool dark = false,
    bool chart = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    updateAppLocale(Locale(locale));
    SharedPreferences.setMockInitialValues({
      'app_settings': jsonEncode(
        AppSettings(languageCode: locale, soundEffectsEnabled: false).toJson(),
      ),
      'question_progress_ab': jsonEncode(_progress),
    });
    final source = ProgressDataSource();
    await source.init();
    final today = DateUtils.dateOnly(DateTime.now());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noAchievementAwards,
          ttsServiceProvider.overrideWithValue(_SilentVoice()),
          currentUserProvider.overrideWithValue(null),
          isAuthenticatedProvider.overrideWithValue(false),
          progressDataSourceProvider.overrideWithValue(source),
          ticketsProvider.overrideWith((_) async => _tickets),
          topicsProvider.overrideWith((_) async => _topics),
          if (chart)
            dailyAnswerCountsProvider.overrideWith(
              (_) => {
                for (final (days, n) in [3, 46, 25, 34, 19, 28, 14].indexed)
                  DateUtils.addDaysToDate(today, -days): n,
              },
            ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const RepaintBoundary(
            key: ValueKey('capture'),
            child: StatisticsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('PDD_CAPTURE_STATISTICS')) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('output/statistics/$name.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'scrubbing stays inline and opening a question updates the selected ticket and day',
    (tester) async {
      await show(tester);
      expect(find.text('Билет №28'), findsOneWidget);
      expect(find.text('0 сегодня'), findsOneWidget);
      expect(find.byType(QuestionNumberChip), findsNWidgets(20));
      final rect = tester.getRect(
        find.byKey(const ValueKey('ticket-statistics-plot')),
      );
      final drag = await tester.startGesture(
        rect.centerLeft + const Offset(1, 0),
      );
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.text('Билет №1'), findsOneWidget);
      await drag.moveTo(rect.centerRight + const Offset(6, 0));
      await tester.pump();
      expect(find.text('Билет №40'), findsOneWidget);
      await drag.moveTo(rect.centerLeft + Offset(rect.width * 27.5 / 40, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(find.text('Билет №28'), findsOneWidget);
      await tester.tap(find.byType(QuestionNumberChip).at(15));
      await tester.pumpAndSettle();
      final training = tester.widget<TrainingScreen>(
        find.byType(TrainingScreen),
      );
      expect(training.startIndex, 15);
      expect(training.questions[15]['id'], 'q27-15');
      expect(training.usageFeature, UsageFeature.tickets);
      await tester.tap(find.text('Первый').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('1 сегодня'), findsOneWidget);
      expect(find.text('Билет №28'), findsOneWidget);
      expect(find.text('Верно 13 из 20'), findsOneWidget);
    },
  );

  testWidgets(
    'five topics expand in place and a row goes straight to training',
    (tester) async {
      await show(tester);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(5));
      final expand = find.text('Все 8 тем');
      await tester.ensureVisible(expand);
      await tester.tap(expand);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNWidgets(8));
      final row = find.text('Сигналы светофора и регулировщика');
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(row).dy;
      await tester.tap(row);
      await tester.pumpAndSettle();
      final training = tester.widget<TrainingScreen>(
        find.byType(TrainingScreen),
      );
      expect(training.title, 'Сигналы светофора и регулировщика');
      expect(training.questions.first['id'], 'q7-0');
      expect(training.usageFeature, UsageFeature.topics);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row).dy, closeTo(y, 1));
      await tester.tap(find.text('Свернуть').last);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNWidgets(5));
    },
  );

  for (final (width, height, lang, scale, dark) in [
    (390, 1060, 'ru', 1.0, false),
    (390, 1060, 'ru', 1.0, true),
    (320, 568, 'kk', 2.0, true),
    (568, 320, 'en', 2.0, false),
    (1024, 768, 'ru', 1.0, true),
  ]) {
    testWidgets('statistics $width $height $lang $scale dark=$dark', (
      tester,
    ) async {
      await show(
        tester,
        size: Size(width.toDouble(), height.toDouble()),
        locale: lang,
        scale: scale,
        dark: dark,
        chart: true,
      );
      expect(find.text('3 ${appL10n.statisticsToday}'), findsOneWidget);
      expect(find.text(appL10n.statisticsTicket(28)), findsOneWidget);
      await capture(tester, '$lang-$width-$dark');
      expect(tester.takeException(), isNull);
    });
  }
}
