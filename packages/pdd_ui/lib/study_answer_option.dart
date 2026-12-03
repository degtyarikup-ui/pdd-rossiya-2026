import 'package:flutter/material.dart';
import 'package:pdd_ui/pdd_ui.dart';

class StudyAnswerOption extends StatelessWidget {
  const StudyAnswerOption({
    super.key,
    required this.index,
    required this.text,
    required this.isSelected,
    required this.isAnswered,
    required this.isCorrect,
    required this.onTap,
    this.isHinted = false,
    this.multiple = false,
  });
  final int index;
  final String text;
  final bool isSelected;
  final bool isAnswered;
  final bool isCorrect;
  final bool isHinted;
  final bool multiple;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Color backgroundColor;
    Color textColor;

    if (isAnswered) {
      if (isCorrect) {
        backgroundColor = colors.green;
        textColor = AppColors.white;
      } else if (isSelected) {
        backgroundColor = colors.red;
        textColor = AppColors.white;
      } else {
        backgroundColor = colors.gray;
        textColor = colors.secondaryText;
      }
    } else {
      backgroundColor = isSelected ? colors.lightAccent : colors.cardBackground;
      textColor = colors.primaryText;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(AppDimensions.spacingL),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
            border: Border.all(
              color: isHinted
                  ? colors.green
                  : isSelected && !isAnswered
                  ? colors.accent
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isAnswered
                      ? (isCorrect || isSelected
                            ? AppColors.white.withValues(alpha: 0.28)
                            : colors.gray)
                      : isSelected
                      ? colors.accent
                      : isHinted
                      ? colors.green
                      : colors.gray,
                  shape: multiple ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: multiple ? BorderRadius.circular(7) : null,
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: isAnswered && isCorrect
                        ? const Icon(
                            Icons.check_rounded,
                            key: ValueKey('training_answer_check'),
                            color: AppColors.white,
                            size: 16,
                          )
                        : isSelected && !isAnswered
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.white,
                            size: 16,
                          )
                        : isSelected
                        ? const Icon(
                            Icons.close_rounded,
                            key: ValueKey('training_answer_close'),
                            color: AppColors.white,
                            size: 16,
                          )
                        : Text(
                            '${index + 1}',
                            key: ValueKey('training_answer_num_${index + 1}'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isHinted
                                  ? AppColors.white
                                  : colors.secondaryText,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                    height: 1.35,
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
