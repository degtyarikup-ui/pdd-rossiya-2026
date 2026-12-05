import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';

import 'package:pdd_ui/app_chrome_icon_button.dart';
import 'package:pdd_ui/question_content_layout.dart';
import 'package:pdd_ui/question_number_chip.dart';
import 'package:pdd_ui/study_answer_option.dart';
import 'package:pdd_ui/result_stage.dart';

import '../catalog.dart';
import '../exam.dart';
import '../l10n/gen/serbia_strings.dart';
import '../platform.dart';
import '../progress.dart';
import 'controller.dart';
import 'question_image.dart';
import 'theme.dart';

Future<void> openStudy(
  BuildContext context,
  SerbiaController controller, {
  required String title,
  required List<SerbiaQuestion> questions,
  int firstIndex = 0,
  int? ticketNumber,
}) async {
  if (questions.isEmpty || !await _replaceActive(context, controller)) return;
  if (!context.mounted) return;
  await _pushQuiz(
    context,
    _QuizPage(
      controller: controller,
      title: title,
      questions: questions,
      firstIndex: firstIndex,
      ticketNumber: ticketNumber,
    ),
    initial: SerbiaSession(
      questionIds: questions.map((question) => question.id).toList(),
      title: title,
      index: firstIndex,
      ticketNumber: ticketNumber,
      savedAt: controller.now(),
    ),
  );
}

