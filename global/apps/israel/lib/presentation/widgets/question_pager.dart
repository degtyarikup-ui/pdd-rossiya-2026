import 'package:flutter/material.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';

/// The pages can paint under the fixed question strip. Clip them together
/// so the horizontal swipe stays within the screen and above any footer.
class QuestionPager extends StatelessWidget {
  const QuestionPager({
    super.key,
    required this.header,
    required this.numbers,
    required this.controller,
    required this.itemCount,
    required this.onPageChanged,
    required this.itemBuilder,
  });

  final Widget header;
  final Widget numbers;
  final PageController controller;
  final int itemCount;
  final ValueChanged<int> onPageChanged;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      // Training extends the body behind its bottom actions. Apply their
      // measured inset inside the clip so content still paints behind them.
      child: SafeArea(
        top: false,
        child: Column(
          verticalDirection: VerticalDirection.up,
          children: [
            Expanded(
              child: PageView.builder(
                clipBehavior: Clip.none,
                controller: controller,
                itemCount: itemCount,
                onPageChanged: onPageChanged,
                itemBuilder: itemBuilder,
              ),
            ),
            AppFrostedBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  SizedBox(
                    height: 36,
                    width: double.infinity,
                    child: ClipRect(child: numbers),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
