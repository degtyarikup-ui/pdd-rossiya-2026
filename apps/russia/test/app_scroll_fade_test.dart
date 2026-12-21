import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/presentation/screens/pdd/pdd_screen.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';

void main() {
  for (final mode in ['light', 'dark', 'artwork']) {
    testWidgets('$mode surface fades and blurs only the scrolled edge', (
      tester,
    ) async {
      final key = GlobalKey();
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final dark = mode == 'dark';
      final artwork = mode == 'artwork';
      final background = dark
          ? AppThemeColors.dark.background
          : AppThemeColors.light.background;
      final foreground = dark ? Colors.white : Colors.black;
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: 160,
                height: 200,
                child: ColoredBox(
                  color: artwork ? const Color(0xFFFFFF00) : background,
                  child:
                      ListView.builder(
                        controller: controller,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: 8,
                        itemExtent: 160,
                        itemBuilder: (_, _) => GestureDetector(
                          onTap: () => taps++,
                          child: ColoredBox(color: foreground),
                        ),
                      ).withScrollFade(
                        backgroundColor: artwork ? Colors.transparent : null,
                      ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = (await image.toByteData())!;
        image.dispose();
        expect(data.getUint8(80 * 4), dark ? 255 : 0);
      });

      controller.jumpTo(60);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(BackdropFilter)).height,
        AppScrollFade.maxExtent,
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = (await image.toByteData())!;
        final width = image.width;
        image.dispose();
        // Normalise to a dark card on a light surface in both themes.
        int sample(int y, {int x = 80, int channel = 0}) {
          final value = data.getUint8((y * width + x) * 4 + channel);
          return dark ? 255 - value : value;
        }

        expect(sample(0), greaterThan(230));
        expect(sample(2), greaterThan(sample(20)));
        expect(sample(20), greaterThan(sample(32)));
        expect(sample(32), greaterThan(sample(42)));
        expect(sample(42), 0);
        // The edge of the card bleeds into its margin only where blurred.
        expect(sample(24, x: 18), lessThan(sample(42, x: 18)));
        if (artwork) expect(sample(0, channel: 2), 0);
      });

      await tester.tapAt(
        tester.getTopLeft(find.byKey(key)) + const Offset(80, 28),
      );
      expect(taps, 1);
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
    });
  }

  testWidgets('restored offset, partial scroll and shorter search results', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 100);
    addTearDown(controller.dispose);
    Widget list(int count) => MaterialApp(
      home: ListView.builder(
        controller: controller,
        itemCount: count,
        itemExtent: 80,
        itemBuilder: (_, _) => const SizedBox(),
      ).withScrollFade(),
    );
    await tester.pumpWidget(list(30));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
    controller.jumpTo(8);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(BackdropFilter)).height, 8);
    await tester.pumpWidget(list(1));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('independent panes ignore inner and horizontal scrolls', (
    tester,
  ) async {
    final inner = ScrollController();
    final horizontal = ScrollController();
    final other = ScrollController();
    addTearDown(inner.dispose);
    addTearDown(horizontal.dispose);
    addTearDown(other.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            Expanded(
              child: ListView(
                children: [
                  SizedBox(
                    height: 180,
                    child: ListView(
                      controller: inner,
                      children: const [SizedBox(height: 800)],
                    ),
                  ),
                  SizedBox(
                    height: 80,
                    child: SingleChildScrollView(
                      controller: horizontal,
                      scrollDirection: Axis.horizontal,
                      child: const SizedBox(width: 1200),
                    ),
                  ),
                  const SizedBox(height: 800),
                ],
              ).withScrollFade(),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: other,
                child: const SizedBox(height: 1200),
              ).withScrollFade(),
            ),
          ],
        ),
      ),
    );
    inner.jumpTo(70);
    horizontal.jumpTo(90);
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    other.jumpTo(80);
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.getTopLeft(find.byType(BackdropFilter)).dx, 400);
  });

  testWidgets('a linked paragraph starts below the blur even when very long', (
    tester,
  ) async {
    final paragraph = '13.11. ${"Содержание пункта. " * 150}'.trimRight();
    await tester.pumpWidget(
      MaterialApp(
        home: PddDetailScreen(
          title: '13',
          content: '13.9. Текст.\n\n13.10. Текст.\n\n$paragraph',
          highlightPoint: '13.11',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final blur = tester.getRect(find.byType(BackdropFilter));
    final card = tester.getRect(
      find.ancestor(of: find.text(paragraph), matching: find.byType(Container)),
    );
    expect(card.top, closeTo(blur.bottom, 0.01));
  });
}
