import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/l10n/l10n.dart';

/// Shared count of correct answers, including partially filled final sets.
class QuestionProgress extends StatelessWidget {
  const QuestionProgress({
    super.key,
    required this.correct,
    required this.total,
    required this.color,
  });

  final int correct;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label:
          '${appL10n.studyCorrectShort} ${appL10n.valueOfTotal(correct, total)}',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: LinearProgressIndicator(
              minHeight: 6,
              value: total == 0 ? 0 : correct / total,
              color: color,
              backgroundColor: colors.lightBlueGray,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$correct/$total',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: correct == 0 ? colors.secondaryText : colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
