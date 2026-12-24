import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_tab_header.dart';

/// Detail screens share the tab typography and keep the back target at the
/// leading edge even with large text or a right-to-left interface.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.inset = AppDimensions.screenPadding,
    this.backIcon = Icons.arrow_back_ios_new_rounded,
    this.actions = const [],
  });

  final String title;
  final double inset;
  final IconData backIcon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: inset,
      vertical: MediaQuery.sizeOf(context).height < 420
          ? AppDimensions.spacingS
          : AppDimensions.spacingL,
    ),
    child: Row(
      children: [
        Tooltip(
          message: MaterialLocalizations.of(context).backButtonTooltip,
          child: AppChromeIconButton(
            icon: backIcon,
            onTap: () {
              HapticFeedbackHelper.tap();
              Navigator.maybePop(context);
            },
          ),
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Expanded(
          child: AppTabHeader(title: title, actions: actions),
        ),
      ],
    ),
  );
}
