import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/presentation/screens/pdd/pdd_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';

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
        final end = AppScrollFade.maxExtent.toInt();
        expect(sample(2), greaterThan(sample(end ~/ 2)));
        expect(sample(end ~/ 2), greaterThan(sample(end - 4)));
        expect(sample(end - 4), greaterThan(sample(end + 2)));
        expect(sample(end + 2), 0);
        // The edge of the card bleeds into its margin only where blurred.
        expect(sample(end ~/ 2, x: 18), lessThan(sample(end + 2, x: 18)));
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

  testWidgets('lazy rows fade behind the title without moving or covering it', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var headerTaps = 0;
    var rowTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox(
              width: 160,
              height: 280,
              child: ColoredBox(
                color: Colors.white,
                child: AppHeaderColumn(
                  children: [
                    SizedBox(
                      height: 80,
                      child: Center(
                        child: GestureDetector(
                          onTap: () => headerTaps++,
                          child: const ColoredBox(
                            color: Colors.black,
                            child: SizedBox.square(dimension: 24),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child:
                          ListView.builder(
                            controller: controller,
                            padding: const EdgeInsets.only(
                              top: AppScrollFade.headerInset,
                            ),
                            itemExtent: 20,
                            itemCount: 30,
                            itemBuilder: (_, i) => GestureDetector(
                              key: ValueKey(i),
                              onTap: () => rowTaps++,
                              child: const ColoredBox(color: Colors.black),
                            ),
                          ).withScrollFade(
                            underHeader: true,
                            backgroundColor: Colors.white,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final origin = tester.getTopLeft(find.byKey(boundaryKey));
    expect(tester.getTopLeft(find.byKey(const ValueKey(0))).dy, origin.dy + 80);
    expect(controller.position.maxScrollExtent, 400);
    expect(find.byType(BackdropFilter), findsNothing);
    controller.jumpTo(160);
    await tester.pumpAndSettle();
    final blur = tester.getRect(find.byType(BackdropFilter)).shift(-origin);
    expect(blur.top, lessThanOrEqualTo(30));
    expect(blur.bottom, inInclusiveRange(80, 92));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(boundaryKey),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = (await image.toByteData())!;
      image.dispose();
      int sample(int y, [int x = 40]) => data.getUint8((y * 160 + x) * 4);
      expect(sample(40, 80), 0, reason: 'The button stays sharp');
      expect(sample(24), greaterThan(245));
      for (final y in [30, 40, 50, 60, 70, 80]) {
        expect(sample(y), greaterThan(sample(y + 10)), reason: 'y=$y');
      }
      expect(sample(92), 0);
    });
    await tester.tapAt(origin + const Offset(80, 40));
    await tester.tapAt(origin + const Offset(40, 60));
    expect(headerTaps, 1);
    expect(rowTaps, 0);
    await tester.tapAt(origin + const Offset(40, 94));
    expect(rowTaps, 1);
  });

  testWidgets('revealing a control keeps it tappable below the pinned row', (
    tester,
  ) async {
    var taps = 0;
    const key = ValueKey('control');
    await tester.pumpWidget(
      MaterialApp(
        home: AppHeaderColumn(
          children: [
            const SizedBox(height: 80),
            Expanded(
              child: SingleChildScrollView(
                clipBehavior: Clip.none,
                child: Column(
                  children: [
                    const SizedBox(height: 700),
                    GestureDetector(
                      key: key,
                      onTap: () => taps++,
                      child: const ColoredBox(
                        color: Colors.black,
                        child: SizedBox.square(dimension: 40),
                      ),
                    ),
                    const SizedBox(height: 700),
                  ],
                ),
              ).withScrollFade(underHeader: true),
            ),
          ],
        ),
      ),
    );
    final target = find.byKey(key);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    final blur = tester.getRect(find.byType(BackdropFilter));
    expect(blur.top, 80 - AppScrollFade.headerInset);
    expect(blur.bottom, 80 + AppScrollFade.headerTail);
    expect(tester.getTopLeft(target).dy, 80);
    await tester.tap(target);
    expect(taps, 1);
  });

  testWidgets('a short sheet keeps its natural height under a fixed title', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: AppHeaderColumn(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 64),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(
                    top: AppScrollFade.headerInset,
                  ),
                  children: const [SizedBox(height: 48)],
                ).withScrollFade(underHeader: true),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppHeaderColumn)).height, 112);
    expect(find.byType(BackdropFilter), findsNothing);
  });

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
