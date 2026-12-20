import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/services/question_video_cache.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';
import 'package:pdd_app/presentation/widgets/question_video_scene.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/premium_paywall_sheet.dart';
import 'package:pdd_app/presentation/widgets/question_video_controls.dart';
import 'package:pdd_app/presentation/widgets/question_video_hint_button.dart';
import 'package:pdd_app/presentation/widgets/question_video_motion.dart';
import 'package:video_player/video_player.dart';

/// Keeps the current question mounted, including its answers and scroll position.
/// Only the active question can supply a play callback.
class QuestionVideoStage extends StatefulWidget {
  const QuestionVideoStage({
    super.key,
    required this.clip,
    required this.premium,
    required this.builder,
    this.cache,
    this.discovery,
    this.onOpen,
    this.onReturn,
    this.onClosed,
    this.onExit,
  });

  final QuestionVideoHint? clip;
  final QuestionVideoCache? cache;
  final Future<void>? discovery;
  final bool premium;
  final Widget Function(BuildContext, QuestionVideoAction? video) builder;
  final Future<void> Function()? onOpen;
  final void Function({required bool completed})? onReturn;
  final VoidCallback? onClosed;
  final ValueChanged<Object?>? onExit;

  @override
  State<QuestionVideoStage> createState() => _QuestionVideoStageState();
}