Future<void> openExamIntro(
  BuildContext context,
  SerbiaController controller,
) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) {
        final strings = SerbiaStrings.of(context);
        final canStart =
            controller.catalog.questions.length >=
            SerbiaExam.practiceQuestionCount;
        return Scaffold(
          appBar: AppBar(title: Text(strings.practiceExam)),
          body: PageList(
            maxWidth: 620,
            children: [
              Panel(
                color: context.colors.lightAccent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 38,
                      color: context.scheme.primary,
                    ),
                    const SizedBox(height: 13),
                    Text(
                      strings.practiceExam,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(strings.examIntro),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              IconTile(
                icon: Icons.lightbulb_outline_rounded,
                title: strings.questionCount(SerbiaExam.practiceQuestionCount),
                subtitle: strings.realExamFormat,
              ),
              const SizedBox(height: 15),
              FilledButton(
                onPressed: !canStart
                    ? null
                    : () async {
                        if (!await _replaceActive(context, controller) ||
                            !context.mounted) {
                          return;
                        }
                        final exam = SerbiaExam.practice(
                          controller.catalog,
                          startedAt: controller.now(),
                        );
                        await _pushQuiz(
                          context,
                          _QuizPage(
                            controller: controller,
                            title: strings.practiceExam,
                            questions: exam.questions,
                            exam: exam,
                          ),
                          replacement: true,
                          initial: SerbiaSession(
                            questionIds: exam.questions
                                .map((question) => question.id)
                                .toList(),
                            title: strings.practiceExam,
                            kind: 'exam',
                            remainingSeconds: exam.duration.inSeconds,
                            totalSeconds: exam.duration.inSeconds,
                            savedAt: exam.startedAt,
                            startedAt: exam.startedAt,
                            deadline: exam.deadline,
                          ),
                        );
                      },
                child: Text(strings.startExam),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> resumeStudy(
  BuildContext context,
  SerbiaController controller,
  SerbiaSession saved,
) async {
  final strings = SerbiaStrings.of(context);
  final questions = <SerbiaQuestion>[];
  final selections = <String, SerbiaAnswerSelection>{};
  final visited = <String>{};
  var firstIndex = 0;

  for (final (index, id) in saved.questionIds.indexed) {
    final question = controller.catalog.questionById[id];
    if (question == null || !visited.add(id)) continue;
    if (index <= saved.index) firstIndex = questions.length;
    questions.add(question);
    final rawIndexes = index < saved.answers.length
        ? saved.answers[index]
        : null;
    final number = index < saved.numericAnswers.length
        ? saved.numericAnswers[index]
        : null;
    final selection = SerbiaAnswerSelection(
      indexes: rawIndexes ?? const [],
      number: number,
    );
    if (question.accepts(selection)) selections[id] = selection;
  }

  final isExam = saved.kind == 'exam';
  if (questions.isEmpty ||
      (isExam && questions.length != saved.questionIds.length)) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(strings.sessionUnavailable)));
    return;
  }

  SerbiaExam? exam;
  SerbiaSession? initial;
  if (isExam) {
    final now = controller.now();
    final total = Duration(
      seconds: saved.totalSeconds ?? SerbiaExam.standardDuration.inSeconds,
    );
    final referenceTime =
        saved.deadline ??
        now.add(Duration(seconds: saved.remainingSeconds ?? total.inSeconds));
    final startedAt = saved.startedAt ?? referenceTime.subtract(total);
    final duration = referenceTime.difference(startedAt);
    exam = SerbiaExam(
      questions: questions,
      startedAt: startedAt,
      duration: duration > Duration.zero
          ? duration
          : SerbiaExam.standardDuration,
    );
    for (final entry in selections.entries) {
      exam.answer(entry.key, entry.value, now: exam.startedAt);
    }
    if (saved.deadline == null) {
      initial = SerbiaSession(
        kind: 'exam',
        questionIds: saved.questionIds,
        index: firstIndex,
        title: saved.title,
        answers: saved.answers,
        numericAnswers: saved.numericAnswers,
        remainingSeconds: exam.remainingAt(now).inSeconds,
        totalSeconds: exam.duration.inSeconds,
        savedAt: now,
        deadline: exam.deadline,
        startedAt: exam.startedAt,
      );
    }
  }

  await _pushQuiz(
    context,
    _QuizPage(
      controller: controller,
      title: saved.title.isEmpty
          ? (isExam ? strings.practiceExam : strings.study)
          : saved.title,
      questions: questions,
      ticketNumber: isExam
          ? null
          : saved.ticketNumber ??
                _legacyTicketNumber(saved, controller.catalog.tickets, strings),
      initialAttempts: selections,
      firstIndex: firstIndex,
      exam: exam,
    ),
    initial: initial,
  );
}

int? _legacyTicketNumber(
  SerbiaSession saved,
  Iterable<SerbiaTicket> tickets,
  SerbiaStrings strings,
) {
  // The old ticket route saved its title and ordered IDs in a generic session.
  final title = saved.title.trim().toLowerCase();
  for (final ticket in tickets) {
    if (title == strings.testNumber(ticket.number).toLowerCase() &&
        listEquals(saved.questionIds, [
          for (final question in ticket.questions) question.id,
        ])) {
      return ticket.number;
    }
  }
  return null;
}

Future<void> _pushQuiz(
  BuildContext context,
  _QuizPage page, {
  SerbiaSession? initial,
  bool replacement = false,
}) => page.controller.openQuiz(() async {
  if (initial != null) {
    try {
      await page.controller.store.saveSession(initial);
      await page.controller.refresh();
    } catch (_) {
      if (context.mounted) _saveError(context);
      return;
    }
  }
  if (!context.mounted) return;
  final route = MaterialPageRoute<void>(builder: (_) => page);
  if (replacement) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
  }
  await page.controller.refresh();
});

Future<bool> _replaceActive(
  BuildContext context,
  SerbiaController controller,
) async {
  if (controller.progress.session == null) return true;
  final strings = SerbiaStrings.of(context);
  final replace = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(strings.replaceSessionTitle),
      content: Text(strings.replaceSessionBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(strings.startNew),
        ),
      ],
    ),
  );
  return replace == true;
}

void _saveError(BuildContext context) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(SerbiaStrings.of(context).saveError)));

class _QuizPage extends StatefulWidget {
  const _QuizPage({
    required this.controller,
    required this.title,
    required this.questions,
    this.ticketNumber,
    this.exam,
    this.firstIndex = 0,
    this.initialAttempts = const {},
  });

  final SerbiaController controller;
  final String title;
  final List<SerbiaQuestion> questions;
  final int? ticketNumber;
  final SerbiaExam? exam;
  final int firstIndex;
  final Map<String, SerbiaAnswerSelection> initialAttempts;

