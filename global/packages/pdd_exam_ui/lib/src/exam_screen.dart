import 'dart:async';
import 'study_progress.dart';

import 'package:flutter/material.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';

class PddExamScreen extends StatefulWidget {
  final CountryConfig config;
  final String languageCode;
  final List<Question> questions;
  final bool isPractice;
  final StudyProgress? progress;
  final String? title;
  final bool marathon;

  const PddExamScreen({
    super.key,
    required this.config,
    required this.languageCode,
    required this.questions,
    required this.isPractice,
    this.progress,
    this.title,
    this.marathon = false,
  });

  @override
  State<PddExamScreen> createState() => _PddExamScreenState();
}

class _PddExamScreenState extends State<PddExamScreen>
    with WidgetsBindingObserver {
  late final ExamSession _session = ExamSession(
    questions: widget.questions,
    rules: widget.isPractice
        ? ExamRules(
            questionCount: widget.questions.length,
            duration: const Duration(hours: 24),
            maxMistakes: widget.questions.length,
            mode: widget.config.examRules.mode,
          )
        : widget.config.examRules,
    startedAt: DateTime.now(),
  );
  Timer? _timer;
  int _index = 0;
  final Set<int> _pendingMulti = {};
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.marathon) {
      for (final entry in widget.progress!.choices.entries) {
        _session.submit(entry.key, {entry.value}, _session.startedAt);
      }
      _index = widget.questions.indexWhere(
        (q) => !widget.progress!.choices.containsKey(q.id),
      );
      if (_index < 0) _index = 0;
    }
    WidgetsBinding.instance.addObserver(this);
    if (!widget.isPractice) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _session.tick(DateTime.now()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !widget.isPractice) {
      _tick();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _confirmLeave() async {
    if (_leaving) return;
    _leaving = true;
    final strings = widget.config.stringsFor(widget.languageCode);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.leaveTitle),
        content: Text(strings.leaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.stayLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.leaveLabel),
          ),
        ],
      ),
    );
    _leaving = false;
    if (!mounted) return;
    if (confirmed == true) {
      setState(_session.abandon);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  void _submitAnswer(Question q, Set<int> selected) {
    setState(() {
      final accepted = _session.submit(q.id, selected, DateTime.now());
      _pendingMulti.clear();
      if (accepted) {
        widget.progress?.answer(q, selected, marathon: widget.marathon);
      }
      if (accepted && !_session.isFinished && !widget.isPractice) {
        final next = widget.questions.indexWhere(
          (item) => !_session.answers.containsKey(item.id),
        );
        if (next != -1) _index = next;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.config.stringsFor(widget.languageCode);
    final c = context.colors;
    final done = _session.isFinished;
    final remaining = _session.remaining(DateTime.now());
    final timerText =
        '${remaining.inSeconds ~/ 60}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';

    return PopScope(
      canPop: done || widget.isPractice,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title ??
                (widget.isPractice ? strings.practiceTitle : strings.examTitle),
          ),
          actions: [
            if (!done && widget.progress != null)
              IconButton(
                tooltip: strings.study!.favorites,
                onPressed: () => setState(
                  () => widget.progress!.toggle(widget.questions[_index].id),
                ),
                icon:
                    widget.progress!.favorites.contains(
                      widget.questions[_index].id,
                    )
                    ? Icon(Icons.star_rounded, color: c.gold)
                    : const Icon(Icons.star_outline_rounded),
              ),
            if (!done && !widget.isPractice)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(
                    timerText,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: remaining.inSeconds < 60 ? c.red : c.accent,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: done
                  ? _buildResults(context, strings)
                  : _buildQuestionView(context, strings),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionView(BuildContext context, PddUiStrings strings) {
    final q = widget.questions[_index];
    final content = q.contentFor(
      widget.languageCode,
      widget.config.defaultLanguageCode,
    );
    final answers = _session.answers;
    final submitted = answers[q.id];
    // Keep practice navigation cheap even for banks with thousands of items.
    final total = widget.questions.length;
    final visible = total > 30 ? 15 : total;
    final start = (_index - visible ~/ 2).clamp(0, total - visible);
    final isMulti = q.mode == QuestionMode.multiChoice;
    final c = context.colors;

    return ListView(
      key: ValueKey(q.id),
      primary: false,
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      children: [
        Text(
          '${strings.questionCounter} ${_index + 1} / ${widget.questions.length}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        if (q.imageAsset != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
            child: Image.asset(q.imageAsset!, height: 180, fit: BoxFit.contain),
          ),
          const SizedBox(height: 14),
        ],
        Text(content.text, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 18),
        for (var i = 0; i < content.answers.length; i++) ...[
          PddAnswerTile(
            index: i,
            text: content.answers[i],
            state: _tileState(q, i, submitted),
            onTap: submitted != null
                ? null
                : () {
                    if (isMulti) {
                      setState(() {
                        if (!_pendingMulti.remove(i)) {
                          _pendingMulti.add(i);
                        }
                      });
                    } else {
                      _submitAnswer(q, {i});
                    }
                  },
          ),
          const SizedBox(height: 10),
        ],
        if (isMulti && submitted == null) ...[
          const SizedBox(height: 6),
          ElevatedButton(
            onPressed: _pendingMulti.isEmpty
                ? null
                : () => _submitAnswer(q, Set<int>.from(_pendingMulti)),
            child: Text(strings.submitMulti),
          ),
        ],
        if (submitted != null &&
            widget.isPractice &&
            content.explanation.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.lightAccent,
              borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.explanationLabel,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.accent,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(content.explanation),
              ],
            ),
          ),
        ],
        if (submitted != null && widget.isPractice && !_session.isFinished) ...[
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => setState(() {
              _index++;
              _pendingMulti.clear();
            }),
            child: Text(strings.nextQuestion),
          ),
        ],
        const SizedBox(height: 18),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(visible, (offset) {
            final i = start + offset;
            final item = widget.questions[i];
            final ans = answers[item.id];
            return ChoiceChip(
              label: Text('${i + 1}'),
              selected: i == _index,
              avatar: ans == null
                  ? null
                  : Icon(
                      item.isCorrectSelection(ans)
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      size: 16,
                      color: item.isCorrectSelection(ans) ? c.green : c.red,
                    ),
              onSelected: (_) => setState(() {
                _index = i;
                _pendingMulti.clear();
              }),
            );
          }),
        ),
      ],
    );
  }

  AnswerVisualState _tileState(Question q, int idx, Set<int>? submitted) {
    if (submitted == null) {
      return _pendingMulti.contains(idx)
          ? AnswerVisualState.selected
          : AnswerVisualState.idle;
    }
    if (q.correctIndices.contains(idx)) return AnswerVisualState.correct;
    if (submitted.contains(idx)) return AnswerVisualState.wrong;
    return AnswerVisualState.idle;
  }

  Widget _buildResults(BuildContext context, PddUiStrings strings) {
    final c = context.colors;
    final passed = _session.outcome == ExamOutcome.passed;
    final title = widget.isPractice && strings.study != null
        ? strings.study!.done
        : switch (_session.outcome) {
            ExamOutcome.passed => strings.passedTitle,
            ExamOutcome.expired => strings.expiredTitle,
            _ => strings.failedTitle,
          };

    return ListView(
      key: const ValueKey("results"),
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: passed ? c.greenLight : c.redLight,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: passed ? c.green : c.red,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${strings.correctLabel}: ${_session.correctCount} / ${widget.questions.length} · ${strings.mistakesLabel}: ${_session.mistakeCount}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final q in _session.wrongQuestions) ...[
          Builder(
            builder: (context) {
              final content = q.contentFor(
                widget.languageCode,
                widget.config.defaultLanguageCode,
              );
              final correctText = q.correctIndices
                  .map((i) => content.answers[i])
                  .join(', ');
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        content.text,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${strings.correctLabel}: $correctText',
                        style: TextStyle(
                          color: c.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (content.explanation.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(content.explanation),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.backHome),
        ),
      ],
    );
  }
}
