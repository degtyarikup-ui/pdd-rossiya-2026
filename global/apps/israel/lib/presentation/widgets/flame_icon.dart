import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';

/// The small flames use the same silhouette as the celebration. A single
/// animation drives the entire week. Calendar marks have no ticker.
class FlameIcon extends StatelessWidget {
  const FlameIcon({
    super.key,
    required this.size,
    required this.color,
    this.outlined = false,
    this.motion,
    this.slot = 0,
  });

  final double size;
  final Color color;
  final bool outlined;
  final Animation<double>? motion;
  final int slot;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _DayFlamePainter(color, outlined, motion, slot),
    ),
  );
}

class _DayFlamePainter extends CustomPainter {
  _DayFlamePainter(this.color, this.outlined, this.motion, this.slot)
    : super(repaint: motion);

  final Color color;
  final bool outlined;
  final Animation<double>? motion;
  final int slot;

  @override
  void paint(Canvas canvas, Size size) {
    final moving = motion != null && !outlined;
    // Scatter the seven phases so consecutive dates never move as a wave.
    final phase = ((motion?.value ?? 0) + slot * 3 / 7) % 1;
    final angle = phase * math.pi * 2;
    final sway = moving ? math.sin(2 * angle) : 0.0;
    final breath = moving ? math.sin(3 * angle) : 0.0;
    final scale = size.shortestSide / 120;
    canvas.save();
    canvas.translate(size.width / 2, size.height);
    canvas.scale(scale);
    canvas.rotate(.024 * sway);
    canvas.translate(-52, -120);
    final body = FlameShape.body(
      tip: 3 * sway + breath,
      left: 1.3 * breath,
      right: -sway,
      lift: 1.5 * breath,
    );
    if (outlined) {
      canvas.drawPath(body, Paint()..color = color.withValues(alpha: .08));
      canvas.drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 7.5
          ..color = color,
      );
    } else {
      // The same semantic gold has a different value in each theme.
      final warm = color.r > color.b;
      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: warm
            ? [
                Color.lerp(color, AppColors.goldArt, .40)!,
                Color.lerp(color, AppColors.redArt, .55)!,
              ]
            : [AppColors.accentArt, color],
      );
      canvas.drawPath(
        body,
        Paint()
          ..shader = gradient.createShader(
            const Rect.fromLTWH(0, 10, 100, 100),
          ),
      );
      canvas.drawPath(
        FlameShape.heart(1.8 * sway),
        Paint()
          ..color = warm ? const Color(0xFFFFDD80) : const Color(0xFFB4EBFF),
      );

      // One short-lived ember at most across the whole strip.
      final progress = phase * 7;
      if (moving && progress < 1) {
        final fade = math.sin(math.pi * progress);
        final x = slot.isEven ? 21 + 4 * progress : 86 - 4 * progress;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, 32 - 24 * progress),
            width: 6 * fade,
            height: 9 * fade,
          ),
          Paint()..color = color.withValues(alpha: .8 * fade),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DayFlamePainter old) =>
      old.color != color ||
      old.outlined != outlined ||
      old.slot != slot ||
      old.motion != motion;
}

/// Geometry in the celebration's 100 × 120 coordinate system.
abstract final class FlameShape {
  static Path body({
    required double tip,
    required double left,
    required double right,
    required double lift,
  }) => Path()
    ..moveTo(50, 112)
    ..cubicTo(26, 112, 14, 95, 14, 77)
    ..cubicTo(14, 64, 20 + left, 54, 26 + left, 47)
    ..cubicTo(26 + left, 60, 31, 67, 37, 68)
    ..cubicTo(30, 45, 43 + tip, 25, 60 + tip, 9 + lift)
    ..cubicTo(56 + tip, 32, 70, 38, 76, 52)
    ..cubicTo(79, 46, 79 + right, 42, 78 + right, 37)
    ..cubicTo(90 + right, 53, 94, 66, 92, 80)
    ..cubicTo(90, 100, 73, 112, 50, 112)
    ..close();

  static Path heart(double inner) => Path()
    ..moveTo(51, 104)
    ..cubicTo(35, 104, 32, 91, 36, 82)
    ..cubicTo(38, 75, 43 + inner, 69, 48 + inner, 61)
    ..cubicTo(47 + inner, 73, 55, 77, 57, 82)
    ..cubicTo(58, 78, 59 + inner, 76, 59 + inner, 74)
    ..cubicTo(66, 83, 70, 92, 63, 100)
    ..cubicTo(60, 103, 56, 104, 51, 104)
    ..close();
}
