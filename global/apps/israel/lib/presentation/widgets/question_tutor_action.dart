import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/ai_tutor_button.dart';

/// Use the hint slot when the current bank has no official commentary.
/// The tutor remains available beside Next without covering any answers.
class QuestionTutorAction extends StatelessWidget {
  const QuestionTutorAction({
    super.key,
    required this.onPressed,
    this.expanded = false,
  });

  final VoidCallback onPressed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return AiTutorButton(
        size: AppDimensions.answerOptionHeight,
        onPressed: onPressed,
      );
    }
    return TextButton(
      style: TextButton.styleFrom(
        backgroundColor: AppColors.premiumLime,
        foregroundColor: AppColors.primaryText,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 20),
            const SizedBox(width: 8),
            Text(
              appL10n.aiSheetTitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