class _QuestionVideoStageState extends State<QuestionVideoStage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _travel = AnimationController(vsync: this);
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3360),
  );
  VideoPlayerController? _player;
  Timer? _loadLimit;
  bool _active = false;
  bool _closing = false;
  bool _dragging = false;
  bool _resume = false;
  bool _failed = false;
  bool _showingPaywall = false;
  bool _audioReady = false;
  bool _started = false;
  bool _interrupted = false;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_active || state == AppLifecycleState.resumed) return;
    _interrupted = true;
    _resume = false;
    final player = _player;
    if (player != null && player.value.isInitialized) unawaited(player.pause());
  }

  int _epoch = 0;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _warmUp();
  }

  @override
  void didUpdateWidget(QuestionVideoStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clip != oldWidget.clip || widget.premium != oldWidget.premium) {
      _reset();
      _warmUp();
    }
  }

  void _warmUp() {
    if (widget.clip == null || !widget.premium || _active) return;
    final dark = AppColors.of(context).isDark;
    for (final image in [
      QuestionVideoMotion.frame,
      QuestionVideoMotion.hand,
      QuestionVideoScene.studio(dark),
      QuestionVideoScene.poster,
    ]) {
      unawaited(precacheImage(image, context));
    }
    // Only keep one decoder, and never take audio focus before the tap.
    if (_player == null && !_loading) unawaited(_load());
  }

  void _release() {
    _epoch++;
    _loading = false;
    _loadLimit?.cancel();
    final old = _player;
    _player = null;
    if (old != null) {
      old.removeListener(_handlePlayback);
      unawaited(old.dispose());
    }
  }

  Future<void> _load() async {
    _release();
    _failed = false;
    final epoch = _epoch;
    final clip = widget.clip!;
    _loading = true;
    try {
      _loadLimit = Timer(const Duration(seconds: 15), _fail);
      final uri = await widget.cache!.source(clip);
      if (!mounted || epoch != _epoch) return;
      final player = uri.scheme == 'file'
          ? VideoPlayerController.file(File.fromUri(uri))
          : VideoPlayerController.networkUrl(uri);
      _player = player;
      await player.initialize();
      if (_player != player) return;
      _loading = false;
      _loadLimit?.cancel();
      player.addListener(_handlePlayback);
      if (!_active || _closing) return;
      setState(() {});
      await _play(player);
    } catch (_) {
      if (mounted && epoch == _epoch) _fail();
    }
  }

  void _fail() {
    _attempt++;
    _audioReady = false;
    _release();
    _sway.stop();
    _failed = true;
    if (mounted && _active && !_closing) setState(() {});
  }

  Future<void> _play(VideoPlayerController player) async {
    if (!mounted ||
        !_active ||
        !_audioReady ||
        _interrupted ||
        player.value.isPlaying ||
        _player != player ||
        _closing ||
        _dragging) {
      return;
    }
    try {
      await player.play();
      if (mounted && _player == player && !_closing) _started = true;
    } catch (_) {
      if (player == _player) _fail();
    }
  }

  void _handlePlayback() {
    if (!_active || _closing) return;
    final value = _player!.value;
    if (value.hasError) {
      _fail();
    } else if (value.isCompleted) {
      unawaited(_close(completed: true));
    } else if (!value.isPlaying) {
      _sway.stop();
    } else if (!_sway.isAnimating && !MediaQuery.disableAnimationsOf(context)) {
      _sway.repeat();
    }
  }

  Future<void> _open() async {
    final clip = widget.clip;
    if (_active ||
        clip == null ||
        _showingPaywall ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    if (!widget.premium) {
      _showingPaywall = true;
      try {
        final unlocked = await PremiumPaywallSheet.show(
          context,
          lockedFeature: appL10n.videoHintPremiumRequired,
          source: 'question_video',
        );
        if (!mounted || unlocked != true) return;
        // The provider must also confirm access for the current account.
        await WidgetsBinding.instance.endOfFrame;
        if (mounted && widget.premium && widget.discovery != null) {
          await widget.discovery;
          if (!mounted) return;
          await WidgetsBinding.instance.endOfFrame;
        }
        if (!mounted ||
            !widget.premium ||
            widget.clip?.id != clip.id ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
      } finally {
        _showingPaywall = false;
      }
    }
    HapticFeedbackHelper.tap();
    widget.cache?.focus(widget.clip);
    setState(() => _active = true);
    unawaited(_preparePlayback());
    if (MediaQuery.disableAnimationsOf(context)) {
      _travel.value = 1;
    } else {
      _travel.animateTo(
        1,
        duration: const Duration(milliseconds: 860),
        curve: const Cubic(.33, .02, .3, 1),
      );
    }
  }

  // Begin the visual transition immediately. Both the warm and cold decoder
  // must wait for the native narration queue to drain before starting sound.
  Future<void> _preparePlayback() async {
    final attempt = ++_attempt;
    _audioReady = false;
    _interrupted = false;
    _started = false;
    if (_player == null && !_loading) unawaited(_load());
    final stopVoice = widget.onOpen;
    if (stopVoice != null) {
      try {
        await stopVoice().timeout(const Duration(seconds: 2));
      } catch (_) {
        if (mounted && attempt == _attempt && !_closing) _fail();
        return;
      }
    }
    if (!mounted || attempt != _attempt || !_active || _closing) return;
    setState(() => _audioReady = true);
    final player = _player;
    if (player != null && player.value.isInitialized) {
      unawaited(_play(player));
    }
  }

  void _reset() {
    widget.cache?.focus(null);
    _attempt++;
    if (_active) widget.onClosed?.call();
    _audioReady = _started = _interrupted = false;
    _release();
    _travel.reset();
    _sway.reset();
    _active = _dragging = _closing = _failed = false;
  }

  Future<void> _close({bool completed = false}) async {
    if (!_active || _closing) return;
    _closing = true;
    _attempt++;
    if (_started && !_failed && widget.premium) {
      widget.onReturn?.call(completed: completed && !_interrupted);
    }
    _sway.stop();
    final current = _player;
    if (current != null && current.value.isInitialized) {
      unawaited(current.pause());
    }
    try {
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _travel
            .animateBack(
              0,
              duration: Duration(milliseconds: (680 * _travel.value).round()),
              curve: const Cubic(.38, .02, .23, 1),
            )
            .orCancel;
      }
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    setState(_reset);
    _warmUp();
  }

  void _toggle() {
    final player = _player;
    if (_closing ||
        !_audioReady ||
        player == null ||
        !player.value.isInitialized) {
      return;
    }
    _interrupted = false;
    if (player.value.isPlaying) {
      unawaited(player.pause());
    } else {
      unawaited(_play(player));
    }
  }

  void _startDrag(DragStartDetails details) {
    if (!_travel.isCompleted || _closing) return;
    _dragging = true;
    _resume =
        !_audioReady ||
        _player?.value.isInitialized != true ||
        _player!.value.isPlaying;
    if (_resume) unawaited(_player?.pause());
  }

  void _drag(DragUpdateDetails details) {
    if (!_dragging || _closing) return;
    final distance = MediaQuery.sizeOf(context).height * .48;
    _travel.value = (_travel.value - details.delta.dy / distance).clamp(
      .0,
      1.0,
    );
  }

  void _endDrag([DragEndDetails? details]) {
    if (!_dragging || _closing) return;
    _dragging = false;
    if (details != null &&
        (_travel.value < .68 || (details.primaryVelocity ?? 0) > 680)) {
      unawaited(_close());
      return;
    }
    _travel.animateTo(
      1,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
    final player = _player;
    if (_resume && player != null && player.value.isInitialized) {
      unawaited(_play(player));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _attempt++;
    _release();
    _sway.dispose();
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final ready = _audioReady && player != null && player.value.isInitialized;
    final canDrag = _active && !MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: !_active && widget.onExit == null,
      onPopInvokedWithResult: (bool popped, Object? result) {
        if (popped) return;
        if (_active) {
          unawaited(_close());
        } else {
          widget.onExit?.call(result);
        }
      },
      child: CallbackShortcuts(
        bindings: {
          if (_active) ...{
            const SingleActivator(LogicalKeyboardKey.escape): _close,
            const SingleActivator(LogicalKeyboardKey.space): _toggle,
          },
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _active ? _toggle : null,
          onVerticalDragStart: canDrag ? _startDrag : null,
          onVerticalDragUpdate: canDrag ? _drag : null,
          onVerticalDragEnd: canDrag ? _endDrag : null,
          onVerticalDragCancel: canDrag ? _endDrag : null,
          child: QuestionVideoMotion(
            travel: _travel,
            sway: _sway,
            scene: !_active
                ? null
                : QuestionVideoScene(
                    clip: widget.clip!,
                    dark: AppColors.of(context).isDark,
                    player: ready ? player : null,
                  ),
            controls: !_active
                ? null
                : QuestionVideoControls(
                    player: ready ? player : null,
                    failed: _failed,
                    onToggle: _toggle,
                    onResume: _play,
                    onClose: _close,
                    onRetry: () {
                      if (_closing || !_failed) return;
                      unawaited(_preparePlayback());
                      setState(() {});
                    },
                  ),
            child: ExcludeFocus(
              excluding: _active,
              child: ExcludeSemantics(
                excluding: _active,
                child: IgnorePointer(
                  ignoring: _active,
                  child: RepaintBoundary(
                    child: widget.builder(
                      context,
                      widget.clip == null
                          ? null
                          : (locked: !widget.premium, onTap: _open),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
