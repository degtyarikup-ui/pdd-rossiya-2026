import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/l10n/l10n.dart';

/// Палитра и имя каждой из 6 недельных лиг, согласованные с цветами приложения
/// (`AppColors` и `TierMetal`): плоские цвета без градиентов и свечений.
@immutable
class LeagueStyle {
  const LeagueStyle({
    required this.tier,
    required this.primary,
    required this.secondary,
    required this.softLight,
    required this.softDark,
    required this.icon,
  });

  final int tier;
  final Color primary;
  final Color secondary;
  final Color softLight;
  final Color softDark;
  final IconData icon;

  static const List<LeagueStyle> _styles = [
    // 1. Курсант — бронза (как TierMetal.bronze)
    LeagueStyle(
      tier: 1,
      primary: Color(0xFFC9834F),
      secondary: Color(0xFF9C5E30),
      softLight: Color(0xFFF6EBE2),
      softDark: Color(0xFF2D2118),
      icon: Icons.change_history_rounded,
    ),
    // 2. Водитель — серебро (как TierMetal.silver)
    LeagueStyle(
      tier: 2,
      primary: Color(0xFF8594A8),
      secondary: Color(0xFF5F6B7C),
      softLight: Color(0xFFECF0F5),
      softDark: Color(0xFF242932),
      icon: Icons.directions_car_rounded,
    ),
    // 3. Уверенный — фирменное золото (AppColors.gold)
    LeagueStyle(
      tier: 3,
      primary: Color(0xFFFFA53C),
      secondary: Color(0xFFD9821B),
      softLight: Color(0xFFFFF4E5),
      softDark: Color(0xFF332615),
      icon: Icons.workspace_premium_rounded,
    ),
    // 4. Профи — фирменный синий (AppColors.accent)
    LeagueStyle(
      tier: 4,
      primary: Color(0xFF0574F8),
      secondary: Color(0xFF0458C4),
      softLight: Color(0xFFE8F2FE),
      softDark: Color(0xFF17273C),
      icon: Icons.speed_rounded,
    ),
    // 5. Инструктор — фирменный зелёный (AppColors.green)
    LeagueStyle(
      tier: 5,
      primary: Color(0xFF2BC280),
      secondary: Color(0xFF1D9661),
      softLight: Color(0xFFE8F8F0),
      softDark: Color(0xFF162B20),
      icon: Icons.star_rounded,
    ),
    // 6. Легенда ПДД — рубин
    LeagueStyle(
      tier: 6,
      primary: Color(0xFFE53946),
      secondary: Color(0xFFB72430),
      softLight: Color(0xFFFDEAEB),
      softDark: Color(0xFF36181C),
      icon: Icons.emoji_events_rounded,
    ),
  ];

  static LeagueStyle of(int tier) => _styles[(tier.clamp(1, 6)) - 1];

  static String localizedName(int tier) {
    final l = appL10n;
    return switch (tier) {
      1 => l.ratingLeagueCadet,
      2 => l.ratingLeagueDriver,
      3 => l.ratingLeagueConfident,
      4 => l.ratingLeaguePro,
      5 => l.ratingLeagueInstructor,
      _ => l.ratingLeagueLegend,
    };
  }

  Color softBackground(bool isDark) => isDark ? softDark : softLight;

  /// Контрастный цвет подписи лиги для светлой и тёмной темы.
  Color ink(bool isDark) {
    if (tier == 4 && isDark) return AppThemeColors.dark.accent;
    return isDark ? primary : secondary;
  }
}

/// Плоский векторный значок лиги в стиле приложения: скруглённый квадрат без
/// теней, градиентов и обводок и дорожный символ внутри.
class LeagueEmblem extends StatelessWidget {
  const LeagueEmblem({
    super.key,
    required this.tier,
    this.size = 32,
    this.active = true,
  });

  final int tier;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final style = LeagueStyle.of(tier);
    final colors = AppColors.of(context);
    final fillColor = active
        ? (tier == 4 ? colors.accent : style.primary)
        : colors.searchFieldFill;
    final glyphColor = active
        ? AppColors.white
        : colors.secondaryText.withValues(alpha: 0.55);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: CustomPaint(
        painter: _LeagueGlyphPainter(tier: tier.clamp(1, 6), color: glyphColor),
      ),
    );
  }
}

class _LeagueGlyphPainter extends CustomPainter {
  const _LeagueGlyphPainter({required this.tier, required this.color});

  final int tier;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final s = size.shortestSide / 100;
    canvas.scale(s);

    switch (tier) {
      case 1:
        _paintCone(canvas);
      case 2:
        _paintSteeringWheel(canvas);
      case 3:
        _paintMainRoad(canvas);
      case 4:
        _paintSpeedometer(canvas);
      case 5:
        _paintStar(canvas);
      default:
        _paintCrown(canvas);
    }

