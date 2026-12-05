import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_ui/pdd_ui.dart';
import 'package:pdd_ui/result_stage.dart';

import '../catalog.dart';
import '../l10n/gen/serbia_strings.dart';
import '../ui/controller.dart';
import '../ui/sign_graphic.dart';
import '../ui/theme.dart';
import 'engine.dart';
import 'game_hud.dart';
import 'game_feedback.dart';
import 'road_signs_grid.dart';
import 'road_signs_question.dart';
import 'swipe_card_view.dart';

class SerbiaSignGameRound extends StatefulWidget {
  const SerbiaSignGameRound({
    super.key,
    required this.controller,
    required this.mode,
    this.group,
    this.random,
    this.now,
  });

  final SerbiaController controller;
  final SerbiaGameMode mode;
  final String? group;
  final math.Random? random;
  final DateTime Function()? now;

  @override
  State<SerbiaSignGameRound> createState() => _SerbiaSignGameRoundState();
}

class _SerbiaSignGameRoundState extends State<SerbiaSignGameRound> {
  late final _engine = SerbiaGamesEngine(
    widget.controller.catalog.signs,
    random: widget.random,
  );
  late final _now = widget.now ?? DateTime.now;
  late List<SerbiaGameQuestion> _deck;
  late SerbiaGameScore _score;
  late DateTime _deadline;
  late int _previousBest;
  late int _seconds;
  final _cardController = SwipeCardController();
  int _lastPoints = 0;
  final _mistakes = <({SerbiaGameQuestion question, int selection})>[];
  Timer? _timer;
  Timer? _advance;
  int _cursor = 0;
  int? _selection;
  bool _gestureDemonstrated = false;
  bool _ended = false;
  bool _saving = false;
  bool _saveFailed = false;

