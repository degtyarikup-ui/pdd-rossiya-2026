import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/l10n/gen/serbia_strings.dart';
import 'package:pdd_ui/result_stage.dart';

enum _ResultKind { ticket, exam, game }

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final onest = FontLoader('Onest');
    for (final weight in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
    ]) {
      onest.addFont(rootBundle.load('assets/fonts/Onest-$weight.ttf'));
    }
    await onest.load();
  });

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    for (final kind in _ResultKind.values) {
      testWidgets(
        '${kind.name} result at ${size.width} × ${size.height} and 180% text',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          var actionsTaken = 0;
          var closeCount = 0;
          final primaryLabel = kind == _ResultKind.game
              ? 'Igraj ponovo'
              : 'Zatvori';

          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale.fromSubtags(
                languageCode: 'sr',
                scriptCode: 'Latn',
              ),
              supportedLocales: const [
                Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
              ],
              localizationsDelegates: SerbiaStrings.localizationsDelegates,
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(1.8),
                    padding: const EdgeInsets.only(top: 24, bottom: 18),
                    disableAnimations: true,
                  ),
                  child: Scaffold(
                    body: _buildStage(
                      kind,
                      SerbiaStrings.of(context),
                      onAction: () => actionsTaken++,
                      onClose: () => closeCount++,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final score = switch (kind) {
            _ResultKind.ticket => '38/41',
            _ResultKind.exam => '105/123',
            _ResultKind.game => '12500',
          };
          await tester.ensureVisible(find.text(score));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byTooltip('Zatvori').hitTestable(), findsOneWidget);

          final primary = find.widgetWithText(ResultButton, primaryLabel);
          await tester.ensureVisible(primary);
          await tester.pumpAndSettle();
          expect(primary.hitTestable(), findsOneWidget);
          await tester.tap(primary);
          await tester.pumpAndSettle();
          expect(actionsTaken, 1);
          await tester.tap(find.byTooltip('Zatvori'));
          await tester.pumpAndSettle();
          expect(closeCount, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

ResultStage _buildStage(
  _ResultKind kind,
  SerbiaStrings strings, {
  required VoidCallback onAction,
  required VoidCallback onClose,
}) {
  final isGame = kind == _ResultKind.game;
  final isExam = kind == _ResultKind.exam;
  return ResultStage(
    background: ResultStage.success,
    title: isGame
        ? strings.gameOutOfLives
        : isExam
        ? strings.examPassed
        : strings.practiceResult,
    emblem: const ResultVerdictEmblem(passed: true),
    badge: ResultBadge(
      value: isGame
          ? 12500
          : isExam
          ? 105
          : 38,
      suffix: isGame
          ? ''
          : isExam
          ? '/123'
          : '/41',
      color: Colors.white,
      foreground: ResultStage.success,
      semanticsLabel: isGame
          ? strings.points(12500)
          : isExam
          ? strings.scoreValue(105, 123)
          : strings.questionsDone(38, 41),
      icon: isGame ? Icons.star_rounded : null,
    ),
    caption: isGame
        ? strings.gameNewBest
        : isExam
        ? strings.timeExpired
        : null,
    stats: isGame
        ? [
            ResultStat(strings.correct, '38 / 41'),
            ResultStat(strings.gameCombo, '×11'),
            ResultStat(strings.gameBest, '12000'),
          ]
        : [
            if (isExam) ResultStat(strings.score, '85%'),
            ResultStat(strings.correct, '38'),
            ResultStat(strings.wrong, '2'),
            ResultStat(strings.unanswered, '1'),
          ],
    spinRays: isGame,
    closeTooltip: strings.close,
    onClose: onClose,
    actions: [
      ResultButton(
        label: isGame ? strings.gameReviewMistakes : strings.review,
        icon: Icons.fact_check_outlined,
        primary: false,
        onPressed: onAction,
      ),
      if (isGame) ...[
        Text(
          strings.saveError,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
        ResultButton(label: strings.retry, primary: false, onPressed: onAction),
      ],
      ResultButton(
        label: isGame ? strings.gameReplay : strings.close,
        icon: isGame ? Icons.refresh_rounded : null,
        primary: true,
        onPressed: onAction,
      ),
    ],
  );
}
