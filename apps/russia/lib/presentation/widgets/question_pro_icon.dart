import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/l10n/l10n.dart';

/// Both circular question actions use the same compact PRO label.
/// The surrounding button announces the feature and its access requirement.
class QuestionProIcon extends StatelessWidget {
  const QuestionProIcon({super.key, required this.icon, this.small = false});
  final Widget icon;
  final bool small;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(height: 1),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Text(
          appL10n.premiumBadgeShort,
          style: TextStyle(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w900,
            fontSize: small ? 9 : 10,
            letterSpacing: .35,
            height: 1.05,
          ),
        ),
      ),
    ],
  );
}
