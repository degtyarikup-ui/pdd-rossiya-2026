import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/l10n/l10n.dart';

/// Subscription marker. The word is still legible without colour, e.g. in
/// greyscale. A labelled control supplies its own localized accessibility text.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key, this.onColoredSurface = false})
    : _locked = false;

  /// A locked card uses a larger label and a padlock over its artwork.
  /// Active subscriptions keep the compact PRO mark without a lock.
  const PremiumBadge.locked({super.key})
    : onColoredSurface = true,
      _locked = true;

  // Use the same graphite as the dark theme's neutral controls. Only the
  // surrounding surface changes, so the brand lime stays identical.
  static Color get buttonBackground => AppThemeColors.dark.gray;
  static Color get buttonForeground => AppThemeColors.dark.primaryText;

  final bool _locked;
  final bool onColoredSurface;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.premiumLime,
        borderRadius: BorderRadius.circular(_locked ? 8 : 5),
        border: onColoredSurface || AppColors.of(context).isDark
            ? null
            : Border.all(
                color: buttonBackground,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _locked ? 8 : 5,
          vertical: _locked ? 5 : 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 3,
          children: [
            if (_locked)
              const Icon(
                Icons.lock_rounded,
                size: 14,
                applyTextScaling: true,
                color: AppColors.primaryText,
              ),
            Text(
              appL10n.premiumBadgeShort,
              maxLines: 1,
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: _locked ? 12 : 10,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: .2,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
