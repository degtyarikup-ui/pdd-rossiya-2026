import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';
import 'package:pdd_israel/israel_config.dart';

final bank = QuestionBank(
  countryCode: 'il',
  version: 'test',
  sourceName: 'test',
  questions: [
    for (int i = 0; i < 65; i++)
      Question(
        id: 'q$i',
        topicId: 'road',
        correctIndices: const [0],
        translations: {
          'ru': LocalizedQuestionContent(
            text: 'Задание $i',
            answers: const ['Да', 'Нет'],
            explanation: '',
            topic: 'Правила',
            licenseClasses: const ['B'],
          ),
        },
      ),
  ],
);

void main() {
  test('Marathon restores order, progress and per-class mistakes', () {
    final cache = <String, String>{};
    StudyProgress load(String key) => StudyProgress(
      key,
      read: (k) => cache[k],
      write: (k, v) => cache[k] = v,
    );
    final a = load('il.ru.B');
    final run = a.marathon(bank.questions);
    a.answer(run.first, {1}, marathon: true);
    a.toggle(run.first.id);
    final b = load('il.ru.B');
    expect(b.marathon(bank.questions), run);
    expect(b.choices[run.first.id], 1);
    expect(b.favorites, contains(run.first.id));
    expect(b.mistakes, contains(run.first.id));
    b.answer(run.first, {0});
    expect(load('il.ru.B').mistakes, isEmpty);
    expect(load('il.ru.A').mastered, isEmpty);
    expect(load('il.he.B').favorites, isEmpty);
  });
  testWidgets('Two tabs, feed answers, reviews, training sets and marathon', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> tap(String label) async {
      final item = find.text(label).first;
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      PddAppShell(config: israelConfig, bankLoader: () async => bank),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(2));
    await tap('Лента');
    final first = tester.widget<Text>(find.textContaining('Задание')).data!;
    await tester.tap(find.byTooltip('Избранное'));
    await tester.pumpAndSettle();
    await tap('Нет');
    await tester.fling(find.byType(PageView), const Offset(0, -450), 1000);
    await tester.pumpAndSettle();
    expect(find.text(first), findsNothing);
    await tap('Главная');
    await tap('Избранное');
    expect(find.text(first), findsOneWidget);
    await back();
    await tap('Ошибки');
    await tap('Да');
    expect(find.text('Тренировка завершена'), findsOneWidget);
    await back();
    await tap('Билеты');
    await tap('Билет 3');
    expect(find.text('Вопрос 1 / 5'), findsOneWidget);
    await back();
    await back();
    await tap('Темы');
    await tap('Правила');
    expect(find.text('Вопрос 1 / 65'), findsOneWidget);
    await back();
    await back();
    await tap('Марафон');
    await tap('Да');
    await back();
    await tap('Марафон');
    await tap('Продолжить');
    expect(find.text('Вопрос 2 / 65'), findsOneWidget);
  });
}
