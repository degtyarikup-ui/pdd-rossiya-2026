import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/presentation/widgets/ai_tutor_button.dart';

/// Keep the tutor anchored over the favourite button as video availability changes.
class QuestionFloatingActions extends StatelessWidget {
  const QuestionFloatingActions({
    super.key,
    this.videoButton,
    this.onTutorPressed,
  });

  static const double diameter = 52;

  // The final line can scroll above both controls and the gap to the footer.
  static const double scrollClearance =
      diameter * 2 +
      AppDimensions.spacingS +
      AppDimensions.screenPadding +
      AppDimensions.spacingM;

  final Widget? videoButton;
  final VoidCallback? onTutorPressed;

  @override
  Widget build(BuildContext context) {
    if (videoButton == null && onTutorPressed == null) {
      return const SizedBox.shrink();
    }
    const inset = AppDimensions.screenPadding - kFloatingActionButtonMargin;
    return Padding(
      padding: const EdgeInsets.only(right: inset, bottom: inset),
      child: SizedBox(
        width: AppDimensions.answerOptionHeight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppDimensions.spacingS,
          children: [
            ?videoButton,
            if (onTutorPressed case final open?)
              AiTutorButton(size: diameter, onPressed: open),
          ],
        ),
      ),
    );
  }
}