  bool get _cards => widget.mode == SerbiaGameMode.signCards;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  void _startRound() {
    _timer?.cancel();
    _advance?.cancel();
    _cardController.lean.value = 0;
    _cardController.reveal.value = 0;
    _deck = _engine.buildDeck(widget.mode, group: widget.group);
    _score = SerbiaGameScore();
    _deadline = _now().add(
      const Duration(seconds: SerbiaGameScore.roundSeconds),
    );
    _previousBest =
        widget.controller.progress.games[widget.mode.name]?.bestScore ?? 0;
    _seconds = SerbiaGameScore.roundSeconds;
    _cursor = 0;
    _selection = null;
    _lastPoints = 0;
    _ended = false;
    _saving = false;
    _saveFailed = false;
    _mistakes.clear();
    if (_deck.isNotEmpty) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 200),
        (_) => _checkTime(),
      );
    }
  }

  void _checkTime() {
    final left = _deadline.difference(_now()).inMilliseconds;
    final seconds = ((left + 999) ~/ 1000).clamp(
      0,
      SerbiaGameScore.roundSeconds,
    );
    if (seconds != _seconds) setState(() => _seconds = seconds);
    if (seconds == 0 && _selection == null) _finish();
  }

  void _answer(int selection) {
    if (_ended || _selection != null) return;
    _checkTime();
    if (_ended) return;
    final question = _deck[_cursor];
    final correct = selection == question.correctIndex;
    widget.controller.feedback(correct: correct);
    setState(() {
      _selection = selection;
      _lastPoints = _score.record(correct);
      if (!correct) _mistakes.add((question: question, selection: selection));
    });
    if (!_cards) {
      final delay = Duration(milliseconds: correct ? 450 : 800);
      _advance = Timer(delay, _advanceQuestion);
    }
  }

  void _advanceQuestion() {
    if (!mounted || _ended) return;
    if (_score.lives == 0 || _seconds == 0) {
      _finish();
      return;
    }
    if (_cursor + 1 == _deck.length) {
      _deck.addAll(
        _engine.buildDeck(
          widget.mode,
          group: widget.group,
          previousSignNumber: _deck.last.target.number,
        ),
      );
    }
    if (_cursor + 1 == _deck.length) {
      _finish();
      return;
    }
    setState(() {
      _cursor++;
      _selection = null;
    });
  }

  void _finish() {
    if (_ended) return;
    _timer?.cancel();
    _advance?.cancel();
    setState(() => _ended = true);
    unawaited(_saveScore());
  }

  Future<void> _saveScore() async {
    if (_saving || _score.answered == 0) return;
    final score = _score.score;
    final combo = _score.bestCombo;
    if (mounted) {
      setState(() {
        _saving = true;
        _saveFailed = false;
      });
    }
    try {
      await widget.controller.store.recordGameScore(
        widget.mode.name,
        score: score,
        combo: combo,
      );
      await widget.controller.refresh();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _advance?.cancel();
    _cardController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped && !_ended) unawaited(_saveScore());
      },
      child: Scaffold(
        appBar: _deck.isEmpty
            ? AppBar(title: Text(widget.mode.title(strings)))
            : null,
        body: _ended
            ? _result(strings)
            : SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: _cards ? 720 : 960),
                    child: _deck.isEmpty
                        ? EmptyState(
                            icon: Icons.style_outlined,
                            title: strings.gameNoSigns,
                          )
                        : _playing(strings),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _playing(SerbiaStrings strings) {
    final question = _deck[_cursor];
    final colors = AppColors.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenPadding,
          ),
          child: SerbiaGameHud(
            score: _score,
            seconds: _seconds,
            onExit: () => Navigator.of(context).pop(),
          ),
        ),
        if (_cards) ...[
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                AppDimensions.spacingXL,
                AppDimensions.screenPadding,
                AppDimensions.spacingXXXL,
              ),
              child: _cardStack(strings, question),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              0,
              AppDimensions.screenPadding,
              AppDimensions.spacingXL,
            ),
            child: IgnorePointer(
              ignoring: _selection != null,
              child: ValueListenableBuilder<double>(
                valueListenable: _cardController.lean,
                builder: (context, lean, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GameRoundButton(
                      key: const ValueKey('game-swipe-no'),
                      icon: Icons.close_rounded,
                      label: strings.gameNo,
                      color: colors.red,
                      emphasis: math.max(0, -lean),
                      onTap: _cardController.swipeLeft,
                    ),
                    GameRoundButton(
                      key: const ValueKey('game-swipe-yes'),
                      icon: Icons.check_rounded,
                      label: strings.gameYes,
                      color: colors.isDark
                          ? colors.green
                          : const Color(0xFF15965C),
                      emphasis: math.max(0, lean),
                      onTap: _cardController.swipeRight,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ] else
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPadding,
              ),
              child: RoadSignsQuestion(
                key: ValueKey(_cursor),
                prompt: strings.gameQuizPrompt(question.promptTitle),
                grid: RoadSignsGrid(
                  options: question.options,
                  onSelectOption: _answer,
                  isEnabled: _selection == null,
                  selectedIndex: _selection,
                  correctIndex: question.correctIndex,
                  isCorrect: _selection == null
                      ? null
                      : _selection == question.correctIndex,
                ),
                feedback: _selection == null
                    ? null
                    : _quizFeedback(strings, question),
              ),
            ),
          ),
      ],
    );
  }

  SignSwipeCard _makeCard(SerbiaStrings strings, SerbiaGameQuestion question) =>
      SignSwipeCard(
        sign: question.target,
        prompt: strings.gameCardPrompt(question.promptTitle),
        isCorrect: question.correctIndex == 1,
        leftActionLabel: strings.gameNo,
        rightActionLabel: strings.gameYes,
      );

  Widget _cardStack(SerbiaStrings strings, SerbiaGameQuestion question) {
    final next = _cursor + 1 < _deck.length ? _deck[_cursor + 1] : null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 520),
        child: Stack(
          key: const ValueKey('sign-swipe-stack'),
          fit: StackFit.expand,
          children: [
            if (next != null)
              TweenAnimationBuilder<double>(
                key: ValueKey('sign-swipe-deck-${_cursor + 1}'),
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.scale(scale: .96 + .04 * t, child: child),
                ),
                child: SignDeckCard(
                  card: _makeCard(strings, next),
                  reveal: _cardController.reveal,
                ),
              ),
            SwipeCardView(
              key: ValueKey('sign-swipe-card-$_cursor'),
              controller: _cardController,
              card: _makeCard(strings, question),
              animateIn: _cursor == 0,
              teach: _cursor == 0 && !_gestureDemonstrated,
              enabled: !_ended,
              onAnswered: (answer) {
                _gestureDemonstrated = true;
                _answer(answer ? 1 : 0);
              },
              onSwiped: (_) => _advanceQuestion(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quizFeedback(SerbiaStrings strings, SerbiaGameQuestion question) {
    final correct = _selection == question.correctIndex;
    final colors = AppColors.of(context);
    return Center(
      child: Semantics(
        liveRegion: correct,
        child: Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: correct ? colors.greenLight : colors.redLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: correct
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: colors.green,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${strings.correct} · +${strings.points(_lastPoints)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                  ],
                )
              : GameLifeLossBadge(key: ValueKey('life-loss-$_cursor')),
        ),
      ),
    );
  }

  Widget _result(SerbiaStrings strings) {
    final record = !_saving && !_saveFailed && _score.score > _previousBest;
    final background = _score.score > 0
        ? ResultStage.success
        : ResultStage.failure;
    final title = _seconds == 0
        ? strings.timeExpired
        : _score.lives == 0
        ? strings.gameOutOfLives
        : strings.gameResult;
    return ResultStage(
      background: background,
      title: title,
      emblem: _GameEmblem(
        mode: widget.mode,
        signs: widget.controller.catalog.signs.values.expand((group) => group),
      ),
      badge: ResultBadge(
        value: _score.score,
        color: Colors.white,
        foreground: background,
        icon: Icons.star_rounded,
        semanticsLabel: strings.points(_score.score),
      ),
      caption: record ? strings.gameNewBest : null,
      captionStrong: record,
      stats: [
        ResultStat(
          strings.correct,
          strings.scoreValue(_score.correct, _score.answered),
        ),
        ResultStat(strings.gameCombo, '×${_score.bestCombo}'),
        ResultStat(
          strings.gameBest,
          '${record ? _score.score : _previousBest}',
        ),
      ],
      actions: [
        if (_mistakes.isNotEmpty)
          ResultButton(
            label: strings.gameReviewMistakes,
            primary: false,
            icon: Icons.fact_check_outlined,
            onPressed: _showMistakes,
          ),
        if (_saveFailed) ...[
          Text(
            strings.saveError,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
          ResultButton(
            label: strings.retry,
            primary: false,
            onPressed: _saveScore,
          ),
        ],
        ResultButton(
          label: strings.gameReplay,
          primary: true,
          accent: background,
          icon: Icons.refresh_rounded,
          onPressed: () {
            if (!_saving) setState(_startRound);
          },
        ),
      ],
      onClose: () => Navigator.of(context).pop(),
      closeTooltip: strings.close,
    );
  }

  void _showMistakes() {
    final strings = SerbiaStrings.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .82,
          child: PageList(
            children: [
              PageTitle(strings.gameReviewMistakes),
              const SizedBox(height: 14),
              for (final (question: question, selection: selection)
                  in _mistakes) ...[
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SerbiaSignGraphic(question.target, size: 50),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              question.target.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_cards) ...[
                        Text(strings.gameCardPrompt(question.promptTitle)),
                        Text(
                          '${strings.correctAnswer} · ${question.correctIndex == 1 ? strings.gameYes : strings.gameNo}',
                        ),
                      ] else
                        Text(
                          '${strings.yourAnswer} · ${question.options[selection].title}',
                        ),
                      if (question.target.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(question.target.description),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GameEmblem extends StatelessWidget {
  const _GameEmblem({required this.mode, required this.signs});
  final SerbiaGameMode mode;
  final Iterable<SerbiaSign> signs;

  @override
  Widget build(BuildContext context) {
    final byNumber = {for (final sign in signs) sign.number: sign};
    final poses = mode == SerbiaGameMode.signCards
        ? const [
            (number: 'II-1', x: -.65, y: .07, turn: -.2, scale: .58),
            (number: 'II-4', x: .65, y: .07, turn: .2, scale: .58),
            (number: 'II-2', x: 0.0, y: 0.0, turn: 0.0, scale: .76),
          ]
        : const [
            (number: 'III-3', x: -.25, y: -.25, turn: -.08, scale: .49),
            (number: 'II-1', x: .25, y: -.23, turn: .08, scale: .49),
            (number: 'II-4', x: -.23, y: .26, turn: .06, scale: .49),
            (number: 'III-6', x: .25, y: .23, turn: -.06, scale: .49),
          ];
    return LayoutBuilder(
      builder: (context, box) {
        final size = math
            .min(box.maxHeight * .74, box.maxWidth * .42)
            .clamp(72.0, 170.0);
        return Stack(
          alignment: Alignment.center,
          children: [
            for (final pose in poses)
              if (byNumber[pose.number] case final sign?)
                Transform.translate(
                  offset: Offset(pose.x * size, pose.y * size),
                  child: Transform.rotate(
                    angle: pose.turn,
                    child: SerbiaSignGraphic(sign, size: pose.scale * size),
                  ),
                ),
          ],
        );
      },
    );
  }
}

extension SerbiaGameTitle on SerbiaGameMode {
  String title(SerbiaStrings strings) => switch (this) {
    SerbiaGameMode.signCards => strings.gameCards,
    SerbiaGameMode.roadSigns => strings.gameRoadSigns,
  };

  String get cover => switch (this) {
    SerbiaGameMode.signCards => 'assets/images/games/hub_signs.webp',
    SerbiaGameMode.roadSigns => 'assets/images/games/hub_road_signs.webp',
  };
}
