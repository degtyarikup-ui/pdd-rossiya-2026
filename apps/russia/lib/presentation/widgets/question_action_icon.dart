import 'package:flutter/material.dart';

enum QuestionSymbol { hint, video, favorite }

/// The three question actions share a 24-unit grid and round, 2-unit strokes.
/// The surrounding button supplies both the tap target and the spoken label.
class QuestionActionIcon extends StatelessWidget {
  const QuestionActionIcon(
    this.symbol, {
    super.key,
    required this.color,
    this.filled = false,
    this.size = 24,
  });

  final QuestionSymbol symbol;
  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _QuestionIconPainter(symbol, color, filled),
  );
}

class _QuestionIconPainter extends CustomPainter {
  const _QuestionIconPainter(this.symbol, this.color, this.filled);

  final QuestionSymbol symbol;
  final Color color;
  final bool filled;

  // The neck and base are part of the same outline as the glass.
  static final _bulb = Path()
    ..moveTo(12, 2)
    ..cubicTo(7.65, 2, 4.25, 5.25, 4.25, 9.45)
    ..cubicTo(4.25, 14.1, 8.4, 14.9, 8.4, 18.25)
    ..cubicTo(8.4, 20.9, 9.65, 22, 12, 22)
    ..cubicTo(14.35, 22, 15.6, 20.9, 15.6, 18.25)
    ..cubicTo(15.6, 14.9, 19.75, 14.1, 19.75, 9.45)
    ..cubicTo(19.75, 5.25, 16.35, 2, 12, 2)
    ..close();

  static final _glint = Path()
    ..moveTo(8.2, 9.2)
    ..quadraticBezierTo(8.55, 6.75, 11.05, 6.1);

  static final _portrait = RRect.fromRectAndRadius(
    const Rect.fromLTRB(4.25, 2, 19.75, 22),
    const Radius.circular(4.5),
  );

  static final _play = Path()
    ..moveTo(9.6, 9.35)
    ..quadraticBezierTo(9.6, 7.95, 10.85, 8.7)
    ..lineTo(15.1, 11.3)
    ..quadraticBezierTo(16.2, 12, 15.1, 12.7)
    ..lineTo(10.85, 15.3)
    ..quadraticBezierTo(9.6, 16.05, 9.6, 14.65)
    ..close();

  // Round both the five tips and the inner corners. A round stroke join
  // alone would leave sharp points when the star is filled.
  static final _star = Path()
    ..moveTo(10.45, 3.6)
    ..quadraticBezierTo(12, .95, 13.55, 3.6)
    ..lineTo(15.4, 6.85)
    ..quadraticBezierTo(15.8, 7.55, 16.65, 7.72)
    ..lineTo(20.3, 8.45)
    ..quadraticBezierTo(23.3, 9.05, 21.25, 11.35)
    ..lineTo(18.7, 14.15)
    ..quadraticBezierTo(18.1, 14.8, 18.2, 15.7)
    ..lineTo(18.65, 19.25)
    ..quadraticBezierTo(19.05, 22.45, 16.15, 21.1)
    ..lineTo(12.85, 19.55)
    ..quadraticBezierTo(12, 19.15, 11.15, 19.55)
    ..lineTo(7.85, 21.1)
    ..quadraticBezierTo(4.95, 22.45, 5.35, 19.25)
    ..lineTo(5.8, 15.7)
    ..quadraticBezierTo(5.9, 14.8, 5.3, 14.15)
    ..lineTo(2.75, 11.35)
    ..quadraticBezierTo(.7, 9.05, 3.7, 8.45)
    ..lineTo(7.35, 7.72)
    ..quadraticBezierTo(8.2, 7.55, 8.6, 6.85)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    switch (symbol) {
      case QuestionSymbol.hint:
        canvas.drawPath(_bulb, line);
        canvas.drawPath(_glint, line);
      case QuestionSymbol.video:
        canvas.drawRRect(_portrait, line);
        canvas.drawPath(_play, line..style = PaintingStyle.fill);
      case QuestionSymbol.favorite:
        canvas.drawPath(_star, line);
        if (filled) canvas.drawPath(_star, line..style = PaintingStyle.fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QuestionIconPainter old) =>
      old.symbol != symbol || old.color != color || old.filled != filled;
}
