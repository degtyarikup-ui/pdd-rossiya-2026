import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';

/// The fixed rows must paint after the scrolling body. Reverse both the
/// children and the layout direction to preserve their on-screen positions.
class AppHeaderColumn extends StatelessWidget {
  const AppHeaderColumn({
    super.key,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
    required this.children,
  });

  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      verticalDirection: VerticalDirection.up,
      mainAxisAlignment: MainAxisAlignment.end,
      children: children.reversed.toList(growable: false),
    ),
  );
}

extension AppScrollFadeExtension on Widget {
  /// Set [underHeader] below a pinned row in [AppHeaderColumn] or a
  /// transparent app bar. Let a SingleChildScrollView paint outside its
  /// viewport with Clip.none. For lazy lists and grids, add
  /// [AppScrollFade.headerInset] to the scrollable padding instead.
  Widget withScrollFade({Color? backgroundColor, bool underHeader = false}) =>
      AppScrollFade(
        underHeader: underHeader,
        backgroundColor: backgroundColor,
        child: this,
      );
}

class AppScrollFade extends StatefulWidget {
  const AppScrollFade({
    super.key,
    required this.child,
    this.backgroundColor,
    this.underHeader = false,
  });

  final bool underHeader;
  final Widget child;

  // Eager views can paint beyond the top without changing their viewport
  // (including the target for ensureVisible). Lazy rows need layout there.
  bool get _paintAbove => underHeader && child is SingleChildScrollView;

  /// Defaults to the page surface. Use transparent over artwork or gradients.
  final Color? backgroundColor;

  // Extend the actual viewport so even lazy rows keep painting behind the
  // controls. The matching content inset preserves both ends of the scroll.
  static const double headerInset = 56;
  static const double headerTail = 10;
  static const double maxExtent = 24;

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
    final fade = context.findAncestorWidgetOfExactType<AppScrollFade>();
    final clearance = fade?.underHeader == true
        ? (fade!._paintAbove ? 0 : headerInset) + headerTail
        : _limit(position.viewportDimension);
    final offset = (top - clearance).clamp(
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
    final limit = widget.underHeader
        ? AppScrollFade.headerTail
        : AppScrollFade._limit(metrics.viewportDimension);
    final extent = metrics.maxScrollExtent > metrics.minScrollExtent
        ? math.min(distance, limit)
        : 0.0;
    if (_extent != extent) setState(() => _extent = extent);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.backgroundColor ?? AppColors.of(context).background;
    final inset = widget.underHeader ? AppScrollFade.headerInset : 0.0;
    final top = widget._paintAbove ? -inset : 0.0;
    assert(
      !widget._paintAbove ||
          (widget.child as SingleChildScrollView).clipBehavior == Clip.none,
    );
    Widget content = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_extent > 0)
          Positioned(
            top: top,
            left: 0,
            right: 0,
            height: inset + _extent,
            child: _FadeLayer(background: color, edgeOnly: true),
          ),
      ],
    );
    // Only artwork needs an isolated layer. Ordinary lists filter just
    // the small strip at the edge and keep the first item sharp at rest.
    if (color.a == 0) {
      content = ShaderMask(
        blendMode: BlendMode.dstOut,
        shaderCallback: (bounds) {
          final rect = _extent == 0
              ? Rect.fromLTWH(0, -1, bounds.width, 1)
              : Rect.fromLTWH(0, top, bounds.width, inset + _extent);
          return _edgeTint(Colors.black).createShader(rect);
        },
        child: content,
      );
    }
    if (widget.underHeader) {
      content = widget._paintAbove
          ? ClipRect(clipper: const _HeaderClip(), child: content)
          : _HeaderOverlap(child: content);
    }
    return NotificationListener<Notification>(
      onNotification: _onNotification,
      child: content,
    );
  }
}

class _HeaderClip extends CustomClipper<Rect> {
  const _HeaderClip();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -AppScrollFade.headerInset, size.width, size.height);

  @override
  bool shouldReclip(_HeaderClip oldClipper) => false;
}

// A taller viewport with the same footprint and hit-test area. Unlike a
// Positioned.fill, this preserves the natural height of short lists in sheets.
class _HeaderOverlap extends SingleChildRenderObjectWidget {
  const _HeaderOverlap({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeaderOverlap();
}

class _RenderHeaderOverlap extends RenderShiftedBox {
  _RenderHeaderOverlap() : super(null);

  static const _inset = AppScrollFade.headerInset;

  Size _layout(BoxConstraints bounds, ChildLayouter layout) {
    final viewport = layout(
      child!,
      bounds.copyWith(
        minHeight: bounds.minHeight + _inset,
        maxHeight: bounds.maxHeight + _inset,
      ),
    );
    return bounds.constrain(Size(viewport.width, viewport.height - _inset));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  void performLayout() {
    size = _layout(constraints, ChildLayoutHelper.layoutChild);
    (child!.parentData! as BoxParentData).offset = const Offset(0, -_inset);
  }

  @override
  Rect get paintBounds => Rect.fromLTRB(0, -_inset, size.width, size.height);
}

/// For controls that already overlap their scrollable, e.g. question pages.
/// Only the backdrop extends beyond the controls.
class AppFrostedBar extends StatelessWidget {
  const AppFrostedBar({
    super.key,
    required this.child,
    this.bottom = false,
    this.overhang,
    this.backgroundColor,
  });

  /// Zero keeps both the blur and the tint strictly within the bar.
  final double? overhang;
  final Color? backgroundColor;

  final Widget child;
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          top: bottom ? -(overhang ?? AppDimensions.spacingXXL) : 0,
          bottom: bottom ? 0 : -(overhang ?? 28),
          child: _FadeLayer(
            background: backgroundColor ?? AppColors.of(context).background,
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

// No opaque plateau on a scrolling edge. The tint and the blur both
// taper off before the first fully exposed row.
LinearGradient _edgeTint(Color background) => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  stops: const [0, .14, .32, .50, .68, .86, 1],
  colors: [
    background,
    background.withValues(alpha: .95),
    background.withValues(alpha: .80),
    background.withValues(alpha: .55),
    background.withValues(alpha: .28),
    background.withValues(alpha: .07),
    background.withValues(alpha: 0),
  ],
);

LinearGradient _tint(Color background) => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  stops: const [0.32, 0.50, 0.65, 0.78, 0.92, 1],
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

  static const _edgeMask = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, .36, .55, .71, .87, 1],
    colors: [
      Colors.black,
      Colors.black,
      Color(0xEF000000),
      Color(0x8C000000),
      Color(0x1A000000),
      Colors.transparent,
    ],
  );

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
    final rect = Offset.zero & size;
    if (bottom) {
      canvas.save();
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    // drawPaint covers the entire clip, including fractional physical pixels.
    canvas.drawPaint(
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = (edgeOnly ? _edgeMask : _mask).createShader(rect),
    );
    if (background.a != 0) {
      final tint = edgeOnly ? _edgeTint(background) : _tint(background);
      canvas.drawPaint(Paint()..shader = tint.createShader(rect));
    }
    if (bottom) canvas.restore();
  }

  @override
  bool shouldRepaint(_FadePainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.bottom != bottom ||
      oldDelegate.edgeOnly != edgeOnly;
}
