import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/presentation/widgets/ai_tutor_button.dart';

/// The end edge follows the reading direction, including Hebrew.
class QuestionFloatingActions extends StatelessWidget {
  const QuestionFloatingActions({super.key,required this.onTutorPressed});
  static const location = FloatingActionButtonLocation.miniEndFloat;
  static const _margin = kFloatingActionButtonMargin - kMiniButtonOffsetAdjustment;
  final VoidCallback onTutorPressed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: AppDimensions.screenPadding - _margin),
    child: SizedBox(width: AppDimensions.answerOptionHeight,
      child: Center(heightFactor: 1, child: AiTutorButton(size: 52,onPressed: onTutorPressed))),
  );
}
