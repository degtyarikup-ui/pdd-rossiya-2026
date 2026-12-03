import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pdd_ui/exam_hero.dart';
import 'package:pdd_ui/question_content_layout.dart';
import 'package:pdd_ui/result_stage.dart';
import 'package:pdd_ui/study_answer_option.dart';

import '../catalog.dart';
import '../l10n/gen/serbia_strings.dart';
import '../ui/controller.dart';
import '../ui/question_image.dart';
import '../ui/theme.dart';
import 'engine.dart';
import 'game_hud.dart';

const serbiaQuestionQuizRecord = 'questionQuiz';

List<SerbiaQuestion> buildSerbiaQuestionQuizDeck(
  SerbiaCatalog catalog, {
  Random? random,
}) {
  final deck = [...catalog.questions]..shuffle(random);
  return List.unmodifiable(deck);
}

class SerbiaQuestionQuiz extends StatefulWidget {
  const SerbiaQuestionQuiz({
    super.key,
    required this.controller,
    this.random,
    this.now,
  });

  final SerbiaController controller;
  final Random? random;
  final DateTime Function()? now;

  @override
  State<SerbiaQuestionQuiz> createState() => _SerbiaQuestionQuizState();
}

class _SerbiaQuestionQuizState extends State<SerbiaQuestionQuiz>
    with WidgetsBindingObserver {
  late final _now = widget.now ?? DateTime.now;
  late SerbiaGameScore _score;
  late List<SerbiaQuestion> _deck;
  late DateTime _deadline;
  late int _previousBest;
  late int _seconds;
  final _draft = <int>{};
  final _mistakes = <SerbiaQuestion>[];
  String _number = '';
  int _cursor = 0;
  SerbiaAnswerSelection? _response;
  DateTime? _advanceAt;
  DateTime? _pausedAt;
  Timer? _timer;
  bool _ended = false;
  bool _manualPause = false;
  bool _background = false;
  bool _saving = false;
  bool _saveFailed = false;
  bool _saved = false;

  bool get _paused => _manualPause || _background;
  SerbiaQuestion get _question => _deck[_cursor];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _setPause(background: state != AppLifecycleState.resumed);
  }

  void _start() {
    _timer?.cancel();
    _deck = buildSerbiaQuestionQuizDeck(
      widget.controller.catalog,
      random: widget.random,
    );
    _score = SerbiaGameScore();
    _previousBest =
        widget.controller.progress.games[serbiaQuestionQuizRecord]?.bestScore ??
        0;
    _seconds = SerbiaGameScore.roundSeconds;
    _deadline = _now().add(
      const Duration(seconds: SerbiaGameScore.roundSeconds),
    );
    _cursor = 0;
    _manualPause = false;
    _pausedAt = _paused ? _now() : null;
    _ended = false;
    _saving = false;
    _saveFailed = false;
    _saved = false;
    _mistakes.clear();
    _clearAnswer();
    if (!_paused && _deck.isNotEmpty) _startTimer();
  }

  void _clearAnswer() {
    _draft.clear();
    _number = '';
    _response = null;
    _advanceAt = null;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(milliseconds: 125), (_) => _tick());
  }

  void _setPause({bool? manual, bool? background}) {
    final wasPaused = _paused;
    _manualPause = manual ?? _manualPause;
    _background = background ?? _background;
    if (!mounted || _ended || _deck.isEmpty || wasPaused == _paused) return;

    final at = _now();
    if (_paused) {
      _pausedAt = at;
      _timer?.cancel();
    } else {
      final stoppedFor = at.difference(_pausedAt ?? at);
      _deadline = _deadline.add(stoppedFor);
      if (_advanceAt case final advance?) _advanceAt = advance.add(stoppedFor);
      _pausedAt = null;
      _startTimer();
    }
    setState(() {});
  }

  void _tick() {
    if (!mounted || _paused || _ended) return;
    final at = _now();
    final remainder = _deadline.difference(at).inMilliseconds;
    final seconds = ((remainder + 999) ~/ 1000).clamp(
      0,
      SerbiaGameScore.roundSeconds,
    );
    if (seconds != _seconds) setState(() => _seconds = seconds);
    final advance = _advanceAt;
    if (advance != null && !at.isBefore(advance)) {
      if (_seconds == 0 || _score.lives == 0 || _cursor + 1 == _deck.length) {
        _finish();
      } else {
        setState(() {
          _cursor++;
          _clearAnswer();
        });
      }
    } else if (_seconds == 0 && advance == null) {
      _finish();
    }
  }

  void _choose(int index) {
    if (_response != null || _ended || _paused) return;
    if (_question.kind == SerbiaQuestionKind.multipleChoice) {
      setState(() {
        if (!_draft.remove(index)) _draft.add(index);
      });
    } else {
      _submit(SerbiaAnswerSelection(indexes: [index]));
    }
  }

  void _submit(SerbiaAnswerSelection selection) {
    if (_response != null || _ended || _paused) return;
    _tick();
    if (_ended || !_question.accepts(selection)) return;
    final at = _now();
    if (!at.isBefore(_deadline)) {
      setState(() => _seconds = 0);
      _finish();
      return;
    }
    final correct = _question.isCorrect(selection);
    setState(() {
      _response = selection;
      _score.record(correct);
      if (!correct) _mistakes.add(_question);
      _advanceAt = at.add(Duration(milliseconds: correct ? 550 : 1100));
    });
    widget.controller.feedback(correct: correct);
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _finish() {
    if (_ended) return;
    _timer?.cancel();
    setState(() => _ended = true);
    unawaited(_saveScore());
  }

  Future<void> _saveScore() async {
    if (_saving || _saved || _score.answered == 0) return;
    final controller = widget.controller;
    _saving = true;
    if (mounted) setState(() => _saveFailed = false);
    try {
      await controller.store.recordGameScore(
        serbiaQuestionQuizRecord,
        score: _score.score,
        combo: _score.bestCombo,
      );
      _saved = true;
      await controller.refresh();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      _saving = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped && !_ended) unawaited(_saveScore());
      },
      child: Scaffold(
        body: _ended
            ? _result(strings)
            : SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: _deck.isEmpty
                        ? EmptyState(
                            icon: Icons.quiz_outlined,
                            title: strings.feedEmpty,
                          )
                        : _playing(strings),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _playing(SerbiaStrings strings) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SerbiaGameHud(
                  score: _score,
                  seconds: _seconds,
                  onExit: Navigator.of(context).pop,
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: _paused ? strings.resume : strings.gamePause,
                onPressed: () => _setPause(manual: !_manualPause),
                icon: Icon(
                  _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _paused
              ? Center(
                  child: EmptyState(
                    icon: Icons.pause_circle_outline_rounded,
                    title: strings.gamePaused,
                    action: FilledButton(
                      onPressed: () => _setPause(manual: false),
                      child: Text(strings.resume),
                    ),
                  ),
                )
              : _questionCard(strings),
        ),
      ],
    );
  }

  Widget _questionCard(SerbiaStrings strings) {
    final question = _question;
    final response = _response;
    final selected = response?.indexes ?? _draft;
    final multiple = question.kind == SerbiaQuestionKind.multipleChoice;
    final numeric = question.kind == SerbiaQuestionKind.numeric;
    final draft = numeric
        ? SerbiaAnswerSelection(number: _number)
        : SerbiaAnswerSelection(indexes: _draft);
    return QuestionContentLayout(
      key: ValueKey(question.id),
      pageIndex: _cursor,
      image: question.imageAsset == null
          ? null
          : SerbiaQuestionImage(
              path: question.imageAsset!,
              height: 174,
              enabled: !_paused && !_ended,
              onViewerChanged: (open) {
                if (mounted) _setPause(manual: open);
              },
            ),
      question: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.question,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          if (multiple) Text(strings.chooseSeveral),
        ],
      ),
      answers: [
        if (numeric)
          TextFormField(
            initialValue: _number,
            readOnly: response != null,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (value) => setState(() => _number = value),
            decoration: InputDecoration(labelText: strings.inputNumber),
          )
        else
          for (final (index, option) in question.answers.indexed) ...[
            StudyAnswerOption(
              index: index,
              text: option.text,
              isSelected: selected.contains(index),
              isAnswered: response != null,
              isCorrect: option.correct,
              multiple: multiple,
              onTap: response == null ? () => _choose(index) : null,
            ),
            const SizedBox(height: 8),
          ],
        if ((multiple || numeric) && response == null) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: question.accepts(draft) ? () => _submit(draft) : null,
            child: Text(strings.confirm),
          ),
        ],
      ],
      explanation: [
        if (question.numericAnswer case final answer? when response != null)
          Text('${strings.correctAnswer} · $answer'),
      ],
      bottomSpace: 12,
    );
  }

  Widget _result(SerbiaStrings strings) {
    final record = _saved && _score.score > _previousBest;
    final background = _score.score > 0
        ? ResultStage.success
        : ResultStage.failure;
    return ResultStage(
      background: background,
      title: _seconds == 0
          ? strings.timeExpired
          : (_score.lives == 0 ? strings.gameOutOfLives : strings.gameResult),
      emblem: const SizedBox.square(
        dimension: 132,
        child: PddExamHeroArtwork(concept: ExamCardConcept.answerSheet),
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
            onPressed: () => _showMistakes(strings),
          ),
        if (_saveFailed)
          ResultButton(
            label: strings.retry,
            primary: false,
            onPressed: _saveScore,
          ),
        ResultButton(
          label: strings.gameReplay,
          primary: true,
          accent: background,
          icon: Icons.refresh_rounded,
          onPressed: () {
            if (!_saving) setState(_start);
          },
        ),
      ],
      onClose: Navigator.of(context).pop,
      closeTooltip: strings.close,
    );
  }

  Future<void> _showMistakes(SerbiaStrings strings) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .82,
          child: PageList(
            children: [
              PageTitle(strings.gameReviewMistakes),
              const SizedBox(height: 12),
              for (final question in _mistakes) ...[
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question.question,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (question.imageAsset case final path?)
                        Image.asset(path, height: 100, fit: BoxFit.contain),
                      const SizedBox(height: 7),
                      Text(strings.correctAnswer),
                      if (question.numericAnswer case final answer?)
                        Text(answer)
                      else
                        for (final answer in question.answers.where(
                          (answer) => answer.correct,
                        ))
                          Text('• ${answer.text}'),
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
