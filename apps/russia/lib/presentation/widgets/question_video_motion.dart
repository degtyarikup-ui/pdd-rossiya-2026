import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';

/// One camera move for both directions. The actor plate and the phone are
/// joined at the wrist, so the glove stays on the forearm even mid-gesture.
/// Plate coordinates are in the 1080 × 1920 space of the lesson renderer.
class QuestionVideoMotion extends StatelessWidget {
  const QuestionVideoMotion({
    super.key,
    required this.travel,
    required this.sway,
    required this.scene,
    required this.controls,
    required this.child,
  });

  final Animation<double> travel;
  final Animation<double> sway;
  final Widget? scene;
  final Widget? controls;
  final Widget child;

  static const frame = AssetImage('${QuestionVideoHint.directory}/bezel.webp');
  static const hand = AssetImage('${QuestionVideoHint.directory}/grip.webp');

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final background = AppColors.of(context).background;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final w = size.width, h = size.height;
        if (w <= 0 || h <= 0) return child;
        final wide = w > h;
        final edge = size.shortestSide;
        // Reserve the extra height of the transport bar below the video.
        final safe = (padding + const EdgeInsets.only(bottom: 20)).deflateRect(
          Offset.zero & size,
        );
        // Wide screens put the road and subtitles alongside the presenter.
        // Both layouts use the same decoded frame and the same wrist anchor.
        final unit = math.max(
          0.0,
          math.min(
            safe.width / (wide ? 2720 : 1080),
            (safe.height - 104) / (wide ? 970 : 1730),
          ),
        );
        final wrist =
            safe.center +
            (wide ? const Offset(479, 88) : const Offset(19, 303)) * unit;
        final phoneWidth = wide ? math.min(720.0, 420 * w / h) : 378.0;
        final gripUnit = w * 378 / phoneWidth;
        return AnimatedBuilder(
          animation: Listenable.merge([travel, sway]),
          child: child,
          builder: (context, question) {
            final active = scene != null;
            final t = travel.value;
            final arc = math.sin(math.pi * t);
            final breathe = math.sin(sway.value * 2 * math.pi) * t;
            final scale = 1 + (phoneWidth * unit / w - 1) * t;
            // Local origin is the centre of the real, full-size Flutter screen.
            // Translate it along a shallow arc as the wrist turns towards us.
            final pose = Matrix4.identity()
              ..setEntry(3, 2, -t / (w * 2.9))
              ..rotateZ(.053 * t + .07 * arc + .019 * breathe)
              ..rotateY(-.12 * t - .16 * arc + .032 * breathe)
              ..rotateX(-.035 * t + .09 * arc)
              ..scaleByDouble(scale, scale, scale, 1);
            // Cuff centre (167,288) and glass edge x=268 in the grip render.
            final reach =
                1 -
                const Interval(
                  .0,
                  .28,
                  curve: Curves.easeOutCubic,
                ).transform(t);
            final gripLeft = -(268 / 720 + reach * .11) * gripUnit;
            final gripTop = h / 2 - (wide ? .1 * gripUnit : 0);
            final joint = MatrixUtils.transformPoint(
              pose,
              Offset(gripLeft + 167 / 720 * gripUnit, gripTop + .4 * gripUnit) -
                  size.center(Offset.zero),
            );
            final middle = size.center(Offset.zero);
            final center =
                Offset.lerp(middle, wrist - joint, t)! +
                Offset(
                      (wide ? .024 : -.153) * w,
                      -math.min(h * .024, w * .064),
                    ) *
                    arc;
            final camera = Matrix4.translationValues(center.dx, center.dy, 0)
              ..multiply(pose)
              ..translateByDouble(-w / 2, -h / 2, 0, 1);
            final sceneScale = unit * (1 + .86 * (1 - t));
            final sceneOrigin =
                center + joint - const Offset(559, 1168) * sceneScale;
            final glassHeight = h - math.max(0.0, h - 2.12 * w) * t;
            final glassTop = (h - glassHeight) / 2;
            final corner = BorderRadius.circular(
              .125 * edge * const Interval(0, .22).transform(t),
            );
            final rim = edge / 18;
            final reveal = const Interval(0, .14).transform(t);
            final diagram = const Interval(
              .47,
              .95,
              curve: Curves.easeInOut,
            ).transform(t);
            final chrome = const Interval(
              .915,
              1,
              curve: Curves.easeOut,
            ).transform(t);
            return Stack(
              fit: StackFit.expand,
              children: [
                if (active) ColoredBox(color: background),
                if (active && wide) ...[
                  _slice(
                    sceneOrigin + Offset(0, 596 * sceneScale),
                    sceneScale,
                    596,
                    1520,
                    backdrop: background,
                  ),
                  // The road and caption share a column. Sliding the handset
                  // to the right uncovers them, without starting another clip.
                  for (final (start, end, y) in [
                    (0.0, 596.0, -463.0),
                    (1520.0, 1740.0, 220.0),
                  ])
                    _slice(
                      Offset(
                        sceneOrigin.dx - 1270 * unit,
                        safe.center.dy + y * unit,
                      ),
                      unit * 1.14,
                      start,
                      end,
                      opacity: diagram,
                    ),
                ],
                if (active && !wide)
                  Positioned(
                    left: sceneOrigin.dx,
                    top: sceneOrigin.dy,
                    width: 1080 * sceneScale,
                    height: 1920 * sceneScale,
                    child: scene!,
                  ),
                // Hold back the road until the phone clears the diagram.
                if (active && !wide && diagram < 1)
                  Positioned(
                    left: sceneOrigin.dx,
                    top: sceneOrigin.dy,
                    width: 1080 * sceneScale,
                    height: 596 * sceneScale,
                    child: ColoredBox(
                      color: background.withValues(alpha: 1 - diagram),
                    ),
                  ),
                // This keyed subtree never moves between routes, is never
                // duplicated and keeps its original layout throughout playback.
                Transform(
                  key: const ValueKey('question-phone'),
                  transform: camera,
                  child: Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      if (active)
                        Positioned(
                          top: glassTop - rim * .45,
                          left: -rim * .45,
                          right: -rim * .45,
                          height: glassHeight + rim * .9,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(.15 * edge),
                              color: background,
                              boxShadow: [
                                BoxShadow(
                                  blurRadius: edge * .065,
                                  offset: Offset(-edge * .012, edge * .036),
                                  color: Colors.black.withValues(
                                    alpha: .22 * t,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Transform.scale(
                        key: const ValueKey('question-glass'),
                        scale: math.min(1, glassHeight / h),
                        child: ClipRRect(borderRadius: corner, child: question),
                      ),
                      if (active)
                        Positioned(
                          left: -rim,
                          top: glassTop - rim,
                          width: w + rim * 2,
                          height: glassHeight + rim * 2,
                          child: Opacity(
                            opacity: reveal,
                            child: RotatedBox(
                              quarterTurns: wide ? 3 : 0,
                              child: const Image(
                                image: frame,
                                fit: BoxFit.fill,
                              ),
                            ),
                          ),
                        ),
                      if (active)
                        Positioned(
                          top: gripTop,
                          left: gripLeft,
                          width: gripUnit * 2 / 3,
                          height: gripUnit * 2 / 3,
                          child: Opacity(
                            opacity: reveal,
                            child: const Image(image: hand),
                          ),
                        ),
                    ],
                  ),
                ),
                if (controls != null)
                  IgnorePointer(
                    ignoring: chrome < .7,
                    child: Opacity(opacity: chrome, child: controls),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _slice(
    Offset topLeft,
    double scale,
    double start,
    double end, {
    double opacity = 1,
    Color? backdrop,
  }) {
    return Positioned(
      left: topLeft.dx,
      top: topLeft.dy,
      width: 1080 * scale,
      height: (end - start) * scale,
      child: Opacity(
        opacity: opacity,
        child: Stack(
          children: [
            Positioned(
              top: -start * scale,
              left: 0,
              width: 1080 * scale,
              height: 1920 * scale,
              child: scene!,
            ),
            // Fade the cropped studio shadow into the surrounding surface.
            if (backdrop != null) ...[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        backdrop,
                        backdrop.withAlpha(0),
                        backdrop.withAlpha(0),
                        backdrop,
                      ],
                      stops: const [0, .03, .94, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [backdrop.withAlpha(0), backdrop],
                      stops: const [.94, 1],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
