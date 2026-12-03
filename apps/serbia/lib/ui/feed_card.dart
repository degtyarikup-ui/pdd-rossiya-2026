import 'dart:math';

import 'package:flutter/material.dart';

import '../catalog.dart';
import '../feed.dart';
import '../l10n/gen/serbia_strings.dart';
import 'question_image.dart';
import 'theme.dart';

Duration serbiaFeedReadingTime(SerbiaQuestion question) {
  final length =
      question.question.length +
      question.answers.fold(0, (total, answer) => total + answer.text.length);
  final seconds = (7 + question.answers.length + length * .025).clamp(
    9.0,
    16.0,
  );
  return Duration(milliseconds: (seconds * 1000).round());
}

class SerbiaFeedCard extends StatefulWidget {
  const SerbiaFeedCard({
    super.key,
    required this.question,
    required this.badge,
    required this.timer,
    required this.response,
    required this.controls,
    required this.onAnswer,
    required this.onEdge,
    required this.onViewerChanged,
    required this.quiet,
  });

  final SerbiaQuestion question;
  final String? badge;
  final Animation<double> timer;
  final SerbiaFeedResponse? response;
  final Widget controls;
  final ValueChanged<SerbiaAnswerSelection> onAnswer;
  final ValueChanged<int>? onEdge;
  final ValueChanged<bool> onViewerChanged;
  final bool quiet;

  @override
  State<SerbiaFeedCard> createState() => _SerbiaFeedCardState();
}

