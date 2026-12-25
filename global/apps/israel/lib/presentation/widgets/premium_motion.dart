import 'package:flutter/material.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';

/// Shared timing for the premium flow. Entry runs once; controls never wait
/// for an animation before carrying out their existing action.
abstract final class PremiumMotion {
  static const entrance = Duration(milliseconds: 680);
  static const statistics = Duration(milliseconds: 1100);
  static const carArrival = Duration(milliseconds: 760);
  static const press = Duration(milliseconds: 90);
  static const release = Duration(milliseconds: 180);
  static const sheetOpen = Duration(milliseconds: 320);
  static const sheetClose = Duration(milliseconds: 220);
}

/// A composited fade and a small, fixed-distance rise. Layout and the child
/// stay unchanged during the sequence, including with large accessibility text.
class PremiumReveal extends StatelessWidget {
  const PremiumReveal({
    super.key,
    required this.progress,
    required this.begin,
    required this.end,
    required this.child,
    this.distance = 12,
  });

  final Animation<double> progress;
  final double begin;
  final double end;
  final double distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reveal = progress.drive(
      CurveTween(curve: Interval(begin, end, curve: Curves.easeOutCubic)),
    );
    return AnimatedBuilder(
      animation: reveal,
      child: RepaintBoundary(child: child),
      builder: (context, child) => IgnorePointer(
        ignoring: reveal.value < .05,
        child: FadeTransition(
          opacity: reveal,
          child: Transform.translate(
            offset: Offset(0, distance * (1 - reveal.value)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Keep the gentler, non-spring response on plans and checkout cards.
class PremiumPressFeedback extends AppPressFeedback {
  const PremiumPressFeedback({
    super.key,
    required super.child,
    super.enabled,
    super.pressedScale = .98,
  }) : super(
         pressDuration: PremiumMotion.press,
         releaseDuration: PremiumMotion.release,
         releaseCurve: Curves.easeOutCubic,
       );
}
