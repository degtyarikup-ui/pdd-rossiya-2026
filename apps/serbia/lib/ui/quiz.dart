import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';

import '../catalog.dart';
import '../exam.dart';
import '../l10n/gen/serbia_strings.dart';
import '../platform.dart';
import '../progress.dart';
import 'controller.dart';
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
      savedAt: DateTime.now(),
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
                        final exam = SerbiaExam.practice(controller.catalog);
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
    final now = DateTime.now();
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
  final _questionScroll = ScrollController();
  final _selected = <int>{};
  Timer? _timer;
  bool _busy = false;
  bool _finishing = false;
  bool _persistedResult = false;
  bool _finishDialogOpen = false;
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
    _questionScroll.dispose();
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
    if (exam.isExpiredAt(DateTime.now())) {
      _timedOut = true;
      if (_busy || _finishDialogOpen) {
        setState(() {});
        return;
      }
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
    final target = (_index * 43.0 - 92).clamp(0, max).toDouble();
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
    if (_questionScroll.hasClients) _questionScroll.jumpTo(0);
    try {
      await _controller.store.saveSession(_session(DateTime.now()));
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
    final at = DateTime.now();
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

    final at = DateTime.now();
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
    if (exam.isExpiredAt(DateTime.now())) {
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
    final score = exam?.finish();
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
    if (!mounted) return;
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
    final remaining = exam?.remainingAt(DateTime.now());
    final active = !_busy && !_finishing && (exam == null || !exam.isFinished);
    final content = _questionContent(context, question, strings);
    final (label, action) = _footerAction(strings, active);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (exam == null && _controller.progress.settings.voiceEnabled)
            IconButton(
              tooltip: strings.readQuestion,
              onPressed: _readQuestion,
              icon: const Icon(Icons.volume_up_outlined),
            ),
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final saved = _controller.progress.favorites.contains(
                question.id,
              );
              return IconButton(
                tooltip: saved ? strings.removeFavorite : strings.saveQuestion,
                onPressed: () async {
                  try {
                    await _controller.toggleFavorite(question.id);
                  } catch (_) {
                    if (context.mounted) _saveError(context);
                  }
                },
                icon: Icon(
                  saved ? Icons.star_rounded : Icons.star_border_rounded,
                ),
                color: saved ? context.colors.gold : null,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 5, 17, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.questionOfTotal(
                            _index + 1,
                            widget.questions.length,
                          ),
                          style: TextStyle(
                            color: context.scheme.onSurfaceVariant,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (exam == null)
                        Text(
                          strings.points(question.points),
                          style: TextStyle(
                            color: context.scheme.onSurfaceVariant,
                          ),
                        )
                      else
                        _TimeBadge(remaining: remaining!),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: LinearProgressIndicator(
                      value: _attempts.length / widget.questions.length,
                      backgroundColor: context.colors.gray,
                      minHeight: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  height: 45,
                  child: ListView.builder(
                    controller: _numbers,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.questions.length,
                    itemExtent: 43,
                    itemBuilder: (context, index) {
                      final q = widget.questions[index];
                      final selected = _attempts[q.id];
                      final foreground = index == _index
                          ? context.scheme.onPrimary
                          : selected == null
                          ? context.scheme.onSurfaceVariant
                          : _inExam || q.isCorrect(selected)
                          ? context.scheme.primary
                          : context.scheme.error;
                      final background = index == _index
                          ? context.scheme.primary
                          : selected == null
                          ? context.colors.gray
                          : _inExam || q.isCorrect(selected)
                          ? context.colors.lightAccent
                          : context.colors.redLight;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Material(
                          color: background,
                          borderRadius: BorderRadius.circular(11),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: active ? () => _goto(index) : null,
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: foreground,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: Scrollbar(
                    controller: _questionScroll,
                    child: ListView(
                      controller: _questionScroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 13, 16, 18),
                      children: content,
                    ),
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

  List<Widget> _questionContent(
    BuildContext context,
    SerbiaQuestion question,
    SerbiaStrings strings,
  ) {
    final reviewed = _reviewingQuestion;
    return [
      if (question.imageAsset case final path?) ...[
        _QuestionImage(path: path),
        const SizedBox(height: 14),
      ],
      Text(
        question.question,
        style: const TextStyle(
          fontSize: 20,
          height: 1.28,
          letterSpacing: -0.3,
          fontWeight: FontWeight.w700,
        ),
      ),
      if (question.kind == SerbiaQuestionKind.multipleChoice) ...[
        const SizedBox(height: 6),
        Text(
          strings.chooseSeveral,
          style: TextStyle(
            color: context.scheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      ],
      const SizedBox(height: 14),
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
          const SizedBox(height: 8),
        ],
      if (reviewed) ...[
        const SizedBox(height: 5),
        _AnswerFeedback(question: question, selection: _attempts[question.id]),
      ],
    ];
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

class _QuestionImage extends StatelessWidget {
  const _QuestionImage({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return Semantics(
      button: true,
      label: strings.imageZoom,
      child: Panel(
        radius: 16,
        padding: const EdgeInsets.all(6),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  tooltip: strings.close,
                  onPressed: Navigator.of(context).pop,
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              body: InteractiveViewer(
                maxScale: 4,
                child: Center(child: _asset(context)),
              ),
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: Center(child: _asset(context)),
        ),
      ),
    );
  }

  Widget _asset(BuildContext context) {
    return Image.asset(
      path,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (context, _, _) =>
          Center(child: Text(SerbiaStrings.of(context).imageUnavailable)),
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
    final correct = correctness == true;
    final incorrect = correctness == false && selected;
    final color = correct
        ? (context.colors.isDark
              ? const Color(0xFF62D9A5)
              : const Color(0xFF087944))
        : incorrect
        ? context.scheme.error
        : selected
        ? context.scheme.primary
        : context.scheme.onSurfaceVariant;
    final background = correct
        ? context.colors.greenLight
        : incorrect
        ? context.colors.redLight
        : selected
        ? context.colors.lightAccent
        : context.colors.cardBackground;
    final border = correct || incorrect || selected
        ? color
        : context.colors.divider;
    final marker = String.fromCharCode(65 + index);
    return Semantics(
      selected: selected,
      child: Panel(
        radius: 15,
        color: background,
        outline: border,
        onTap: onTap,
        padding: const EdgeInsets.all(11),
        child: Row(
          children: [
            Container(
              width: 31,
              height: 31,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(multiple ? 7 : 20),
              ),
              child: correct || incorrect
                  ? Icon(
                      correct ? Icons.check_rounded : Icons.close_rounded,
                      size: 18,
                      color: color,
                    )
                  : Text(
                      marker,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  height: 1.32,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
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
    final passed = score?.passed ?? (wrong == 0);
    final summary = score == null
        ? strings.practiceResult
        : (passed ? strings.examPassed : strings.examFailed);
    final fill = passed ? context.colors.greenLight : context.colors.redLight;
    final color = passed
        ? (context.colors.isDark
              ? const Color(0xFF62D9A5)
              : const Color(0xFF087944))
        : context.scheme.error;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          score == null ? strings.practiceResult : strings.examResult,
        ),
      ),
      body: PageList(
        maxWidth: 700,
        children: [
          Panel(
            color: fill,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  passed
                      ? Icons.check_circle_outline_rounded
                      : Icons.assignment_outlined,
                  color: color,
                  size: 34,
                ),
                const SizedBox(height: 8),
                PageTitle(summary),
                if (score != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${strings.scoreValue(score.earnedPoints, score.maxPoints)} · ${score.percentage}%',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ],
                if (timedOut) ...[
                  const SizedBox(height: 5),
                  Text(strings.timeExpired),
                ],
              ],
            ),
          ),
          const SizedBox(height: 11),
          Panel(
            child: Column(
              children: [
                _SummaryLine(strings.correct, score?.correctCount ?? correct),
                _SummaryLine(strings.wrong, score?.wrongCount ?? wrong),
                _SummaryLine(
                  strings.unanswered,
                  score?.unansweredCount ?? (questions.length - answers.length),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    _ReviewPage(questions: questions, answers: answers),
              ),
            ),
            child: Text(strings.review),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.title, this.count);
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(title)),
        Text('$count', style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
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
            _QuestionImage(path: path),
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
