import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/main.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/ui/controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  TestWidgetsFlutterBinding.ensureInitialized();
  late SerbiaCatalog catalog;

  setUpAll(() async => catalog = await SerbiaCatalog.load());

  Future<SerbiaProgressStore> openLegacySession(
    WidgetTester tester, {
    required List<String> questionIds,
    List<int?> answers = const [],
    int remainingSeconds = 400,
    int index = 0,
    String? trainingTitle,
    Map<String, Object> preferences = const {},
    bool tapTwice = false,
    DateTime Function()? now,
  }) async {
    SharedPreferences.setMockInitialValues({
      ...preferences,
      'unfinished_session': jsonEncode({
        'category': 'ab',
        'questionIds': questionIds,
        'index': index,
        'savedAt': DateTime.utc(2020).millisecondsSinceEpoch,
        if (trainingTitle == null) ...{
          'kind': 'exam',
          'answers': answers,
          'totalSeconds': 2700,
          'remainingSeconds': remainingSeconds,
        } else
          'title': trainingTitle,
      }),
    });
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    final controller = SerbiaController(
      catalog: catalog,
      now: now,
      store: store,
      progress: await store.load(),
    );
    tester.view.physicalSize = const Size(412, 865);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SerbiaApp(loadController: () async => controller));
    await tester.pumpAndSettle();
    final resume = find.text(
      trainingTitle == null ? 'Nastavi' : 'Nastavi učenje',
    );
    if (tapTwice) {
      final hitTarget = find
          .ancestor(of: resume, matching: find.byType(InkWell))
          .first;
      final onTap = tester.widget<InkWell>(hitTarget).onTap!;
      onTap();
      onTap();
    } else {
      await tester.tap(resume);
    }
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('resumes the old paused clock and restores the active question', (
    tester,
  ) async {
    final first = catalog.questions.first;
    final second = catalog.questions[1];
    final store = await openLegacySession(
      tester,
      questionIds: [first.id, second.id],
      answers: [first.correctIndexes.single, null],
      index: 1,
      remainingSeconds: 900,
    );

    expect(find.text('Pitanje 2 od 2'), findsOneWidget);
    expect(find.text(second.question), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^(14:[0-5][0-9]|15:00)$')),
      findsOneWidget,
    );
    final opened = (await store.load()).session!;
    expect(opened.startedAt, isNotNull);
    expect(opened.deadline, opened.startedAt!.add(const Duration(minutes: 45)));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nastavi'));
    await tester.pumpAndSettle();
    expect((await store.load()).session?.deadline, opened.deadline);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('scores an expired legacy session with the saved answer', (
    tester,
  ) async {
    final first = catalog.questions.first;
    final second = catalog.questions[1];
    final store = await openLegacySession(
      tester,
      questionIds: [first.id, second.id],
      answers: [first.correctIndexes.single, null],
      remainingSeconds: 0,
      tapTwice: true,
    );

    expect(find.text('Vreme je isteklo.'), findsOneWidget);
    final saved = await store.load();
    expect(saved.session, isNull);
    expect(saved.questions[first.id]?.isCorrect, isTrue);
    expect(saved.exams, hasLength(1));
    expect(saved.exams.single.earnedPoints, first.points);
    expect(saved.exams.single.maxPoints, first.points + second.points);
    expect(saved.exams.single.correctAnswers, 1);
  });

  for (final zoom in [true, false]) {
    testWidgets(
      'deadline closes the ${zoom ? "image" : "confirmation"} and records only one result',
      (tester) async {
        var now = DateTime(2026, 12, 3, 10);
        final first = catalog.questions.firstWhere((q) => q.imageAsset != null);
        final store = await openLegacySession(
          tester,
          questionIds: [first.id, catalog.questions[1].id],
          answers: [first.correctIndexes.single, null],
          remainingSeconds: 30,
          now: () => now,
        );
        await tester.tap(
          zoom
              ? find.bySemanticsLabel('Uvećaj sliku')
              : find.byTooltip('Završi ispit'),
        );
        await tester.pumpAndSettle();
        expect(
          zoom ? find.byType(InteractiveViewer) : find.byType(AlertDialog),
          findsOneWidget,
        );
        now = now.add(const Duration(seconds: 31));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Vreme je isteklo.'), findsOneWidget);
        final saved = await store.load();
        expect(saved.exams, hasLength(1));
        expect(saved.exams.single.earnedPoints, first.points);
        expect(saved.session, isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Probni ispit'), findsOneWidget);
      },
    );
  }

  for (final (label, duplicate) in [('missing', false), ('duplicate', true)]) {
    testWidgets('does not grade a legacy exam with a $label question', (
      tester,
    ) async {
      final first = catalog.questions.first;
      final ids = [first.id, duplicate ? first.id : 'missing-legacy-question'];
      final store = await openLegacySession(
        tester,
        questionIds: ids,
        answers: [first.correctIndexes.single, null],
      );

      expect(
        find.text('Ovu sesiju više nije moguće nastaviti.'),
        findsOneWidget,
      );
      final saved = await store.load();
      expect(saved.exams, isEmpty);
      expect(saved.session?.questionIds, ids);
    });
  }

  testWidgets(
    'completes a restored legacy ticket while retaining older question progress',
    (tester) async {
      final ticket = catalog.tickets.first;
      final first = ticket.questions.first;
      final last = ticket.questions.last;
      final store = await openLegacySession(
        tester,
        questionIds: [for (final question in ticket.questions) question.id],
        index: ticket.questions.length - 1,
        trainingTitle: 'test ${ticket.number}',
        preferences: {
          'question_progress_ab': jsonEncode({
            first.id: {
              'isCorrect': true,
              'selectedAnswerIndex': first.correctIndexes.single,
              'attemptsCount': 1,
              'correctAttempts': 1,
            },
          }),
        },
      );

      final correctChoice = find.text(
        last.answers[last.correctIndexes.single].text,
      );
      await tester.ensureVisible(correctChoice);
      await tester.tap(correctChoice);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Završi'));
      await tester.pumpAndSettle();

      final saved = await store.load();
      expect(saved.exams, isEmpty);
      expect(saved.session, isNull);
      expect(saved.questions[first.id]?.attemptsCount, 1);
      expect(saved.questions[last.id]?.attemptsCount, 1);
      expect(saved.ticketProgress[ticket.number]?.correctAnswers, 1);
      expect(saved.ticketProgress[ticket.number]?.totalAnswered, 1);
    },
  );
}
