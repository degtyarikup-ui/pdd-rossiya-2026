import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';
import 'package:pdd_israel/israel_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final hasBank = File(israelConfig.bankAssetPath).existsSync();

  testWidgets('RU default, source and Hebrew RTL', (tester) async {
    // A fresh checkout has no generated assets. Only tests may use the sample.
    final bank = await tester.runAsync(
      () => QuestionBank.loadFromAsset(
        hasBank
            ? israelConfig.bankAssetPath
            : 'assets/content/sample_bank.json',
      ),
    );
    await tester.pumpWidget(
      PddAppShell(
        config: israelConfig,
        bankLoader: () async => reviewedIsraelBank(bank!),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Теория ПДД Израиль'), findsOneWidget);
    expect(
      find.textContaining('https://data.gov.il/dataset/tqru'),
      findsOneWidget,
    );
    if (hasBank) {
      expect(find.text('Экзамен'), findsOneWidget);
      expect(find.textContaining('1274'), findsOneWidget);
    }
    await tester.tap(find.text('עברית'));
    await tester.pumpAndSettle();
    final title = find.textContaining('תיאוריה ישראל');
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
    if (hasBank) {
      expect(find.textContaining('1270'), findsOneWidget);
      await tester.tap(find.text('D'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1316'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1326'), findsOneWidget);
      await tester.tap(find.text('Mock Exam'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 / 30'), findsOneWidget);
    }
  });

  test(
    'Offline bank covers all classes, language variants and images',
    () async {
      final bank = await QuestionBank.loadFromAsset(israelConfig.bankAssetPath);
      expect(bank.questions.length, 1803);
      for (final lang in israelConfig.languages) {
        for (final code in israelConfig.licenseClasses) {
          final filtered = bank.forLicenseClass(lang.code, code);
          expect(filtered.groupByTopic(), hasLength(4));
          expect(filtered.sampleForExam(30), hasLength(30));
          expect(
            filtered.questions.every(
              (q) => q.translations.containsKey(lang.code),
            ),
            isTrue,
          );
        }
      }
      final paths = bank.questions
          .map((q) => q.imageAsset)
          .whereType<String>()
          .toSet();
      expect(paths, hasLength(444));
      for (final path in paths) {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          Uint8List.sublistView(bytes),
        );
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThan(1), reason: path);
        frame.image.dispose();
        codec.dispose();
      }
    },
    skip: !hasBank,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
