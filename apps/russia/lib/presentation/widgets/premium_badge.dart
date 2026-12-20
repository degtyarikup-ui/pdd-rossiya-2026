import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/l10n/l10n.dart';

/// Subscription marker. The word is still legible without colour, e.g. in
/// greyscale. A labelled control supplies its own localized accessibility text.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({
    super.key,
    this.label,
    this.compact = true,
    this.onColoredSurface = false,
  });

  // Use the same graphite as the dark theme's neutral controls. Only the
  // surrounding surface changes, so the brand lime stays identical.
  static Color get buttonBackground => AppThemeColors.dark.gray;
  static Color get buttonForeground => AppThemeColors.dark.primaryText;

  final String? label;
  final bool compact;
  final bool onColoredSurface;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.premiumLime,
        borderRadius: BorderRadius.circular(compact ? 5 : 8),
        border: onColoredSurface || AppColors.of(context).isDark
            ? null
            : Border.all(
                color: buttonBackground,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 5 : 9,
          vertical: compact ? 3 : 5,
        ),
        child: Text(
          label ?? appL10n.premiumBadgeShort,
          maxLines: 1,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: compact ? 10 : 12,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: compact ? .2 : 0,
          ),
        ),
      ),
    ),
  );
}
