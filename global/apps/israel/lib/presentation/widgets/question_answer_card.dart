import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';

/// Exam pages can mark a choice without passing the solution to the view.
enum AnswerMark { idle, selected, muted, hinted, correct, incorrect }

/// Keeps the text and number in place when the answer is revealed.
class QuestionAnswerCard extends StatelessWidget {
  const QuestionAnswerCard({
    super.key,
    required this.number,
    required this.text,
    required this.mark,
    required this.keyPrefix,
    this.onTap,
  });

  final int number;
  final String text;
  final AnswerMark mark;
  final String keyPrefix;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final compact = MediaQuery.sizeOf(context).width < 360;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 170);
    final (tint, background, icon, label) = switch (mark) {
      AnswerMark.correct => (
        colors.green,
        colors.greenLight,
        Icons.check_rounded,
        appL10n.studyCorrectShort,
      ),
      AnswerMark.incorrect => (
        colors.red,
        colors.redLight,
        Icons.close_rounded,
        appL10n.mistakeLabel,
      ),
      AnswerMark.selected => (colors.accent, colors.lightAccent, null, null),
      AnswerMark.hinted => (colors.green, colors.cardBackground, null, null),
      _ => (null, colors.cardBackground, null, null),
    };
    // The outline is drawn on a tinted surface, the number on a solid fill.
    final markerColor = switch (mark) {
      AnswerMark.correct || AnswerMark.hinted => colors.greenFill,
      AnswerMark.incorrect => colors.redFill,
      AnswerMark.selected => colors.accentFill,
      AnswerMark.muted => colors.gray,
      AnswerMark.idle => colors.lightAccent,
    };
    final mutedInk = colors.secondaryText;
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    return Semantics(
      selected: mark == AnswerMark.selected ? true : null,
      child: AppPressFeedback(
        enabled: onTap != null,
        pressedScale: .98,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          decoration: BoxDecoration(color: background, borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: tint ?? Colors.transparent, width: 1.5),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: markerColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AnimatedSwitcher(
                        duration: duration,
                        child: icon != null
                            ? Icon(
                                icon,
                                semanticLabel: label,
                                key: ValueKey(
                                  '${keyPrefix}_answer_${mark == AnswerMark.correct ? "check" : "close"}',
                                ),
                                color: colors.white,
                                size: 19,
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$number',
                                  key: ValueKey(
                                    '${keyPrefix}_answer_num_$number',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: tint != null
                                        ? colors.white
                                        : mark == AnswerMark.muted
                                        ? mutedInk
                                        : colors.accent,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    SizedBox(width: compact ? 10 : 12),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: mark == AnswerMark.muted
                              ? mutedInk
                              : colors.primaryText,
                          height: 1.35,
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
