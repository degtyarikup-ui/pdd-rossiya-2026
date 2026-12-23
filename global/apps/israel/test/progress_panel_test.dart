import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/progress_panel_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      AppTheme.fontFamily,
    )..addFont(rootBundle.load('assets/fonts/Onest-Regular.ttf'))).load();
  });
  setUp(() => updateAppLocale(const Locale('en')));
  Future<void> pump(
    WidgetTester tester, {
    int correct = 918,
    int total = 1275,
    bool dark = false,
    VoidCallback? onTap,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: Scaffold(
          body: SizedBox(
            width: 350,
            child: ProgressPanelCard(
              stats: {
                'correctAnswers': correct,
                'totalQuestions': total,
                'answeredQuestions': 930,
                'wrongQuestions': 12,
                'passedTickets': 19,
                'totalTickets': 43,
              },
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  final card = find.byType(ProgressPanelCard);
  final rail = find.byType(LinearProgressIndicator);

  testWidgets('compact panel contains only the correct count and percentage', (
    tester,
  ) async {
    await pump(tester);
    expect(tester.getSize(card), const Size(350, 60));
    expect(tester.getSize(rail), const Size(318, 6));
    expect(find.text(appL10n.statisticsCorrectOf(918, 1275)), findsOneWidget);
    expect(find.text('72%'), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(Text)),
      findsNWidgets(2),
    );
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.local_fire_department_rounded), findsNothing);
  });

  for (final (correct, percent) in [
    (0, 0),
    (574, 45),
    (1274, 99),
    (1275, 100),
  ]) {
    testWidgets('progress $correct/1275 is $percent% in both themes', (
      tester,
    ) async {
      for (final dark in [false, true]) {
        await pump(tester, correct: correct, dark: dark);
        await tester.pumpAndSettle();
        final colors = AppColors.of(tester.element(card));
        final bar = tester.widget<LinearProgressIndicator>(rail);
        expect(find.text('$percent%'), findsOneWidget);
        expect(bar.value, percent / 100);
        expect(bar.color, correct == 1275 ? colors.green : colors.accent);
      }
    });
  }

  testWidgets('no bank does not claim completion or show a zero denominator', (
    tester,
  ) async {
    await pump(tester, correct: 0, total: 0);
    expect(find.text(appL10n.studyStatistics), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(rail).value, 0);
    expect(find.textContaining('%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the entire card is one accessible statistics button', (
    tester,
  ) async {
    var taps = 0;
    await pump(tester, onTap: () => taps++);
    expect(
      tester.getSemantics(card),
      matchesSemantics(
        label: appL10n.studyStatistics,
        value: '${appL10n.statisticsCorrectOf(918, 1275)}, 72%',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text(appL10n.statisticsCorrectOf(918, 1275)));
    await tester.tap(rail);
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(taps, 3);
  });
}
