import 'package:pdd_app/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_app/presentation/widgets/question_pro_icon.dart';
import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/l10n/l10n.dart';

/// Opens the AI tutor in training, exam review and the feed.
class AiTutorButton extends StatelessWidget {
  const AiTutorButton({
    super.key,
    required this.onPressed,
    required this.size,
    this.locked = false,
  });

  final VoidCallback onPressed;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final small = size < 52;
    final icon = CustomPaint(
      size: Size.square(locked ? (small ? 18 : 21) : 26),
      painter: const _TutorIconPainter(),
    );
    final label = locked
        ? appL10n.aiTutorPremiumRequired
        : appL10n.aiSheetTitle;
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: onPressed,
      child: AppPressFeedback(
        child: SizedBox.square(
          dimension: size,
          child: IconButton(
            tooltip: label,
            onPressed: onPressed,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.premiumLime,
              foregroundColor: AppColors.primaryText,
              padding: EdgeInsets.zero,
              splashFactory: NoSplash.splashFactory,
              shape: const CircleBorder(),
            ),
            icon: locked ? QuestionProIcon(icon: icon, small: small) : icon,
          ),
        ),
      ),
    );
  }
}

/// The opening in the speech bubble makes room for the four-point spark.
class _TutorIconPainter extends CustomPainter {
  const _TutorIconPainter();

  static final _bubble = Path()
    ..moveTo(11.35, 3.15)
    ..lineTo(8.75, 3.15)
    ..cubicTo(4.4, 3.15, 2.25, 5.4, 2.25, 9.55)
    ..lineTo(2.25, 12.9)
    ..quadraticBezierTo(2.25, 16.4, 4.98, 18.15)
    ..lineTo(4.98, 20.75)
    ..quadraticBezierTo(4.98, 22.15, 6.3, 21.58)
    ..lineTo(10.9, 19.55)
    ..lineTo(15, 19.55)
    ..cubicTo(19.45, 19.55, 21.5, 17.15, 21.5, 13.1)
    ..lineTo(21.5, 11.25)
    ..moveTo(7.5, 12.1)
    ..lineTo(15.6, 12.1);

  static final _spark = Path()
    ..moveTo(17.35, 1.6)
    ..quadraticBezierTo(17.95, -0.3, 18.55, 1.6)
    ..cubicTo(19.3, 4.0, 19.8, 4.5, 22.2, 5.25)
    ..quadraticBezierTo(24.1, 5.85, 22.2, 6.45)
    ..cubicTo(19.8, 7.2, 19.3, 7.7, 18.55, 10.1)
    ..quadraticBezierTo(17.95, 12.0, 17.35, 10.1)
    ..cubicTo(16.6, 7.7, 16.1, 7.2, 13.7, 6.45)
    ..quadraticBezierTo(11.8, 5.85, 13.7, 5.25)
    ..cubicTo(16.1, 4.5, 16.6, 4.0, 17.35, 1.6)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = AppColors.primaryText
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(_bubble, ink);
    canvas.drawPath(_spark, ink..style = PaintingStyle.fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TutorIconPainter oldDelegate) => false;
}
