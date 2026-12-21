import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';

/// Apply to one vertical viewport, below any fixed controls. Keeping the
/// viewport intact preserves lazy lists, page storage and refresh gestures.
extension AppScrollFadeExtension on Widget {
  Widget withScrollFade({Color? backgroundColor}) =>
      AppScrollFade(backgroundColor: backgroundColor, child: this);
}

class AppScrollFade extends StatefulWidget {
  const AppScrollFade({super.key, required this.child, this.backgroundColor});

  final Widget child;

  /// Defaults to the page surface. Use transparent over artwork or gradients.
  final Color? backgroundColor;

  static const double maxExtent = 40;

  static double _limit(double height) => math.min(maxExtent, height / 4);

  /// Like ensureVisible with top alignment, but keep the start of even a
  /// very tall paragraph below the blur.
  static void reveal(
    BuildContext context, {
    required Duration duration,
    required Curve curve,
  }) {
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    final target = context.findRenderObject();
    if (position == null || target == null) return;
    final viewport = RenderAbstractViewport.of(target);
    final top = viewport.getOffsetToReveal(target, 0).offset;
    final offset = (top - _limit(position.viewportDimension)).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context) || duration == Duration.zero) {
      position.jumpTo(offset);
    } else {
      position.animateTo(offset, duration: duration, curve: curve);
    }
  }

  @override
  State<AppScrollFade> createState() => _AppScrollFadeState();
}

class _AppScrollFadeState extends State<AppScrollFade> {
  double _extent = 0;

  @override
  void didUpdateWidget(AppScrollFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!Widget.canUpdate(oldWidget.child, widget.child)) _extent = 0;
  }

  // Scroll metrics also cover restored offsets, resizes and shorter results
  // after a search. Ignore inner carousels and let notifications bubble.
  bool _onNotification(Notification notification) {
    final metrics = switch (notification) {
      ScrollUpdateNotification(depth: 0, :final metrics) => metrics,
      ScrollMetricsNotification(depth: 0, :final metrics) => metrics,
      _ => null,
    };
    if (metrics == null || metrics.axis != Axis.vertical) return false;
    final distance = metrics.axisDirection == AxisDirection.up
        ? metrics.extentAfter
        : metrics.extentBefore;
    final extent = metrics.maxScrollExtent > metrics.minScrollExtent
        ? math.min(distance, AppScrollFade._limit(metrics.viewportDimension))
        : 0.0;
    if (_extent != extent) setState(() => _extent = extent);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.backgroundColor ?? AppColors.of(context).background;
    final content = Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_extent > 0)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _extent,
            child: _FadeLayer(background: color, edgeOnly: true),
          ),
      ],
    );
    return NotificationListener<Notification>(
      onNotification: _onNotification,
      // Only artwork needs an isolated layer. Ordinary lists filter just
      // the small strip at the edge and keep the first item sharp at rest.
      child: color.a == 0
          ? ShaderMask(
              blendMode: BlendMode.dstOut,
              shaderCallback: (bounds) {
                final rect = _extent == 0
                    ? Rect.fromLTWH(0, -1, bounds.width, 1)
                    : _edgeRect(Size(bounds.width, _extent));
                return _tint(Colors.black).createShader(rect);
              },
              child: content,
            )
          : content,
    );
  }
}

/// For controls that already overlap their scrollable, e.g. question pages.
/// Only the backdrop extends beyond the controls.
class AppFrostedBar extends StatelessWidget {
  const AppFrostedBar({super.key, required this.child, this.bottom = false});

  final Widget child;
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          top: bottom ? -AppDimensions.spacingXXL : 0,
          bottom: bottom ? 0 : -28,
          child: _FadeLayer(
            background: AppColors.of(context).background,
            bottom: bottom,
          ),
        ),
        child,
      ],
    );
  }
}

class _FadeLayer extends StatelessWidget {
  const _FadeLayer({
    required this.background,
    this.edgeOnly = false,
    this.bottom = false,
  });

  final Color background;
  final bool edgeOnly;
  final bool bottom;

  static final _blur = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRect(
        child: BackdropFilter(
          filter: _blur,
          child: CustomPaint(
            painter: _FadePainter(
              background,
              bottom: bottom,
              edgeOnly: edgeOnly,
            ),
          ),
        ),
      ),
    );
  }
}

// On a clipped viewport the solid part of the bar is already above the edge.
// Start at the first tint stop and use the same transition as the full bar.
const _solid = 0.32;
Rect _edgeRect(Size size) => Rect.fromLTRB(
  0,
  -size.height * _solid / (1 - _solid),
  size.width,
  size.height,
);

LinearGradient _tint(Color background) => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  stops: const [_solid, 0.50, 0.65, 0.78, 0.92, 1],
  colors: [
    background,
    background.withValues(alpha: 0.96),
    background.withValues(alpha: 0.77),
    background.withValues(alpha: 0.52),
    background.withValues(alpha: 0.12),
    background.withValues(alpha: 0),
  ],
);

class _FadePainter extends CustomPainter {
  const _FadePainter(
    this.background, {
    required this.bottom,
    required this.edgeOnly,
  });

  final Color background;
  final bool bottom;
  final bool edgeOnly;

  static const _mask = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.67, 0.78, 0.90, 0.97, 1],
    colors: [
      Colors.black,
      Color(0xDD000000),
      Color(0x44000000),
      Color(0x06000000),
      Colors.transparent,
    ],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = edgeOnly ? _edgeRect(size) : Offset.zero & size;
    if (bottom) {
      canvas.save();
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    // drawPaint covers the entire clip, including fractional physical pixels.
    canvas.drawPaint(
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = _mask.createShader(rect),
    );
    if (background.a != 0) {
      canvas.drawPaint(Paint()..shader = _tint(background).createShader(rect));
    }
    if (bottom) canvas.restore();
  }

  @override
  bool shouldRepaint(_FadePainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.bottom != bottom ||
      oldDelegate.edgeOnly != edgeOnly;
}
