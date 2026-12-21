import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/statistics/daily_answers_card.dart';

final _today = DateTime(2027, 1, 2, 23);
final _plot = find.byKey(const ValueKey('daily-answers-plot'));

DateTime _ago(int n) => DateTime(2027, 1, 2 - n);

Future<void> _show(
  WidgetTester tester,
  Map<DateTime, int> counts, {
  DateTime? today,
  double width = 350,
  double? height,
  double scale = 1,
  bool dark = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            height: height,
            child: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SingleChildScrollView(
                child: DailyAnswersCard(counts: counts, today: today ?? _today),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initAppDateFormatting);
  tearDown(() => updateAppLocale(const Locale('ru')));

  testWidgets(
    '7/30 days use local calendar boundaries and keep the selected day',
    (tester) async {
      final counts = {
        for (final (i, n) in [3, 46, 25, 34, 19, 28, 14].indexed) _ago(i): n,
        _ago(7): 100,
        _ago(29): 31,
        _ago(30): 999,
        _ago(-1): 1000,
      };
      await _show(tester, counts);
      expect(find.text('3 сегодня'), findsOneWidget);
      expect(find.textContaining(RegExp(r'За 7 дней\s+169')), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
      await tester.tap(find.text('Пт'));
      await tester.pump();
      expect(find.text('46 вчера'), findsOneWidget);
      await tester.tap(find.text('30 дн.'));
      await tester.pumpAndSettle();
      expect(find.text('46 вчера'), findsOneWidget);
      expect(find.textContaining(RegExp(r'За 30 дней\s+300')), findsOneWidget);
      await tester.tap(find.text('04.12'));
      await tester.pump();
      expect(find.text('31 4 декабря'), findsOneWidget);
      await tester.tap(find.text('7 дн.'));
      await tester.pumpAndSettle();
      expect(find.text('14 27 декабря'), findsOneWidget);
    },
  );

  testWidgets('unknown days stay blank, recorded zero and today have a point', (
    tester,
  ) async {
    await _show(tester, {});
    expect(find.text('0 сегодня'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    final hold = await tester.startGesture(tester.getCenter(find.text('Пт')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('— вчера'), findsOneWidget);
    await hold.up();
    await _show(tester, {_ago(1): 0});
    expect(find.text('0 вчера'), findsOneWidget);
    await _show(tester, {_ago(1): 0, _ago(0): 1});
    expect(find.text('1 сегодня'), findsOneWidget);
  });

  testWidgets('mouse focus enables day selection with arrows, Home and End', (
    tester,
  ) async {
    await _show(tester, {_ago(0): 4, _ago(1): 3, _ago(6): 1});
    await tester.tapAt(
      tester.getRect(_plot).centerRight - const Offset(1, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text('3 вчера'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(find.text('1 27 декабря'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(find.text('4 сегодня'), findsOneWidget);
  });

  testWidgets(
    'vertical drag over the plot scrolls the page without selecting a day',
    (tester) async {
      await _show(tester, {_ago(0): 3}, height: 210);
      final y = tester.getTopLeft(_plot).dy;
      await tester.dragFrom(
        tester.getTopLeft(_plot) + const Offset(24, 20),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_plot).dy, lessThan(y));
      expect(find.text('3 сегодня'), findsOneWidget);
    },
  );

  testWidgets(
    'drag selects by position, returning from practice and midnight select today',
    (tester) async {
      final counts = {for (var i = 0; i < 30; i++) _ago(i): i + 1};
      await _show(tester, counts);
      await tester.tap(find.text('30 дн.'));
      await tester.pumpAndSettle();
      final bounds = tester.getRect(_plot);
      final drag = await tester.startGesture(
        bounds.centerRight - const Offset(1, 0),
      );
      await drag.moveTo(bounds.centerLeft - const Offset(20, 0));
      await tester.pump();
      expect(find.text('30 4 декабря'), findsOneWidget);
      await drag.moveTo(bounds.centerRight - Offset(bounds.width * .055, 0));
      await drag.up();
      await tester.pump();
      expect(find.text('2 вчера'), findsOneWidget);
      await _show(tester, {...counts, _ago(0): 2});
      expect(find.text('2 сегодня'), findsOneWidget);
      expect(find.textContaining('За 30 дней'), findsOneWidget);
      await tester.tapAt(bounds.centerLeft + const Offset(1, 0));
      await tester.pump();
      await _show(tester, counts, today: _ago(-1));
      expect(find.text('0 сегодня'), findsOneWidget);
    },
  );

  testWidgets('narrow dark chart supports all app languages and large text', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      updateAppLocale(locale);
      await _show(
        tester,
        {_ago(0): 12345, _ago(5): 987},
        width: 272,
        scale: 2,
        dark: true,
      );
      expect(find.text('12345 ${appL10n.statisticsToday}'), findsOneWidget);
      expect(find.text(appL10n.statisticsByDay), findsOneWidget);
      await tester.tap(find.text(appL10n.statisticsPeriod(30)));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(appL10n.statisticsPeriodTotal(30)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
