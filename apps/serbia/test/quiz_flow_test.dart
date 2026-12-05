import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  Future<SerbiaProgressStore> openApp(
    WidgetTester tester, {
    bool openExam = false,
    bool voice = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final store = SerbiaProgressStore(await SharedPreferences.getInstance());
    await store.saveSettings(
      SerbiaSettings(
        hapticsEnabled: false,
        soundEnabled: false,
        voiceEnabled: voice,
      ),
    );
    final catalog = await SerbiaCatalog.load(bundle: _FixtureCatalog());
    if (openExam) {
      final now = DateTime.now();
      await store.saveSession(
        SerbiaSession(
          questionIds: catalog.questions
              .map((question) => question.id)
              .toList(),
          title: 'Probni ispit',
          kind: 'exam',
          startedAt: now,
          deadline: now.add(const Duration(minutes: 45)),
        ),
      );
    }
    final controller = SerbiaController(
      catalog: catalog,
      store: store,
      progress: await store.load(),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SerbiaApp(loadController: () async => controller));
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final widget = find.text(label).first;
    await tester.ensureVisible(widget);
    await tester.tap(widget);
    await tester.pumpAndSettle();
  }

  testWidgets('confirms several answers and a number during practice', (
    tester,
  ) async {
    final store = await openApp(tester);
    await tapText(tester, 'Testovi');
    await tapText(tester, '№1');
    await tapText(tester, 'Prvi tačan odgovor');
    await tapText(tester, 'Drugi tačan odgovor');
    expect((await store.load()).questions, isEmpty);
    await tapText(tester, 'Potvrdi odgovor');
    expect((await store.load()).questions['multi']?.isCorrect, isTrue);
    await tapText(tester, 'Dalje');
    await tester.enterText(find.byType(TextField), '12,50');
    await tester.pumpAndSettle();
    await tapText(tester, 'Potvrdi odgovor');
    await tapText(tester, 'Završi');
    final progress = await store.load();
    expect(progress.questions['numeric']?.isCorrect, isTrue);
    expect(progress.ticketProgress[1]?.totalAnswered, 2);
    expect(progress.session, isNull);
    expect(find.text('Pregled odgovora'), findsOneWidget);
  });

  testWidgets('keeps exam choices after jumping and scores the last draft', (
    tester,
  ) async {
    final store = await openApp(tester, openExam: true);
    await tapText(tester, 'Nastavi');
    await tapText(tester, 'Prvi tačan odgovor');
    await tapText(tester, 'Drugi tačan odgovor');
    expect((await store.load()).questions, isEmpty);
    expect((await store.load()).session?.answers.first, [0, 2]);

    await tapText(tester, '2');
    await tester.enterText(find.byType(TextField), '12,50');
    await tester.pumpAndSettle();
    final pending = await store.load();
    expect(pending.session?.numericAnswers.last, '12,50');
    await tapText(tester, 'Završi');
    await tapText(tester, 'Završi ispit');

    expect(find.text('Ispit položen'), findsOneWidget);
    expect(find.text('5 / 5 · 100%'), findsOneWidget);
    final progress = await store.load();
    expect(progress.session, isNull);
    expect(progress.exams.single.earnedPoints, 5);
    expect(progress.questions['multi']?.attemptsCount, 1);
    expect(progress.questions['numeric']?.attemptsCount, 1);
  });
  testWidgets('stops speech when changing questions before native completion', (
    tester,
  ) async {
    const channel = MethodChannel('flutter_tts');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final nativeSpeech = Completer<int>();
    final commands = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      commands.add(call.method);
      if (call.method == 'getLanguages') return ['sr-RS'];
      if (call.method == 'speak') return nativeSpeech.future;
      if (call.method == 'stop' &&
          commands.contains('speak') &&
          !nativeSpeech.isCompleted) {
        nativeSpeech.complete(0);
      }
      return 1;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await openApp(tester, voice: true);
    await tapText(tester, 'Testovi');
    await tapText(tester, '№1');
    await tester.tap(find.byTooltip('Pročitaj pitanje'));
    await tester.pumpAndSettle();
    expect(commands, contains('speak'));
    expect(nativeSpeech.isCompleted, isFalse);

    await tapText(tester, '2');
    expect(nativeSpeech.isCompleted, isTrue);
    expect(commands.last, 'stop');
    expect(find.text('Koji broj nedostaje?'), findsOneWidget);
    expect(
      find.text('Srpski glas nije dostupan na ovom uređaju.'),
      findsNothing,
    );
  });
}

class _FixtureCatalog extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final Object data;
    if (key.endsWith('/official_questions.json')) {
      data = [
        {
          'id': 'multi',
          'question': 'Koja dva odgovora su tačna?',
          'points': 3,
          'ticketNumber': 1,
          'topic': ['Pravila'],
          'answers': [
            {'text': 'Prvi tačan odgovor', 'correct': true},
            {'text': 'Netačan odgovor', 'correct': false},
            {'text': 'Drugi tačan odgovor', 'correct': true},
          ],
        },
        {
          'id': 'numeric',
          'question': 'Koji broj nedostaje?',
          'points': 2,
          'ticketNumber': 1,
          'topic': ['Pravila'],
          'numericAnswer': '12.5',
        },
      ];
    } else {
      data = key.endsWith('/pdd_sections.json') ? [] : {};
    }
    return ByteData.sublistView(utf8.encode(jsonEncode(data)));
  }
}