    canvas.restore();
  }

  Paint get _fill => Paint()..color = color;

  Paint _stroke(double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // 1. Курсант — дорожный конус
  void _paintCone(Canvas canvas) {
    canvas.saveLayer(const Rect.fromLTWH(-45, -45, 90, 90), Paint());
    final body = _roundedPolygon(const [
      Offset(-7, -30),
      Offset(7, -30),
      Offset(22, 22),
      Offset(-22, 22),
    ], 4);
    canvas.drawPath(body, _fill);
    final cut = Paint()..blendMode = BlendMode.dstOut;
    canvas.drawRect(const Rect.fromLTWH(-30, -13, 60, 8), cut);
    canvas.drawRect(const Rect.fromLTWH(-30, 3, 60, 8), cut);
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-30, 21, 60, 9),
        const Radius.circular(4.5),
      ),
      _fill,
    );
  }

  // 2. Водитель — руль
  void _paintSteeringWheel(Canvas canvas) {
    canvas.drawCircle(Offset.zero, 28, _stroke(8.5));
    final spoke = _stroke(7.5);
    canvas.drawLine(const Offset(-25, -3), Offset.zero, spoke);
    canvas.drawLine(const Offset(25, -3), Offset.zero, spoke);
    canvas.drawLine(const Offset(0, 25), Offset.zero, spoke);
    canvas.drawCircle(Offset.zero, 8.5, _fill);
  }

  // 3. Уверенный — знак «Главная дорога»
  void _paintMainRoad(Canvas canvas) {
    canvas.saveLayer(const Rect.fromLTWH(-45, -45, 90, 90), Paint());
    canvas.drawPath(_diamond(33, 6), _fill);
    canvas.drawPath(_diamond(21, 3.5), Paint()..blendMode = BlendMode.dstOut);
    canvas.restore();
    canvas.drawPath(_diamond(12, 2.5), _fill);
  }

  // 4. Профи — спидометр
  void _paintSpeedometer(Canvas canvas) {
    canvas.translate(0, 4);
    const rect = Rect.fromLTWH(-28, -28, 56, 56);
    canvas.drawArc(rect, math.pi * 0.82, math.pi * 1.36, false, _stroke(8.5));
    const angle = -math.pi * 0.24;
    canvas.drawLine(
      Offset.zero,
      Offset(math.cos(angle) * 20, math.sin(angle) * 20),
      _stroke(7.5),
    );
    canvas.drawCircle(Offset.zero, 6.5, _fill);
  }

  // 5. Инструктор — звезда
  void _paintStar(Canvas canvas) {
    final pts = <Offset>[];
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 33.0 : 14.5;
      final a = -math.pi / 2 + i * math.pi / 5;
      pts.add(Offset(math.cos(a) * r, math.sin(a) * r + 2));
    }
    canvas.drawPath(_roundedPolygon(pts, 3.2), _fill);
  }

  // 6. Легенда ПДД — корона
  void _paintCrown(Canvas canvas) {
    final body = _roundedPolygon(const [
      Offset(-28, 12),
      Offset(-30, -15),
      Offset(-12, 0),
      Offset(0, -24),
      Offset(12, 0),
      Offset(30, -15),
      Offset(28, 12),
    ], 3.5);
    canvas.drawPath(body, _fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-27, 17, 54, 8.5),
        const Radius.circular(4.25),
      ),
      _fill,
    );
  }

  static Path _diamond(double size, double radius) => _roundedPolygon([
    Offset(0, -size),
    Offset(size, 0),
    Offset(0, size),
    Offset(-size, 0),
  ], radius);

  static Path _roundedPolygon(List<Offset> points, double radius) {
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final corner = points[i];
      final previous = points[(i + points.length - 1) % points.length];
      final next = points[(i + 1) % points.length];
      final toPrev = previous - corner;
      final toNext = next - corner;
      final r = math.min(
        radius,
        math.min(toPrev.distance, toNext.distance) * 0.45,
      );
      final entry = corner + toPrev / toPrev.distance * r;
      final exit = corner + toNext / toNext.distance * r;
      if (i == 0) {
        path.moveTo(entry.dx, entry.dy);
      } else {
        path.lineTo(entry.dx, entry.dy);
      }
      path.quadraticBezierTo(corner.dx, corner.dy, exit.dx, exit.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_LeagueGlyphPainter old) =>
      old.tier != tier || old.color != color;
}

/// Компактная плоская карточка лиги на главной — в том же стиле, что карточки
/// профиля и статистики: без обводок, градиентов и теней.
class LeaguePill extends StatelessWidget {
  const LeaguePill({
    super.key,
    required this.tier,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final int tier;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = LeagueStyle.of(tier);

    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              LeagueEmblem(tier: tier, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailing!,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: style.ink(isDark),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: colors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