  @override
  State<_QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<_QuizPage> {
  late final Map<String, SerbiaAnswerSelection> _attempts = {
    ...widget.initialAttempts,
  };
  late int _index = widget.firstIndex;
  final _number = TextEditingController();
  final _numbers = ScrollController();
  final _selected = <int>{};
  Timer? _timer;
  bool _busy = false;
  bool _finishing = false;
  bool _persistedResult = false;
  bool _finishDialogOpen = false;
  bool _imageOpen = false;
  bool _playingVoice = false;
  int _voiceRequest = 0;
  bool _timedOut = false;
  bool _autoFinishAttempted = false;

  SerbiaQuestion get _question => widget.questions[_index];
  SerbiaExam? get _exam => widget.exam;
  SerbiaController get _controller => widget.controller;
  bool get _inExam => _exam != null;
  bool get _reviewingQuestion =>
      !_inExam && _attempts.containsKey(_question.id);
  bool get _lastQuestion => _index + 1 == widget.questions.length;
  bool get _needsConfirm =>
      _controller.progress.settings.confirmAnswerEnabled ||
      _question.kind != SerbiaQuestionKind.singleChoice;
  SerbiaAnswerSelection get _selection =>
      _question.kind == SerbiaQuestionKind.numeric
      ? SerbiaAnswerSelection(number: _number.text.trim())
      : SerbiaAnswerSelection(indexes: _selected);

  @override
  void initState() {
    super.initState();
    _restoreSelection();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _followActiveChip();
      _checkTime();
    });
    if (_inExam) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 300),
        (_) => _checkTime(),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopVoice();
    _number.dispose();
    _numbers.dispose();
    super.dispose();
  }

  void _checkTime() {
    final exam = _exam;
    if (!mounted ||
        exam == null ||
        _finishing ||
        _persistedResult ||
        _autoFinishAttempted) {
      return;
    }
    if (exam.isExpiredAt(_controller.now())) {
      _timedOut = true;
      if (_imageOpen || _finishDialogOpen) {
        final quizRoute = ModalRoute.of(context);
        if (quizRoute != null && quizRoute.isActive && !quizRoute.isCurrent) {
          Navigator.of(context).popUntil((route) => route == quizRoute);
        }
        return;
      }
      if (_busy) return;
      _autoFinishAttempted = true;
      unawaited(_finish());
    } else {
      setState(() {});
    }
  }

  void _restoreSelection() {
    final saved = _attempts[_question.id];
    _selected
      ..clear()
      ..addAll(saved?.indexes ?? const []);
    _number.text = saved?.number ?? '';
  }

  SerbiaSession _session(DateTime at) {
    final exam = _exam;
    return SerbiaSession(
      questionIds: [for (final question in widget.questions) question.id],
      index: _index,
      title: widget.title,
      kind: _inExam ? 'exam' : 'training',
      answers: [
        for (final question in widget.questions)
          _attempts[question.id]?.indexes.toList(),
      ],
      numericAnswers: [
        for (final question in widget.questions) _attempts[question.id]?.number,
      ],
      ticketNumber: widget.ticketNumber,
      savedAt: at,
      startedAt: exam?.startedAt,
      deadline: exam?.deadline,
      totalSeconds: exam?.duration.inSeconds,
      remainingSeconds: exam?.remainingAt(at).inSeconds,
    );
  }

  void _followActiveChip() {
    if (!_numbers.hasClients) return;
    final max = _numbers.position.maxScrollExtent;
    final target = (_index * 36.0 - 92).clamp(0, max).toDouble();
    if ((_numbers.offset - target).abs() < 3) return;
    unawaited(
      _numbers.animateTo(
        target,
        duration: const Duration(milliseconds: 210),
        curve: Curves.easeOut,
      ),
    );
  }

  Future<void> _goto(int index) async {
    if (_busy ||
        _finishing ||
        index == _index ||
        index < 0 ||
        index >= widget.questions.length) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _stopVoice();
    setState(() {
      _index = index;
      _restoreSelection();
    });
    _followActiveChip();
    try {
      await _controller.store.saveSession(_session(_controller.now()));
    } catch (_) {
      if (mounted) _saveError(context);
    }
  }

  Future<void> _toggleAnswer(int index) async {
    if (_busy || _reviewingQuestion || _finishing) return;
    _controller.feedback();
    final kind = _question.kind;
    setState(() {
      if (kind == SerbiaQuestionKind.singleChoice) {
        _selected
          ..clear()
          ..add(index);
      } else if (!_selected.remove(index)) {
        _selected.add(index);
      }
    });
    if (_inExam) {
      _rememberExamSelection();
    } else if (!_needsConfirm) {
      await _submitTraining();
    }
  }

  Future<void> _submitTraining() async {
    if (_busy || _reviewingQuestion) return;
    final selection = _selection;
    final question = _question;
    if (!question.accepts(selection)) return;
    final at = _controller.now();
    final correct = question.isCorrect(selection);
    setState(() {
      _busy = true;
      _attempts[question.id] = selection;
    });
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await _controller.store.recordAnswer(
        question.id,
        correct: correct,
        selectedAnswers: selection.indexes,
        numericAnswer: selection.number,
        at: at,
        session: _session(at),
      );
      await _controller.refresh();
      if (mounted) _controller.feedback(correct: correct);
    } catch (_) {
      if (mounted) {
        _attempts.remove(question.id);
        _saveError(context);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _rememberExamSelection() {
    final exam = _exam;
    if (exam == null || _finishing) return;

    final at = _controller.now();
    final question = _question;
    final draft = _selection;
    final selection = question.accepts(draft) ? draft : SerbiaAnswerSelection();
    final previous = _attempts[question.id];
    final unchanged = previous == null
        ? selection.isEmpty
        : setEquals(previous.indexes, selection.indexes) &&
              previous.number == selection.number;
    if (unchanged || !exam.answer(question.id, selection, now: at)) return;

    if (selection.isEmpty) {
      _attempts.remove(question.id);
    } else {
      _attempts[question.id] = selection;
    }
    unawaited(_saveExamSelection(_session(at)));
  }

  Future<void> _saveExamSelection(SerbiaSession session) async {
    try {
      await _controller.store.saveSession(session);
    } catch (_) {
      if (mounted && !_persistedResult) _saveError(context);
    }
  }

  Future<void> _advanceExam() async {
    final exam = _exam!;
    if (exam.isExpiredAt(_controller.now())) {
      _timedOut = true;
      _autoFinishAttempted = true;
      await _finish();
    } else if (_lastQuestion) {
      await _askToFinishExam();
    } else {
      await _goto(_index + 1);
    }
  }

  Future<void> _askToFinishExam() async {
    if (_busy || _finishing || _finishDialogOpen) return;
    final strings = SerbiaStrings.of(context);
    final unanswered = widget.questions.length - _attempts.length;
    _finishDialogOpen = true;
    final shouldFinish = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.finishExamQuestion),
        content: unanswered == 0
            ? null
            : Text(strings.finishExamIncomplete(unanswered)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.finishExam),
          ),
        ],
      ),
    );
    _finishDialogOpen = false;
    if (!mounted) return;
    if (shouldFinish == true || _timedOut) await _finish();
  }

  Future<void> _finish() async {
    if (_persistedResult || _finishing || _busy) return;
    setState(() => _finishing = true);
    final exam = _exam;
    final score = exam?.finish(now: _controller.now());
    final correct = widget.questions.where((question) {
      final selection = _attempts[question.id];
      return selection != null && question.isCorrect(selection);
    }).length;
    final wrong = _attempts.length - correct;
    try {
      if (score != null && exam != null) {
        await _controller.store.completeExam(
          SerbiaExamResult(
            completedAt: score.finishedAt,
            passed: score.passed,
            correctAnswers: score.correctCount,
            wrongAnswers: score.wrongCount,
            earnedPoints: score.earnedPoints,
            maxPoints: score.maxPoints,
            sessionId:
                '${exam.startedAt.microsecondsSinceEpoch}:${exam.questions.first.id}',
          ),
          {
            for (final question in widget.questions)
              if (_attempts[question.id] case final selection?)
                question.id: SerbiaCompletedAnswer(
                  correct: question.isCorrect(selection),
                  selectedAnswers: selection.indexes,
                  numericAnswer: selection.number,
                ),
          },
        );
      } else if (widget.ticketNumber case final ticket?) {
        await _controller.store.recordTicket(
          ticket,
          correctAnswers: correct,
          totalAnswered: _attempts.length,
          clearSession: true,
        );
      } else {
        await _controller.store.saveSession(null);
      }
      await _controller.refresh();
    } catch (_) {
      if (mounted) {
        setState(() => _finishing = false);
        _saveError(context);
      }
      return;
    }
    _persistedResult = true;
    _timer?.cancel();
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => _ResultPage(
          questions: widget.questions,
          answers: _attempts,
          correct: correct,
          wrong: wrong,
          score: score,
          timedOut: _timedOut,
        ),
      ),
    );
  }

  Future<void> _readQuestion() async {
    final question = _question;
    final request = ++_voiceRequest;
    _playingVoice = true;
    try {
      final success = await SerbiaPlatform.speak(
        [
          question.question,
          ...question.answers.map((answer) => answer.text),
        ].join('. '),
      );
      if (!success && mounted && request == _voiceRequest) _voiceUnavailable();
    } catch (_) {
      if (mounted && request == _voiceRequest) _voiceUnavailable();
    } finally {
      if (request == _voiceRequest) _playingVoice = false;
    }
  }

  void _stopVoice() {
    if (!_playingVoice) return;
    _voiceRequest++;
    _playingVoice = false;
    unawaited(SerbiaPlatform.stopSpeaking());
  }

  void _voiceUnavailable() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(SerbiaStrings.of(context).voiceUnavailable)),
  );

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final exam = _exam;
    final question = _question;
    final remaining = exam?.remainingAt(_controller.now());
    final active = !_busy && !_finishing && (exam == null || !exam.isFinished);
    final (label, action) = _footerAction(strings, active);
    return PopScope(
      canPop: !_finishing,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Tooltip(
                          message: strings.close,
                          child: AppChromeIconButton(
                            icon: Icons.close_rounded,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.primaryText,
                                ),
                              ),
                              Text(
                                strings.questionOfTotal(
                                  _index + 1,
                                  widget.questions.length,
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (exam != null) _TimeBadge(remaining: remaining!),
                        if (exam == null &&
                            _controller.progress.settings.voiceEnabled)
                          IconButton(
                            tooltip: strings.readQuestion,
                            onPressed: _readQuestion,
                            icon: const Icon(Icons.volume_up_outlined),
                          ),
                        ListenableBuilder(
                          listenable: _controller,
                          builder: (context, _) {
                            final saved = _controller.progress.favorites
                                .contains(question.id);
                            return IconButton(
                              tooltip: saved
                                  ? strings.removeFavorite
                                  : strings.saveQuestion,
                              onPressed: () async {
                                try {
                                  await _controller.toggleFavorite(question.id);
                                } catch (_) {
                                  if (context.mounted) _saveError(context);
                                }
                              },
                              icon: Icon(
                                saved
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                              ),
                              color: saved ? context.colors.gold : null,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 32,
                    child: ListView.builder(
                      controller: _numbers,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: widget.questions.length,
                      itemExtent: 36,
                      itemBuilder: (context, index) {
                        final q = widget.questions[index];
                        final answer = _attempts[q.id];
                        final color = index == _index
                            ? context.colors.accent
                            : answer == null
                            ? context.colors.gray
                            : _inExam
                            ? context.colors.accent
                            : q.isCorrect(answer)
                            ? context.colors.green
                            : context.colors.red;
                        return Semantics(
                          selected: index == _index,
                          child: QuestionNumberChip(
                            number: index + 1,
                            backgroundColor: color,
                            muted: index != _index && answer == null,
                            onTap: active ? () => _goto(index) : null,
                          ),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragEnd: active
                          ? (details) {
                              final velocity = details.primaryVelocity ?? 0;
                              if (velocity.abs() >= 180) {
                                _goto(_index + (velocity < 0 ? 1 : -1));
                              }
                            }
                          : null,
                      child: _questionContent(context, question, strings),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 7, 16, 10),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: strings.previousQuestion,
                      onPressed: !active || _index == 0
                          ? null
                          : () => _goto(_index - 1),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 8),
                    if (exam != null && !_lastQuestion) ...[
                      IconButton.outlined(
                        tooltip: strings.finishExam,
                        onPressed: active ? _askToFinishExam : null,
                        icon: const Icon(Icons.flag_outlined),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: action,
                        child: Text(label, textAlign: TextAlign.center),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  (String, VoidCallback?) _footerAction(SerbiaStrings strings, bool active) {
    final exam = _exam;
    if (exam != null) {
      if (exam.isFinished && !_persistedResult && !_finishing) {
        return (strings.retry, _finish);
      }
      final valid = _selection.isEmpty || _question.accepts(_selection);
      return (
        _lastQuestion ? strings.finish : strings.next,
        active && valid ? _advanceExam : null,
      );
    }
    if (_reviewingQuestion) {
      return (
        _lastQuestion ? strings.finish : strings.next,
        !active ? null : (_lastQuestion ? _finish : () => _goto(_index + 1)),
      );
    }
    if (_question.accepts(_selection)) {
      return (strings.confirm, active ? _submitTraining : null);
    }
    return _lastQuestion
        ? (strings.finish, active ? _finish : null)
        : (strings.skip, active ? () => _goto(_index + 1) : null);
  }

  Widget _questionContent(
    BuildContext context,
    SerbiaQuestion question,
    SerbiaStrings strings,
  ) {
    final reviewed = _reviewingQuestion;
    return QuestionContentLayout(
      pageIndex: _index,
      image: question.imageAsset == null
          ? null
          : SerbiaQuestionImage(
              path: question.imageAsset!,
              enabled: !_finishing,
              onViewerChanged: (open) {
                _imageOpen = open;
              },
            ),
      question: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.question,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: context.colors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            strings.points(question.points),
            style: TextStyle(color: context.colors.secondaryText, fontSize: 12),
          ),
          if (question.kind == SerbiaQuestionKind.multipleChoice)
            Text(
              strings.chooseSeveral,
              style: TextStyle(
                color: context.colors.secondaryText,
                fontSize: 13,
              ),
            ),
        ],
      ),
      answers: [
        if (question.kind == SerbiaQuestionKind.numeric)
          TextField(
            key: ValueKey(question.id),
            controller: _number,
            readOnly: reviewed || _finishing,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              setState(() {});
              _rememberExamSelection();
            },
            decoration: InputDecoration(labelText: strings.inputNumber),
          )
        else
          for (final (index, answer) in question.answers.indexed) ...[
            _AnswerOption(
              index: index,
              label: answer.text,
              selected: _selected.contains(index),
              correctness: reviewed ? answer.correct : null,
              multiple: question.kind == SerbiaQuestionKind.multipleChoice,
              onTap: reviewed ? null : () => _toggleAnswer(index),
            ),
            const SizedBox(height: 12),
          ],
      ],
      explanation: [
        if (reviewed) ...[
          const SizedBox(height: 5),
          _AnswerFeedback(
            question: question,
            selection: _attempts[question.id],
          ),
        ],
      ],
    );
  }
}

class _TimeBadge extends StatelessWidget {
  const _TimeBadge({required this.remaining});
  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final seconds = (remaining.inMilliseconds + 999) ~/ 1000;
    final minutesText = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsText = (seconds % 60).toString().padLeft(2, '0');
    final low = seconds <= 60;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: low ? context.colors.redLight : context.colors.lightAccent,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 15,
              color: low ? context.scheme.error : context.scheme.primary,
            ),
            const SizedBox(width: 4),
            Text(
              '$minutesText:$secondsText',
              style: TextStyle(
                color: low ? context.scheme.error : context.scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.index,
    required this.label,
    required this.selected,
    required this.correctness,
    required this.multiple,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool selected;
  final bool? correctness;
  final bool multiple;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: StudyAnswerOption(
        index: index,
        text: label,
        isSelected: selected,
        isAnswered: correctness != null,
        isCorrect: correctness == true,
        multiple: multiple,
        onTap: onTap,
      ),
    );
  }
}

class _AnswerFeedback extends StatelessWidget {
  const _AnswerFeedback({required this.question, this.selection});
  final SerbiaQuestion question;
  final SerbiaAnswerSelection? selection;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final answer = selection;
    final correct = answer != null && question.isCorrect(answer);
    final color = correct
        ? (context.colors.isDark
              ? const Color(0xFF62D9A5)
              : const Color(0xFF087944))
        : context.scheme.error;
    return Panel(
      color: correct ? context.colors.greenLight : context.colors.redLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            answer == null
                ? strings.answerNotProvided
                : (correct ? strings.correct : strings.incorrect),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          if (question.numericAnswer case final numeric?) ...[
            const SizedBox(height: 4),
            Text('${strings.correctAnswer} · $numeric'),
          ],
          if (question.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(question.comment),
          ],
        ],
      ),
    );
  }
}

