import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Share horizontal selection between charts without stealing vertical scroll.
class ChartGestures extends StatelessWidget {
  const ChartGestures({
    super.key,
    required this.index,
    required this.count,
    required this.onSelect,
    required this.pick,
    required this.child,
  }) : assert(count > 0 && index >= 0 && index < count);

  final int index;
  final int count;
  final ValueChanged<int> onSelect;
  final ValueChanged<Offset> pick;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    void select(int target) => onSelect(target.clamp(0, count - 1));
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            select(index + (rtl ? 1 : -1)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            select(index + (rtl ? -1 : 1)),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            select(index - 1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            select(index + 1),
        const SingleActivator(LogicalKeyboardKey.home): () => select(0),
        const SingleActivator(LogicalKeyboardKey.end): () => select(count - 1),
      },
      child: Focus(
        child: Builder(
          builder: (context) {
            final focus = Focus.of(context);
            final showFocus =
                focus.hasFocus &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional;
            return MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onTapDown: (d) {
                  if (d.kind == PointerDeviceKind.mouse) focus.requestFocus();
                  pick(d.localPosition);
                },
                onTapUp: (d) => pick(d.localPosition),
                onHorizontalDragStart: (d) => pick(d.localPosition),
                onHorizontalDragUpdate: (d) => pick(d.localPosition),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: showFocus
                        ? Border.all(
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : null,
                  ),
                  child: child,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
