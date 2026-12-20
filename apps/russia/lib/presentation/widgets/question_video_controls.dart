import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:video_player/video_player.dart';

class QuestionVideoControls extends StatelessWidget {
  const QuestionVideoControls({
    super.key,
    required this.player,
    required this.failed,
    required this.onToggle,
    required this.onResume,
    required this.onClose,
    required this.onRetry,
  });

  final VideoPlayerController? player;
  final bool failed;
  final VoidCallback onToggle, onClose, onRetry;
  final Future<void> Function(VideoPlayerController) onResume;

  @override
  Widget build(BuildContext context) {
    final video = player;
    return SafeArea(
      child: AppContentFrame(
        child: Material(
          type: MaterialType.transparency,
          child: Focus(
            autofocus: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPadding,
                vertical: AppDimensions.spacingS,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: Tooltip(
                      message: appL10n.close,
                      child: AppPressFeedback(
                        child: AppChromeIconButton(
                          icon: Icons.close_rounded,
                          onTap: onClose,
                        ),
                      ),
                    ),
                  ),
                  if (failed)
                    Row(
                      children: [
                        Expanded(child: Text(appL10n.videoHintError)),
                        TextButton(
                          onPressed: onRetry,
                          child: Text(appL10n.authRetry),
                        ),
                      ],
                    )
                  else if (video == null)
                    const SizedBox(
                      height: 60,
                      child: Center(child: LinearProgressIndicator()),
                    )
                  else
                    _Transport(
                      key: ObjectKey(video),
                      player: video,
                      onToggle: onToggle,
                      onResume: onResume,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Transport extends StatefulWidget {
  const _Transport({
    super.key,
    required this.player,
    required this.onToggle,
    required this.onResume,
  });

  final VideoPlayerController player;
  final VoidCallback onToggle;
  final Future<void> Function(VideoPlayerController) onResume;

  @override
  State<_Transport> createState() => _TransportState();
}

class _TransportState extends State<_Transport> {
  bool _resume = false;
  bool _seeking = false;
  bool _dragging = false;
  Duration? _preview;

  void _start(double value) {
    _dragging = true;
    _resume = _resume || widget.player.value.isPlaying;
    if (_resume) unawaited(widget.player.pause());
  }

  void _finish() {
    setState(() => _preview = null);
    if (_resume) {
      _resume = false;
      unawaited(widget.onResume(widget.player));
    }
  }

  void _end(double milliseconds) {
    _dragging = false;
    // Most drags already delivered the final value in onChanged.
    if (_preview?.inMilliseconds != milliseconds.round()) {
      unawaited(_seek(milliseconds));
    } else if (!_seeking) {
      _finish();
    }
  }

  // Seek to the latest requested frame, even when the finger moves faster
  // than the decoder. A video paused before dragging stays paused.
  Future<void> _seek(double milliseconds) async {
    setState(() => _preview = Duration(milliseconds: milliseconds.round()));
    if (_seeking) return;
    _seeking = true;
    try {
      while (mounted) {
        final target = _preview!;
        await widget.player.seekTo(target);
        if (!mounted || target == _preview) break;
      }
    } finally {
      _seeking = false;
      if (mounted && !_dragging) _finish();
    }
  }

  String _time(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
        child: ValueListenableBuilder(
          valueListenable: widget.player,
          builder: (context, value, _) {
            final playing = value.isPlaying || _resume;
            final duration = value.duration;
            final position = _preview ?? value.position;
            final limit = duration.inMilliseconds.toDouble();
            final elapsed = position.inMilliseconds
                .clamp(0, duration.inMilliseconds)
                .toDouble();
            return Row(
              children: [
                AppPressFeedback(
                  child: IconButton(
                    tooltip: playing
                        ? appL10n.videoHintPause
                        : appL10n.videoHintResume,
                    onPressed: widget.onToggle,
                    style: IconButton.styleFrom(
                      splashFactory: NoSplash.splashFactory,
                      backgroundColor: colors.accent,
                      foregroundColor: AppColors.white,
                      fixedSize: const Size.square(44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.buttonRadius,
                        ),
                      ),
                    ),
                    icon: AnimatedSwitcher(
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        key: ValueKey(playing),
                        size: 26,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    label: appL10n.videoHintSeek,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackShape: const RoundedRectSliderTrackShape(),
                        trackHeight: _dragging ? 7 : 5,
                        activeTrackColor: colors.accent,
                        inactiveTrackColor: colors.secondaryText.withValues(
                          alpha: .32,
                        ),
                        thumbColor: colors.accent,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                          elevation: 0,
                          pressedElevation: 1,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 16,
                        ),
                        overlayColor: colors.accentSurface10,
                      ),
                      child: Slider(
                        min: 0,
                        max: limit,
                        value: elapsed,
                        onChangeStart: _start,
                        onChanged: _seek,
                        onChangeEnd: _end,
                        semanticFormatterCallback: (ms) =>
                            _time(Duration(milliseconds: ms.round())),
                      ),
                    ),
                  ),
                ),
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.25,
                  child: Text.rich(
                    TextSpan(
                      text: _time(position),
                      children: [
                        TextSpan(
                          text: ' / ${_time(duration)}',
                          style: TextStyle(
                            color: colors.secondaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
