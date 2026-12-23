import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Observes the pointer without replacing the button's gestures or semantics.
/// A quick tap can finish its visual downstroke while the action already runs.
class AppPressFeedback extends StatefulWidget {
  const AppPressFeedback({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = .93,
    this.pressDuration = const Duration(milliseconds: 76),
    this.releaseDuration = const Duration(milliseconds: 240),
    this.releaseCurve = Curves.easeOutBack,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;
  final Duration pressDuration;
  final Duration releaseDuration;
  final Curve releaseCurve;

  @override
  State<AppPressFeedback> createState() => _AppPressFeedbackState();
}

class _AppPressFeedbackState extends State<AppPressFeedback>
    with SingleTickerProviderStateMixin {
  // Unbounded so the return curve can overshoot the resting scale slightly.
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  int? _pointer;
  Offset _origin = Offset.zero;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _pointer = null;
      _scale.value = 1;
    }
  }

  @override
  void didUpdateWidget(AppPressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pointer != null) _cancel();
  }

  Future<void> _press(PointerDownEvent event) async {
    if (!widget.enabled ||
        _reduced ||
        _pointer != null ||
        event.buttons != kPrimaryButton) {
      return;
    }
    _pointer = event.pointer;
    _origin = event.position;
    await _scale.animateTo(
      widget.pressedScale,
      duration: widget.pressDuration,
      curve: Curves.easeOutCubic,
    );
    if (mounted && !_reduced && _pointer == null) _release();
  }

  void _release() {
    _scale.animateTo(
      1,
      duration: widget.releaseDuration,
      curve: widget.releaseCurve,
    );
  }

  void _cancel() {
    _pointer = null;
    _scale.animateTo(
      1,
      duration: widget.pressDuration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _press,
    onPointerMove: (event) {
      if (_pointer == event.pointer &&
          (event.position - _origin).distance > kTouchSlop) {
        _cancel();
      }
    },
    onPointerCancel: (event) {
      if (_pointer == event.pointer) _cancel();
    },
    onPointerUp: (event) {
      if (_pointer != event.pointer) return;
      _pointer = null;
      if (!_scale.isAnimating) _release();
    },
    child: AnimatedBuilder(
      animation: _scale,
      child: widget.child,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        transformHitTests: false,
        child: child,
      ),
    ),
  );
}
