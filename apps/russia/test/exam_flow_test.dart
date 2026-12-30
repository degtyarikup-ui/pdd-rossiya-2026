import 'package:flutter/foundation.dart';
import 'helpers/achievement_awards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/data/services/review_prompt_service.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/models/app_settings.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/exam/exam_review_screen.dart';
import 'package:pdd_app/presentation/screens/exam/exam_screen.dart';
import 'package:pdd_app/presentation/widgets/result_stage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Немая озвучка, чтобы тесты не запускали платформенный аудиоплеер.
class _SilentTts implements TtsService {
  @override
  ValueListenable<NarrationStatus> get status =>
      ValueNotifier(NarrationStatus.idle);

  @override
  Future<void> setAppActive(bool active) async {}

  @override
  Future<void> configure({
    required bool enabled,
    required double speed,
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<Duration?> remainingPlaybackDuration() async => null;

  @override
  Future<void> speakQuestion({
    String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) async {}

  @override
  Future<Duration?> speakOrPlayFeedItem({
    required String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) async {
    return null;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> updateLanguage(String lang) async {}

  @override
  Future<void> dispose() async {}
}

/// Вопросы с фиксированными текстами ответов: «Верный ответ» всегда первый.
List<Map<String, dynamic>> buildQuestions(int n) {
  return List.generate(n, (i) {
    return <String, dynamic>{
      'id': 'q$i',
      'question': 'Тестовый вопрос №${i + 1}',
      'answers': [
        {'text': 'Верный ответ', 'correct': true},
        {'text': 'Неверный ответ', 'correct': false},
      ],
      'comment': '',
      'pddPoints': <String>[],
      'image': null,
      'topic': <String>[],
      'ticketNumber': 1,
    };
  });
}

Future<ProgressDataSource> pumpExam(
  WidgetTester tester, {
  ExamRules? rules,
  List<Map<String, dynamic>>? questions,
  Map<String, dynamic>? resume,
  ReviewPromptService? review,
}) async {
  SharedPreferences.setMockInitialValues({});
  final dataSource = ProgressDataSource();
  await dataSource.init();
  await dataSource.saveAppSettings(const AppSettings(languageCode: 'ru'));
  updateAppLocale(const Locale('ru'));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        noAchievementAwards,
        progressDataSourceProvider.overrideWithValue(dataSource),
        ttsServiceProvider.overrideWithValue(_SilentTts()),
        if (review != null)
          reviewPromptServiceProvider.overrideWithValue(review),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExamScreen(
          allQuestions: questions ?? buildQuestions(60),
          rules: rules,
          resume: resume,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return dataSource;
}

/// Отвечает на текущий вопрос (верно или неверно) и ждёт все анимации.
Future<void> answerCurrent(WidgetTester tester, {required bool correct}) async {
  final label = correct ? 'Верный ответ' : 'Неверный ответ';
  await tester.tap(find.text(label).hitTestable(), warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Тап по ячейке полосы номеров (номер вопроса, 1-based).
/// Не использовать для 1 и 2 — коллизия с кружками вариантов ответа.
Future<void> tapStripCell(WidgetTester tester, int number) async {
  await tester.tap(find.text('$number').hitTestable(), warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final passed in [true, false]) {
    testWidgets(
      'exam requests review once at its natural end, passed=$passed',
      (tester) async {
        var requests = 0;
        final review = ReviewPromptService.forTesting(
          platform: TargetPlatform.iOS,
          isAvailable: () async => true,
          requestReview: () async {
            requests++;
          },
        );
        await pumpExam(tester, review: review);
        await answerCurrent(tester, correct: passed);
        expect(requests, 0);
        if (passed) {
          for (var i = 1; i < 20; i++) {
            await answerCurrent(tester, correct: true);
          }
        } else {
          // Two wrong answers in the same thematic block end an exam early.
          await answerCurrent(tester, correct: false);
        }
        expect(requests, 1);
        expect(
          find.text(passed ? 'Экзамен сдан!' : 'Экзамен не сдан'),
          findsOneWidget,
        );
        await tester.pump();
        expect(requests, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('время вышло: итог провала объясняет причину', (tester) async {
    await pumpExam(
      tester,
      rules: const ExamRules(
        mainCount: 20,
        totalSeconds: 3,
        maxMistakes: 2,
        additionalPerMistake: 5,
        additionalSecondsPerBlock: 5 * 60,
        blockSize: 5,
        maxMistakesPerBlock: 2,
      ),
    );
    await answerCurrent(tester, correct: true);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();

    expect(find.text('Экзамен не сдан'), findsOneWidget);
    expect(find.text(appL10n.examResultTimeout), findsOneWidget);
  });

  testWidgets('без ошибок: экзамен завершается сдачей после 20 ответов', (
    tester,
  ) async {
    await pumpExam(tester);

    for (var i = 0; i < 20; i++) {
      await answerCurrent(tester, correct: true);
    }

    expect(find.text('Экзамен сдан!'), findsOneWidget);
    expect(
      tester.widget<ResultStage>(find.byType(ResultStage)).background,
      ResultStage.success,
    );
  });

  testWidgets(
    '1 ошибка: +5 доп. вопросов, время продлено, сдача при верных доп.',
    (tester) async {
      await pumpExam(tester);

      await answerCurrent(tester, correct: false);
      for (var i = 1; i < 20; i++) {
        await answerCurrent(tester, correct: true);
      }

      // Перешли в доп. фазу: заголовок и нумерация доп. вопросов.
      expect(find.text('Дополнительные вопросы'), findsOneWidget);
      expect(find.text('Доп. вопрос 1 из 5'), findsOneWidget);

      // Таймер продлён на 5 минут: осталось больше 20:00.
      final timerText = tester
          .widgetList<Text>(find.textContaining(':'))
          .map((t) => t.data ?? '')
          .firstWhere((s) => RegExp(r'^\d{2}:\d{2}$').hasMatch(s));
      final minutes = int.parse(timerText.split(':').first);
      expect(minutes, greaterThanOrEqualTo(20));

      for (var i = 0; i < 5; i++) {
        await answerCurrent(tester, correct: true);
      }

      expect(find.text('Экзамен сдан!'), findsOneWidget);
    },
  );

  testWidgets(
    '2 ошибки в РАЗНЫХ блоках: +10 доп. вопросов и сдача при верных доп.',
    (tester) async {
      await pumpExam(tester);

      // Ошибки в вопросах 1 и 6 — это блоки 0 (вопросы 1-5) и 1 (6-10).
      // В одном блоке две ошибки валят экзамен сразу (см. отдельный тест).
      await answerCurrent(tester, correct: false);
      for (var i = 1; i < 5; i++) {
        await answerCurrent(tester, correct: true);
      }
      await answerCurrent(tester, correct: false);
      for (var i = 6; i < 20; i++) {
        await answerCurrent(tester, correct: true);
      }

      expect(find.text('Дополнительные вопросы'), findsOneWidget);
      expect(find.text('Доп. вопрос 1 из 10'), findsOneWidget);

      for (var i = 0; i < 10; i++) {
        await answerCurrent(tester, correct: true);
      }

      expect(find.text('Экзамен сдан!'), findsOneWidget);
      final result = tester.widget<ResultStage>(find.byType(ResultStage));
      expect(
        result.stats
            .singleWhere((s) => s.label == appL10n.examAdditionalBlock)
            .value,
        '10/10',
      );
    },
  );

  testWidgets(
    'ответы не по порядку: пропуск вопроса не блокирует переход к доп. фазе',
    (tester) async {
      await pumpExam(tester);

      // Отвечаем на вопросы 1-4.
      for (var i = 0; i < 4; i++) {
        await answerCurrent(tester, correct: true);
      }

      // Пропускаем вопрос 5: уходим на вопрос 6 через полосу номеров.
      await tapStripCell(tester, 6);
      expect(find.text('Вопрос 6 из 20'), findsOneWidget);

      // Отвечаем на 6..20. Ошибки — на 6-м и 11-м вопросе: это РАЗНЫЕ блоки
      // (1 и 2), иначе сработало бы правило «две ошибки в одном блоке — провал».
      await answerCurrent(tester, correct: false);
      for (var i = 6; i < 10; i++) {
        await answerCurrent(tester, correct: true);
      }
      await answerCurrent(tester, correct: false);
      for (var i = 11; i < 20; i++) {
        await answerCurrent(tester, correct: true);
      }

      // Автопереход по кругу должен вернуть на пропущенный вопрос 5.
      expect(find.text('Вопрос 5 из 20'), findsOneWidget);

      // Последний ответ даём НЕ на последней странице — раньше здесь был тупик.
      await answerCurrent(tester, correct: true);

      expect(find.text('Дополнительные вопросы'), findsOneWidget);
      expect(find.text('Доп. вопрос 1 из 10'), findsOneWidget);
    },
  );

  testWidgets(
    'доп. фаза: ответы не по порядку не блокируют завершение экзамена',
    (tester) async {
      await pumpExam(tester);

      // 1 ошибка → +5 доп. вопросов (индексы 21..25).
      await answerCurrent(tester, correct: false);
      for (var i = 1; i < 20; i++) {
        await answerCurrent(tester, correct: true);
      }
      expect(find.text('Доп. вопрос 1 из 5'), findsOneWidget);

      // Пропускаем первый доп. вопрос (21): уходим на 22-й.
      await tapStripCell(tester, 22);
      expect(find.text('Доп. вопрос 2 из 5'), findsOneWidget);

      // Отвечаем 22..25, автопереход по кругу вернёт на 21-й.
      for (var i = 0; i < 4; i++) {
        await answerCurrent(tester, correct: true);
      }
      expect(find.text('Доп. вопрос 1 из 5'), findsOneWidget);

      // Последний ответ не на последней странице — раньше тупик, теперь финиш.
      await answerCurrent(tester, correct: true);

      expect(find.text('Экзамен сдан!'), findsOneWidget);
    },
  );

  testWidgets('3 ошибки в РАЗНЫХ блоках: экзамен сразу завершается провалом', (
    tester,
  ) async {
    await pumpExam(tester);

    // Ошибки в вопросах 1, 6 и 11 — по одной в блоках 0, 1 и 2. Блочное
    // правило не срабатывает, валит общий лимит «не больше двух ошибок».
    await answerCurrent(tester, correct: false);
    for (var i = 1; i < 5; i++) {
      await answerCurrent(tester, correct: true);
    }
    await answerCurrent(tester, correct: false);
    for (var i = 6; i < 10; i++) {
      await answerCurrent(tester, correct: true);
    }
    await answerCurrent(tester, correct: false);

    expect(find.text('Экзамен не сдан'), findsOneWidget);
    expect(
      tester.widget<ResultStage>(find.byType(ResultStage)).background,
      ResultStage.failure,
    );
    expect(find.text(appL10n.examFailedLimit(2)), findsOneWidget);
    final stats = tester.widget<ResultStage>(find.byType(ResultStage)).stats;
    expect(
      stats.singleWhere((stat) => stat.label == appL10n.wrongAnswers).value,
      '3',
    );
    expect(
      stats
          .singleWhere((stat) => stat.label == appL10n.statisticsUnanswered)
          .value,
      '9',
    );
  });

  // --- Блочное правило ГИБДД -------------------------------------------
  // Билет из 20 вопросов делится на 4 тематических блока по 5 вопросов
  // (по позиции: 1-5, 6-10, 11-15, 16-20). Две ошибки допускаются ТОЛЬКО
  // в разных блоках; две ошибки внутри одного блока — провал немедленно,
  // хотя суммарно ошибок всего две и общий лимит ещё не превышен.

  testWidgets('две ошибки в ОДНОМ блоке: провал сразу, хотя ошибок всего две', (
    tester,
  ) async {
    await pumpExam(tester);

    // Вопросы 1 и 2 — оба в первом блоке.
    await answerCurrent(tester, correct: false);
    await answerCurrent(tester, correct: false);

    expect(find.text('Экзамен не сдан'), findsOneWidget);
    expect(find.text(appL10n.examFailedByBlock(2)), findsOneWidget);
    expect(find.text(appL10n.statisticsUnanswered), findsOneWidget);
  });

  testWidgets(
    'две ошибки на границе блоков (5-й и 6-й вопрос) — это РАЗНЫЕ блоки',
    (tester) async {
      await pumpExam(tester);

      // Граничный случай: вопрос 5 — конец первого блока, вопрос 6 — начало
      // второго. Экзамен продолжается и уходит в доп. фазу.
      for (var i = 0; i < 4; i++) {
        await answerCurrent(tester, correct: true);
      }
      await answerCurrent(tester, correct: false);
      await answerCurrent(tester, correct: false);
      for (var i = 6; i < 20; i++) {
        await answerCurrent(tester, correct: true);
      }

      expect(find.text('Дополнительные вопросы'), findsOneWidget);
      expect(find.text('Доп. вопрос 1 из 10'), findsOneWidget);
    },
  );

  testWidgets('ошибка в доп. вопросе: экзамен сразу завершается провалом', (
    tester,
  ) async {
    await pumpExam(tester);

    await answerCurrent(tester, correct: false);
    for (var i = 1; i < 20; i++) {
      await answerCurrent(tester, correct: true);
    }
    expect(find.text('Дополнительные вопросы'), findsOneWidget);

    await answerCurrent(tester, correct: false);

    expect(find.text('Экзамен не сдан'), findsOneWidget);
    final result = tester.widget<ResultStage>(find.byType(ResultStage));
    expect(result.caption, appL10n.examFailedAdditional);
    expect(
      result.stats
          .singleWhere((s) => s.label == appL10n.examAdditionalBlock)
          .value,
      '0/5',
    );
  });

  testWidgets('timeout before answering any additional question reports 0/5', (
    tester,
  ) async {
    await pumpExam(
      tester,
      resume: {
        'questions': buildQuestions(25),
        'answers': [
          1,
          ...List<int>.filled(19, 0),
          ...List<int?>.filled(5, null),
        ],
        'index': 20,
        'additionalPhase': true,
        'additionalQuestionsCount': 5,
        'initialWrongCount': 1,
        'remainingSeconds': 2,
      },
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    final result = tester.widget<ResultStage>(find.byType(ResultStage));
    expect(result.caption, appL10n.examResultTimeout);
    expect(
      result.stats
          .singleWhere((s) => s.label == appL10n.examAdditionalBlock)
          .value,
      '0/5',
    );
  });

  testWidgets('крестик: выходим без результата, не объявляя провал', (
    tester,
  ) async {
    await pumpExam(tester);

    await answerCurrent(tester, correct: true);

    await tester.tap(find.byIcon(Icons.close_rounded).hitTestable());
    await tester.pumpAndSettle();

    // Ни диалога, ни итогов: человек отвлёкся, а не провалил экзамен.
    // Недорешённый билет ждёт его на главной кнопкой «Продолжить».
    expect(find.text('Прервать экзамен?'), findsNothing);
    expect(find.text('Экзамен не сдан'), findsNothing);
    expect(find.byType(ExamScreen), findsNothing);
  });

  testWidgets('крестик без единого ответа: так же молча выходим', (
    tester,
  ) async {
    await pumpExam(tester);

    await tester.tap(find.byIcon(Icons.close_rounded).hitTestable());
    await tester.pumpAndSettle();

    expect(find.byType(ExamScreen), findsNothing);
  });

  testWidgets('системный «назад» выходит так же, как крестик', (tester) async {
    await pumpExam(tester);

    await answerCurrent(tester, correct: true);

    // Эмуляция системной кнопки/жеста «назад».
    final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
    await widgetsAppState.didPopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(ExamScreen), findsNothing);
    expect(find.text('Экзамен не сдан'), findsNothing);
  });

  // --- Прерванный экзамен ------------------------------------------------
  // Выход с экзамена больше не подводит итог: билет сохраняется целиком и
  // ждёт на главном экране. Иначе отвлёкшийся человек получал «не сдан».

  testWidgets('выход сохраняет экзамен: ответы, позиция и остаток времени', (
    tester,
  ) async {
    final data = await pumpExam(tester);

    await answerCurrent(tester, correct: true);
    await answerCurrent(tester, correct: false);

    await tester.tap(find.byIcon(Icons.close_rounded).hitTestable());
    await tester.pumpAndSettle();

    final saved = data.loadUnfinishedSession(TicketCategory.ab);
    expect(saved, isNotNull, reason: 'иначе продолжать будет нечего');
    expect(saved!['kind'], 'exam');
    expect((saved['questionIds'] as List).length, 20);
    expect((saved['answers'] as List).take(2).toList(), [0, 1]);
    expect(saved['index'], 2);
    // Остаток времени сохраняется: иначе выход обнулял бы таймер, и экзамен
    // можно было бы растянуть на сколько угодно.
    expect(saved['remainingSeconds'], lessThan(20 * 60));
    expect(saved['remainingSeconds'], greaterThan(0));
  });

  testWidgets('возврат восстанавливает ответы и позицию, а не начинает заново', (
    tester,
  ) async {
    final questions = buildQuestions(20);
    await pumpExam(
      tester,
      questions: questions,
      resume: {
        'questions': questions,
        'answers': <int?>[0, 1, ...List<int?>.filled(18, null)],
        'index': 2,
        'remainingSeconds': 600,
        'totalSeconds': 20 * 60,
        'additionalPhase': false,
        'additionalQuestionsCount': 0,
        'initialWrongCount': 0,
      },
    );

    // Продолжаем с третьего вопроса, а не с первого.
    expect(find.text('Вопрос 3 из 20'), findsOneWidget);
    // Таймер продолжает прежний отсчёт, а не стартует с 20:00.
    expect(find.text('10:00'), findsOneWidget);

    // Прежние ответы учтены: одна ошибка уже есть, добьём до провала по блоку.
    await answerCurrent(tester, correct: false);
    expect(find.text('Экзамен не сдан'), findsOneWidget);
  });

  testWidgets('битая запись игнорируется: экзамен начинается заново', (
    tester,
  ) async {
    final questions = buildQuestions(20);
    await pumpExam(
      tester,
      questions: questions,
      resume: {
        'questions': questions,
        // Ответов меньше, чем вопросов: позиции разъехались, и «ответ на
        // вопрос 5» на деле относился бы к другому вопросу. Лучше начать
        // заново, чем показать человеку чужие ответы как его собственные.
        'answers': <int?>[0, 1],
        'index': 2,
        'remainingSeconds': 600,
        'totalSeconds': 20 * 60,
        'additionalPhase': false,
        'additionalQuestionsCount': 0,
        'initialWrongCount': 0,
      },
    );

    expect(find.text('Вопрос 1 из 20'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
  });

  testWidgets('доведённый до результата экзамен из «продолжить» исчезает', (
    tester,
  ) async {
    final data = await pumpExam(tester);

    for (var i = 0; i < 20; i++) {
      await answerCurrent(tester, correct: true);
    }
    expect(find.text('Экзамен сдан!'), findsOneWidget);

    expect(
      data.loadUnfinishedSession(TicketCategory.ab),
      isNull,
      reason: 'предлагать продолжить сданный экзамен бессмысленно',
    );
  });

  testWidgets(
    'при досрочном провале «Мои ошибки» показывают только неверные ответы',
    (tester) async {
      await pumpExam(tester);

      // Первый вопрос отвечен верно, следующие два в том же блоке — неверно:
      // экзамен сразу завершается провалом, вопросы 4..20 не отвечены.
      await answerCurrent(tester, correct: true);
      await answerCurrent(tester, correct: false);
      await answerCurrent(tester, correct: false);
      expect(find.text('Экзамен не сдан'), findsOneWidget);

      await tester.tap(find.text('Мои ошибки'));
      await tester.pumpAndSettle();

      expect(find.byType(ExamReviewScreen), findsOneWidget);
      expect(find.text('Вопрос 1 из 2'), findsOneWidget);
      expect(find.text('Вы не ответили на этот вопрос'), findsNothing);
      expect(find.text('Следующий'), findsOneWidget);

      await tester.tap(find.text('Следующий'));
      await tester.pumpAndSettle();

      expect(find.text('Вопрос 2 из 2'), findsOneWidget);
      expect(find.text('Закрыть'), findsOneWidget);
      expect(find.text('Вы не ответили на этот вопрос'), findsNothing);
    },
  );

  testWidgets('экзамен без ошибок не показывает кнопку «Мои ошибки»', (
    tester,
  ) async {
    await pumpExam(tester);

    for (var i = 0; i < 20; i++) {
      await answerCurrent(tester, correct: true);
    }
    expect(find.text('Экзамен сдан!'), findsOneWidget);
    expect(find.text('Мои ошибки'), findsNothing);
  });

  testWidgets(
    'разбор экзамена без ошибок и ответов показывает пустое состояние',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final dataSource = ProgressDataSource();
      await dataSource.init();
      updateAppLocale(const Locale('ru'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            noAchievementAwards,
            progressDataSourceProvider.overrideWithValue(dataSource),
          ],
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ExamReviewScreen(
              questions: buildQuestions(3),
              savedAnswers: const [0, null, null],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Нет вопросов для разбора'), findsOneWidget);
    },
  );
}
