import 'package:pdd_app/presentation/widgets/question_pro_icon.dart';
import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_app/presentation/widgets/question_action_icon.dart';
import 'package:pdd_app/presentation/widgets/question_floating_actions.dart';

typedef QuestionVideoAction = ({bool locked, VoidCallback onTap});

class QuestionVideoHintButton extends StatelessWidget {
  const QuestionVideoHintButton({super.key, required this.action});

  final QuestionVideoAction action;

  @override
  Widget build(BuildContext context) {
    final label = action.locked
        ? appL10n.videoHintPremiumRequired
        : appL10n.videoHint;
    final icon = QuestionActionIcon(
      QuestionSymbol.video,
      color: AppColors.primaryText,
      size: action.locked ? 21 : 26,
    );
    return Semantics(
      button: true,
      label: label,
      onTap: action.onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: AppPressFeedback(
          child: Material(
            color: AppColors.premiumLime,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: action.onTap,
              splashFactory: NoSplash.splashFactory,
              child: SizedBox.square(
                dimension: QuestionFloatingActions.diameter,
                child: Center(
                  child: action.locked ? QuestionProIcon(icon: icon) : icon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