class _SerbiaFeedCardState extends State<SerbiaFeedCard> {
  final _textController = TextEditingController();
  final _draft = <int>{};
  double _edgeOffset = 0;
  bool _pageMoved = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  bool _scrollEdge(ScrollNotification notification) {
    if (notification.depth != 0 || widget.onEdge == null) return false;
    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      _edgeOffset = 0;
      _pageMoved = false;
    } else if (notification is OverscrollNotification &&
        notification.dragDetails != null) {
      _edgeOffset += notification.overscroll;
      if (!_pageMoved && _edgeOffset.abs() > 25) {
        _pageMoved = true;
        widget.onEdge!.call(_edgeOffset.sign.toInt());
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final strings = SerbiaStrings.of(context);
    final colors = context.colors;
    final response = widget.response;
    final selected = response?.selection?.indexes ?? _draft;

    return LayoutBuilder(
      builder: (context, limits) => NotificationListener<ScrollNotification>(
        onNotification: _scrollEdge,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 84),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (widget.badge case final badge?)
                    _Badge(
                      text: badge,
                      foreground: colors.accent,
                      background: colors.lightAccent,
                    ),
                  if (response != null)
                    _Badge(
                      liveRegion: true,
                      text: response.selection == null
                          ? strings.timeExpired
                          : response.isCorrect(question)
                          ? strings.correct
                          : strings.incorrect,
                      icon: response.isCorrect(question)
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      foreground: response.isCorrect(question)
                          ? colors.green
                          : colors.red,
                      background: response.isCorrect(question)
                          ? colors.greenLight
                          : colors.redLight,
                    )
                  else if (!widget.quiet)
                    _TimerBadge(
                      progress: widget.timer,
                      budget: serbiaFeedReadingTime(question),
                    ),
                  widget.controls,
                ],
              ),
              const SizedBox(height: 12),
              if (question.imageAsset case final path?) ...[
                SerbiaQuestionImage(
                  path: path,
                  height: min(190, limits.maxHeight * .42),
                  onViewerChanged: widget.onViewerChanged,
                ),
                const SizedBox(height: 12),
              ],
              Semantics(
                header: true,
                child: Text(
                  question.question,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (question.kind == SerbiaQuestionKind.numeric)
                _numericAnswer(strings, response)
              else ...[
                if (question.kind == SerbiaQuestionKind.multipleChoice) ...[
                  Text(
                    strings.chooseSeveral,
                    style: TextStyle(color: colors.secondaryText),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final (index, answer) in question.answers.indexed)
                  _AnswerOption(
                    index: index,
                    text: answer.text,
                    isSelected: selected.contains(index),
                    isCorrect: answer.correct,
                    answered: response != null,
                    onTap: response == null ? () => _select(index) : null,
                  ),
                if (question.kind == SerbiaQuestionKind.multipleChoice &&
                    response == null)
                  FilledButton(
                    onPressed: _draft.isEmpty
                        ? null
                        : () => widget.onAnswer(
                            SerbiaAnswerSelection(indexes: _draft),
                          ),
                    child: Text(strings.confirm),
                  ),
              ],
              if (response != null && question.comment.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(question.comment),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _select(int index) {
    if (widget.question.kind == SerbiaQuestionKind.singleChoice) {
      widget.onAnswer(SerbiaAnswerSelection(indexes: [index]));
    } else {
      setState(() {
        if (!_draft.remove(index)) _draft.add(index);
      });
    }
  }

  Widget _numericAnswer(SerbiaStrings strings, SerbiaFeedResponse? response) {
    final input = SerbiaAnswerSelection(number: _textController.text);
    if (response != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (response.selection?.number case final number?)
            Text('${strings.yourAnswer} $number'),
          Text('${strings.correctAnswer} ${widget.question.numericAnswer}'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _textController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: InputDecoration(labelText: strings.inputNumber),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: widget.question.accepts(input)
              ? () => widget.onAnswer(input)
              : null,
          child: Text(strings.confirm),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.text,
    required this.foreground,
    required this.background,
    this.icon,
    this.liveRegion = false,
  });

  final String text;
  final Color foreground;
  final Color background;
  final IconData? icon;
  final bool liveRegion;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: liveRegion,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon case final symbol?) ...[
              Icon(symbol, size: 14, color: foreground),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TimerBadge extends StatelessWidget {
  const _TimerBadge({required this.progress, required this.budget});

  final Animation<double> progress;
  final Duration budget;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final colors = context.colors;
    return AnimatedBuilder(
      animation: progress,
      builder: (_, _) {
        final remaining = 1 - progress.value;
        final seconds = (remaining * budget.inMilliseconds / 1000).ceil();
        final urgent = seconds <= 3;
        final color = urgent ? colors.red : colors.accent;
        return CustomPaint(
          foregroundPainter: _RRectProgressBorderPainter(
            progress: remaining,
            color: color,
          ),
          child: _Badge(
            text: strings.feedSecondsLeft(seconds),
            icon: Icons.timer_outlined,
            foreground: color,
            background: urgent ? colors.redLight : colors.lightAccent,
          ),
        );
      },
    );
  }
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.index,
    required this.text,
    required this.isSelected,
    required this.isCorrect,
    required this.answered,
    required this.onTap,
  });

  final int index;
  final String text;
  final bool isSelected;
  final bool isCorrect;
  final bool answered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strings = SerbiaStrings.of(context);
    final highlighted = answered && (isCorrect || isSelected);
    final foreground = highlighted
        ? Colors.white
        : answered
        ? colors.secondaryText
        : colors.primaryText;
    final background = highlighted
        ? (isCorrect ? colors.green : colors.red)
        : answered
        ? colors.gray
        : isSelected
        ? colors.lightAccent
        : colors.cardBackground;
    final icon = highlighted
        ? (isCorrect ? Icons.check_rounded : Icons.close_rounded)
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: !answered,
        selected: isSelected,
        label:
            '$text${highlighted ? ', ${isCorrect ? strings.correct : strings.incorrect}' : ''}',
        onTap: onTap,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            excludeFromSemantics: true,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: highlighted
                            ? Colors.white.withValues(alpha: .28)
                            : colors.gray,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: icon == null
                            ? Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colors.secondaryText,
                                ),
                              )
                            : Icon(icon, size: 17, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                          color: foreground,
                        ),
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
}

class _RRectProgressBorderPainter extends CustomPainter {
  const _RRectProgressBorderPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = (Offset.zero & size).deflate(1);
    const radius = Radius.circular(9);
    final path = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right - radius.x, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + radius.x), radius: radius)
      ..lineTo(rect.right, rect.bottom - radius.x)
      ..arcToPoint(Offset(rect.right - radius.x, rect.bottom), radius: radius)
      ..lineTo(rect.left + radius.x, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - radius.x), radius: radius)
      ..lineTo(rect.left, rect.top + radius.x)
      ..arcToPoint(Offset(rect.left + radius.x, rect.top), radius: radius)
      ..lineTo(rect.center.dx, rect.top);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_RRectProgressBorderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
