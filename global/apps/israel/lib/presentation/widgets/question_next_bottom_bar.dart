import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_israel/presentation/widgets/question_action_icon.dart';
import 'package:pdd_israel/presentation/widgets/question_tutor_action.dart';

/// Квадратная кнопка переключения избранного, выровненная по высоте
/// основной кнопки перехода к следующему вопросу.
class QuestionFavoriteButton extends StatelessWidget {
  const QuestionFavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onPressed,
    this.size = AppDimensions.answerOptionHeight,
  });

  final bool isFavorite;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tooltip = isFavorite
        ? appL10n.removeFromFavorites
        : appL10n.addToFavorites;

    return Semantics(
      toggled: isFavorite,
      child: Tooltip(
        message: tooltip,
        child: AppPressFeedback(
          enabled: onPressed != null,
          child: Material(
            color: isFavorite ? colors.goldFill : colors.gray,
            borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              splashFactory: NoSplash.splashFactory,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: _ToggleIcon(
                    active: isFavorite,
                    icon: QuestionActionIcon(
                      QuestionSymbol.favorite,
                      filled: isFavorite,
                      color: isFavorite ? colors.white : colors.primaryText,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Move a single glyph so two outlines never overlap during a toggle.
/// Starting at the current value also keeps already-saved questions still.
class _ToggleIcon extends StatelessWidget {
  const _ToggleIcon({required this.active, required this.icon});

  final bool active;
  final QuestionActionIcon icon;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: active ? 1.0 : 0.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 230),
    curve: Curves.easeOut,
    child: icon,
    builder: (context, value, child) {
      final pulse = math.sin(math.pi * value);
      if (icon.symbol == QuestionSymbol.favorite) {
        return Transform.scale(scale: 1 + .16 * pulse, child: child);
      }
      return Transform.rotate(
        angle: -.20 * pulse,
        alignment: Alignment.bottomCenter,
        child: child,
      );
    },
  );
}

class _HintButton extends StatelessWidget {
  const _HintButton({required this.expanded, required this.onPressed});

  final bool expanded;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final action = expanded ? appL10n.hideHint : appL10n.showHint;
    final iconColor = onPressed == null
        ? colors.secondaryText
        : expanded
        ? colors.white
        : colors.primaryText;

    // Keep the visible label and layout stable; only the spoken action changes.
    return Semantics(
      expanded: expanded,
      child: Tooltip(
        message: action,
        excludeFromSemantics: true,
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: expanded ? colors.white : colors.primaryText,
            backgroundColor: expanded ? colors.accentFill : colors.gray,
            splashFactory: NoSplash.splashFactory,
            animationDuration: Duration.zero,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
            ),
          ),
          onPressed: onPressed,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ToggleIcon(
                  active: expanded,
                  icon: QuestionActionIcon(
                    QuestionSymbol.hint,
                    color: iconColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  appL10n.hint,
                  semanticsLabel: action,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The hint and next-question actions share the space next to the favourite.
class QuestionNextBottomBar extends StatelessWidget {
  const QuestionNextBottomBar({
    super.key,
    required this.actionLabel,
    required this.onAction,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onTutorPressed,
    this.backgroundColor,
    this.showFavorite = true,
  }) : hintExpanded = null;

  const QuestionNextBottomBar.hint({
    super.key,
    required bool expanded,
    required VoidCallback? onToggleHint,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onTutorPressed,
    this.backgroundColor,
    required this.showFavorite,
  }) : hintExpanded = expanded,
       onAction = onToggleHint,
       actionLabel = '';

  final Color? backgroundColor;
  final String actionLabel;
  final VoidCallback? onAction;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback onTutorPressed;
  final bool showFavorite;
  final bool? hintExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hint = hintExpanded;
    final tutorOnly = hint != null && onAction == null;
    final Widget primary;
    if (tutorOnly) {
      primary = QuestionTutorAction(expanded: true, onPressed: onTutorPressed);
    } else if (hint != null) {
      primary = _HintButton(expanded: hint, onPressed: onAction);
    } else {
      primary = ElevatedButton(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, AppDimensions.answerOptionHeight),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          splashFactory: NoSplash.splashFactory,
        ),
        onPressed: onAction,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(actionLabel, maxLines: 1, textAlign: TextAlign.center),
        ),
      );
    }
    final mainButton = SizedBox(
      height: AppDimensions.answerOptionHeight,
      child: AppPressFeedback(
        enabled: tutorOnly || onAction != null,
        pressedScale: .975,
        child: primary,
      ),
    );
    return ColoredBox(
      color: backgroundColor ?? colors.cardBackground,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenPadding,
            vertical: AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              Expanded(child: mainButton),
              if (!tutorOnly) ...[
                const SizedBox(width: AppDimensions.spacingS),
                QuestionTutorAction(onPressed: onTutorPressed),
              ],
              if (showFavorite) ...[
                const SizedBox(width: AppDimensions.spacingS),
                QuestionFavoriteButton(
                  isFavorite: isFavorite,
                  onPressed: onToggleFavorite,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
