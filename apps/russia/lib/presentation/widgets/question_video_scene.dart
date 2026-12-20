import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';
import 'package:video_player/video_player.dart';

/// Both views sample the same native decoder texture. No decoded pixels
/// cross the Dart bridge. The color and the mask are always in the same frame.
class QuestionVideoScene extends StatefulWidget {
  const QuestionVideoScene({
    super.key,
    required this.clip,
    required this.player,
    required this.dark,
  });
  final QuestionVideoHint clip;
  final VideoPlayerController? player;
  final bool dark;
  static const poster = AssetImage(
    '${QuestionVideoHint.directory}/opening.webp',
  );
  static AssetImage studio(bool dark) =>
      AssetImage('${QuestionVideoHint.directory}/studio${dark ? 1 : 0}.webp');

  @override
  State<QuestionVideoScene> createState() => _QuestionVideoSceneState();
}

class _QuestionVideoSceneState extends State<QuestionVideoScene> {
  ImageStream? _stream;
  ImageInfo? _studio;
  late final _listener = ImageStreamListener((info, sync) {
    final old = _studio;
    _studio = info;
    if (!sync && mounted) setState(() {});
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  });

  void _resolve() {
    final next = QuestionVideoScene.studio(
      widget.dark,
    ).resolve(createLocalImageConfiguration(context));
    if (_stream?.key == next.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(QuestionVideoScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dark != oldWidget.dark) _resolve();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _studio?.dispose();
    super.dispose();
  }

  Widget _half(bool mask, VideoPlayerController? controller) => ClipRect(
    child: OverflowBox(
      alignment: mask ? Alignment.centerRight : Alignment.centerLeft,
      minWidth: 2160,
      maxWidth: 2160,
      minHeight: 1746,
      maxHeight: 1746,
      child: controller == null
          ? const Image(image: QuestionVideoScene.poster, fit: BoxFit.fill)
          : VideoPlayer(controller),
    ),
  );

  Widget _plate(ui.Image studio, VideoPlayerController? controller) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _half(false, controller),
        // Paint the studio only over the transparent fraction of each pixel.
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (_) => ui.ImageShader(
            studio,
            TileMode.clamp,
            TileMode.clamp,
            Matrix4.identity().storage,
          ),
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              0,
              -.2126,
              -.7152,
              -.0722,
              0,
              255,
            ]),
            child: _half(true, controller),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final studio = _studio?.image;
    final player = widget.player;
    if (studio == null) return const SizedBox.expand();
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: 1080,
        height: 1920,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RawImage(image: studio, fit: BoxFit.fill),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1746,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Without a decoder show only the common pose, never the diagram
                  // belonging to another question.
                  if (player == null)
                    ClipRect(
                      clipper: const _OpeningClip(),
                      child: _plate(studio, null),
                    )
                  else
                    TweenAnimationBuilder<double>(
                      key: ObjectKey(player),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 120),
                      builder: (_, mix, child) => Stack(
                        fit: StackFit.expand,
                        children: [
                          if (mix < 1)
                            ClipRect(
                              clipper: const _OpeningClip(),
                              child: _plate(studio, null),
                            ),
                          Opacity(opacity: mix, child: child),
                        ],
                      ),
                      child: ClipRect(
                        clipper: const _OpeningClip(full: true),
                        child: _plate(studio, player),
                      ),
                    ),
                ],
              ),
            ),
            if (player != null)
              Positioned(
                top: 1510,
                left: 60,
                right: 60,
                height: 196,
                child: _CaptionClock(
                  player: player,
                  builder: (t) {
                    for (final cue in widget.clip.cues) {
                      if (t >= cue.start && t < cue.end) {
                        return Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              cue.text,
                              textAlign: TextAlign.center,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontFamily: 'Onest',
                                fontSize: 52,
                                height: 1.22,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.none,
                                color: widget.dark
                                    ? const Color(0xfff2f3f7)
                                    : const Color(0xff121212),
                              ),
                            ),
                          ),
                        );
                      }
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OpeningClip extends CustomClipper<Rect> {
  const _OpeningClip({this.full = false});
  final bool full;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, full ? 4 : 596, size.width, size.height - 4);
  @override
  bool shouldReclip(_OpeningClip oldClipper) => full != oldClipper.full;
}

// video_player 2.9 emits position only every 500 ms. Ask the same player
// for the actual time between updates so captions follow seeks and stalls.
class _CaptionClock extends StatefulWidget {
  const _CaptionClock({required this.player, required this.builder});
  final VideoPlayerController player;
  final Widget Function(int) builder;
  @override
  State<_CaptionClock> createState() => _CaptionClockState();
}

class _CaptionClockState extends State<_CaptionClock> {
  Timer? _timer;
  bool _reading = false;
  int _ms = 0;
  int _version = 0;
  @override
  void initState() {
    super.initState();
    widget.player.addListener(_changed);
    _changed();
  }

  @override
  void didUpdateWidget(_CaptionClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.player != oldWidget.player) {
      oldWidget.player.removeListener(_changed);
      widget.player.addListener(_changed);
      _changed();
    }
  }

  void _changed() {
    _version++;
    final value = widget.player.value;
    final time = value.position.inMilliseconds;
    if (!value.isPlaying) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(milliseconds: 80), _sample);
    }
    if (time != _ms && (!value.isPlaying || time > _ms || _ms - time > 550)) {
      setState(() => _ms = time);
    }
  }

  Future<void> _sample(Timer timer) async {
    if (_reading) return;
    _reading = true;
    final version = _version;
    try {
      final t = (await widget.player.position)?.inMilliseconds;
      if (mounted && _version == version && t != null && t != _ms) {
        setState(() => _ms = t);
      }
    } on Object {
      /* The controller also delivers errors to the parent. */
    } finally {
      _reading = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.player.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_ms);
}