class _ResultPage extends StatelessWidget {
  const _ResultPage({
    required this.questions,
    required this.answers,
    required this.correct,
    required this.wrong,
    required this.score,
    required this.timedOut,
  });

  final List<SerbiaQuestion> questions;
  final Map<String, SerbiaAnswerSelection> answers;
  final int correct;
  final int wrong;
  final SerbiaPracticeExamResult? score;
  final bool timedOut;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final score = this.score;
    final possiblePoints = questions.fold(
      0,
      (sum, question) => sum + question.points,
    );
    final earnedPoints = questions.fold(0, (sum, question) {
      final selected = answers[question.id];
      return selected != null && question.isCorrect(selected)
          ? sum + question.points
          : sum;
    });
    final passed =
        score?.passed ??
        (answers.length == questions.length &&
            possiblePoints > 0 &&
            earnedPoints * 100 >= possiblePoints * SerbiaExam.passPercent);
    final background = passed ? ResultStage.success : ResultStage.failure;
    final title = score == null
        ? strings.practiceResult
        : (passed ? strings.examPassed : strings.examFailed);
    final points = score == null
        ? null
        : strings.scoreValue(score.earnedPoints, score.maxPoints);
    final caption = score == null ? null : '$points · ${score.percentage}%';
    void close() => Navigator.of(context).pop();
    return Scaffold(
      backgroundColor: background,
      body: ResultStage(
        background: background,
        rays: passed,
        spinRays: false,
        title: title,
        emblem: ResultVerdictEmblem(passed: passed),
        badge: ResultBadge(
          value: score?.earnedPoints ?? correct,
          suffix: '/${score?.maxPoints ?? questions.length}',
          color: Colors.white,
          foreground: background,
          semanticsLabel:
              points ?? strings.questionsDone(correct, questions.length),
        ),
        caption: timedOut ? strings.timeExpired : caption,
        stats: [
          if (timedOut && score != null)
            ResultStat(strings.score, '${score.percentage}%'),
          ResultStat(strings.correct, '${score?.correctCount ?? correct}'),
          ResultStat(strings.wrong, '${score?.wrongCount ?? wrong}'),
          ResultStat(
            strings.unanswered,
            '${score?.unansweredCount ?? (questions.length - answers.length)}',
          ),
        ],
        closeTooltip: strings.close,
        onClose: close,
        actions: [
          ResultButton(
            label: strings.review,
            icon: Icons.fact_check_outlined,
            primary: false,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    _ReviewPage(questions: questions, answers: answers),
              ),
            ),
          ),
          ResultButton(
            label: strings.close,
            primary: true,
            accent: background,
            onPressed: close,
          ),
        ],
      ),
    );
  }
}

