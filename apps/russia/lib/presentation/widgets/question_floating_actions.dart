import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/presentation/widgets/ai_tutor_button.dart';

/// Keep the tutor anchored over the favourite button as video availability changes.
class QuestionFloatingActions extends StatelessWidget {
  const QuestionFloatingActions({
    super.key,
    this.videoButton,
    this.onTutorPressed,
    this.tutorLocked = false,
  });

  // miniEndFloat changes only the margin. Keep the circles centred over the star.
  static const location = FloatingActionButtonLocation.miniEndFloat;
  static const _margin =
      kFloatingActionButtonMargin - kMiniButtonOffsetAdjustment;
  static const double diameter = 52;

  // The final line can scroll above both controls and the gap to the footer.
  static const double scrollClearance =
      diameter * 2 + AppDimensions.spacingS + _margin + AppDimensions.spacingM;

  final Widget? videoButton;
  final VoidCallback? onTutorPressed;
  final bool tutorLocked;

  @override
  Widget build(BuildContext context) {
    if (videoButton == null && onTutorPressed == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        end: AppDimensions.screenPadding - _margin,
      ),
      child: SizedBox(
        width: AppDimensions.answerOptionHeight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppDimensions.spacingS,
          children: [
            ?videoButton,
            if (onTutorPressed case final open?)
              AiTutorButton(
                size: diameter,
                locked: tutorLocked,
                onPressed: open,
              ),
          ],
        ),
      ),
    );
  }
}
