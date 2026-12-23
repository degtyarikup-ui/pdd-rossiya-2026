import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_navigation_shell.dart';

void main() {
  for (final lang in ['he', 'ru', 'en']) {
    final rtl = lang == 'he';
    for (final reduced in [false, true]) {
      testWidgets(
        '$lang: three destinations, press, cancel and slide (reduced: $reduced)',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          updateAppLocale(Locale(lang));
          final selections = <int>[];
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: Directionality(
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  child: StatefulBuilder(
                    builder: (context, setState) => AppNavigationShell(
                      selectedIndex: selections.lastOrNull ?? 0,
                      onSelected: (index) =>
                          setState(() => selections.add(index)),
                      items: mainNavigationItems,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final tabs = find.byType(NavigationDestination);
          final indicator = find.byKey(const ValueKey('navigation-selection'));
          final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
          expect(
            bar.overlayColor?.resolve({WidgetState.pressed}),
            Colors.transparent,
          );
          expect(
            Theme.of(tester.element(tabs.first)).splashFactory,
            NoSplash.splashFactory,
          );
          expect(tabs, findsNWidgets(3));
          expect(mainNavigationItems.map((item) => item.label), [
            appL10n.training,
            appL10n.video,
            appL10n.profile,
          ]);
          final feed = tabs.at(1);
          final restingWidth = tester.getRect(feed).width;
          final initial = tester.getRect(indicator);
          final touch = await tester.startGesture(tester.getCenter(feed));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            tester.getRect(feed).width,
            reduced ? restingWidth : lessThan(restingWidth),
          );
          expect(tester.getRect(indicator), initial);
          await touch.cancel();
          await tester.pumpAndSettle();
          expect(selections, isEmpty);
          expect(tester.getRect(feed).width, restingWidth);

          final profileX = tester.getCenter(tabs.last).dx;
          await tester.tap(tabs.last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 65));
          final x = tester.getCenter(indicator).dx;
          expect(
            x,
            reduced
                ? closeTo(profileX, .01)
                : inExclusiveRange(
                    rtl ? profileX : initial.center.dx,
                    rtl ? initial.center.dx : profileX,
                  ),
          );
          await tester.tap(feed);
          await tester.pumpAndSettle();
          expect(selections, [2, 1]);
          expect(
            tester.getCenter(indicator).dx,
            closeTo(tester.getCenter(feed).dx, .01),
          );
          expect(tester.getRect(feed).width, restingWidth);
        },
      );
    }
  }
}