class _ReviewPage extends StatefulWidget {
  const _ReviewPage({required this.questions, required this.answers});
  final List<SerbiaQuestion> questions;
  final Map<String, SerbiaAnswerSelection> answers;

  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<_ReviewPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final question = widget.questions[_index];
    final answer = widget.answers[question.id];
    return Scaffold(
      appBar: AppBar(title: Text(strings.review)),
      body: PageList(
        key: ValueKey(_index),
        maxWidth: 750,
        children: [
          Text(
            strings.questionOfTotal(_index + 1, widget.questions.length),
            style: TextStyle(
              color: context.scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          if (question.imageAsset case final path?) ...[
            SerbiaQuestionImage(path: path),
            const SizedBox(height: 12),
          ],
          Text(
            question.question,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
          ),
          const SizedBox(height: 12),
          for (final (index, option) in question.answers.indexed) ...[
            _AnswerOption(
              index: index,
              label: option.text,
              selected: answer?.indexes.contains(index) ?? false,
              correctness: option.correct,
              multiple: question.kind == SerbiaQuestionKind.multipleChoice,
              onTap: null,
            ),
            const SizedBox(height: 7),
          ],
          if (answer?.number case final number?) ...[
            Text('${strings.yourAnswer} · $number'),
            const SizedBox(height: 6),
          ],
          _AnswerFeedback(question: question, selection: answer),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Row(
            children: [
              IconButton.filledTonal(
                tooltip: strings.previousQuestion,
                onPressed: _index == 0 ? null : () => setState(() => _index--),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton(
                  onPressed: _index + 1 == widget.questions.length
                      ? Navigator.of(context).pop
                      : () => setState(() => _index++),
                  child: Text(
                    _index + 1 == widget.questions.length
                        ? strings.close
                        : strings.next,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
