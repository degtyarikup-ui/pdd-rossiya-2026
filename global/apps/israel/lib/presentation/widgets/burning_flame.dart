import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/presentation/widgets/flame_icon.dart';

/// A white vector flame: its base stays planted while three tips and the inner
/// tongue move independently. Geometry matches Godot's burning_flame.gd.
class BurningFlame extends StatefulWidget {
  const BurningFlame({super.key, required this.size});
  final double size;

  @override
  State<BurningFlame> createState() => _BurningFlameState();
}

class _BurningFlameState extends State<BurningFlame>
    with SingleTickerProviderStateMixin {
  late final _fire = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _fire.stop();
    } else if (!_fire.isAnimating) {
      _fire.repeat();
    }
  }

  @override
  void dispose() {
    _fire.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(painter: _FlamePainter(_fire)),
    ),
  );
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.fire) : super(repaint: fire);
  final Animation<double> fire;

  @override
  void paint(Canvas canvas, Size size) {
    final t = fire.value;
    final a = t * math.pi * 2;
    final tip = 4 * math.sin(a) + math.sin(a * 3);
    final left = 2 * math.sin(a * 2 + .8);
    final right = 2 * math.sin(a * 3 + 1.3);
    final inner = 2.5 * math.sin(a * 2 - .7);
    final scale = math.min(size.width / 100, size.height / 120);
    canvas.save();
    canvas.translate(
      (size.width - 100 * scale) / 2,
      (size.height - 120 * scale) / 2,
    );
    canvas.scale(scale);
    final body = FlameShape.body(
      tip: tip,
      left: left,
      right: right,
      lift: math.sin(a * 2) * 2,
    );
    canvas.drawPath(body, Paint()..color = AppColors.white);

    final heart = FlameShape.heart(inner);
    canvas.drawPath(
      heart,
      Paint()..color = Color.lerp(AppColors.gold, AppColors.white, .10)!,
    );

    for (var i = 0; i < 3; i++) {
      final progress = (t + i / 3) % 1;
      final fade = math.pow(math.sin(progress * math.pi), 2).toDouble();
      final x = [23.0, 79.0, 43.0][i] + math.sin(a + i * 2) * 2.5;
      final y = [45.0, 32.0, 21.0][i] - progress * 22;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.sin(a + i) * .3);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 2.8 * fade,
          height: 5.5 * fade,
        ),
        Paint()..color = AppColors.white.withValues(alpha: .75 * fade),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlamePainter oldDelegate) =>
      fire != oldDelegate.fire;
}
