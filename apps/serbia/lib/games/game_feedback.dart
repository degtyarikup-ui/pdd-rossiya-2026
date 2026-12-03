import 'package:flutter/material.dart';
import 'package:pdd_ui/pdd_ui.dart';

import '../l10n/gen/serbia_strings.dart';

/// A clear penalty mark: quick impact, readable hold, gentle upward fade.
/// Reduced motion keeps a stationary mark for the same answer feedback period.
class GameLifeLossBadge extends StatefulWidget {
  const GameLifeLossBadge({super.key});
  @override
  State<GameLifeLossBadge> createState() => _GameLifeLossBadgeState();
}

class _GameLifeLossBadgeState extends State<GameLifeLossBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _animation.forward();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '${SerbiaStrings.of(context).gameLives}: −1',
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _animation,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '−1',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: colors.red,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.favorite_rounded, size: 24, color: colors.red),
            ],
          ),
          builder: (context, child) {
            final t = _animation.value;
            final scale = reduced
                ? 1.0
                : t < .25
                ? .65 + .5 * Curves.easeOutCubic.transform(t / .25)
                : t < .45
                ? 1.15 - .15 * Curves.easeInOut.transform((t - .25) / .2)
                : 1.0;
            final departure = ((t - .75) / .25).clamp(0.0, 1.0);
            return Opacity(
              opacity: reduced ? 1 : 1 - departure * .65,
              child: Transform.translate(
                offset: Offset(0, reduced ? 0 : -10 * departure),
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          },
        ),
      ),
    );
  }
}

class GameRoundButton extends StatefulWidget {
  const GameRoundButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onTap,
    this.label,
    this.emphasis = 0,
    this.size = 68,
  });

  final IconData icon;
  final String? label;

  /// Цвет ответа: значок и подпись в покое, заливка при выделении.
  final Color color;
  final VoidCallback onTap;
  final double emphasis;
  final double size;

  @override
  State<GameRoundButton> createState() => _GameRoundButtonState();
}

class _GameRoundButtonState extends State<GameRoundButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final e = widget.emphasis.clamp(0.0, 1.0);
    final fill = Color.lerp(colors.cardBackground, widget.color, e)!;
    final glyph = Color.lerp(widget.color, Colors.white, e)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: reduced
              ? Duration.zero
              : Duration(milliseconds: _pressed ? 80 : 220),
          curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
          child: Transform.scale(
            scale: reduced ? 1 : 1 + 0.1 * e,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                boxShadow: colors.isDark
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x14101828),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  splashFactory: NoSplash.splashFactory,
                  onTapDown: (_) => setState(() => _pressed = true),
                  onTapUp: (_) => setState(() => _pressed = false),
                  onTapCancel: () => setState(() => _pressed = false),
                  onTap: widget.onTap,
                  child: SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: Icon(
                      widget.icon,
                      size: widget.size * 0.44,
                      color: glyph,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 10),
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: widget.color,
            ),
          ),
        ],
      ],
    );
  }
}
