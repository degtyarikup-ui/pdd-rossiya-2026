import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';

/// Закрепляет шапку раздела. Отступ после кнопок даёт место для размытия.
class AppTabBody extends StatelessWidget {
  const AppTabBody({
    super.key,
    required this.header,
    required this.child,
    this.headerPadding,
    this.backgroundColor,
  });

  final Widget? header;
  final Widget child;
  final EdgeInsets? headerPadding;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return AppHeaderColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding:
                headerPadding ??
                EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  MediaQuery.paddingOf(context).top + AppDimensions.spacingL,
                  AppDimensions.screenPadding,
                  AppDimensions.spacingL,
                ),
            child: header,
          ),
        Expanded(
          child: AppScrollFade(
            underHeader: header != null,
            backgroundColor: backgroundColor,
            child: child,
          ),
        ),
      ],
    );
  }
}

/// Единая шапка главных разделов («Обучение», «Профиль»):
/// название раздела слева и ряд квадратных кнопок 40×40 справа.
class AppTabHeader extends StatelessWidget {
  const AppTabHeader({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppChromeIconButton.size),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    title,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: MediaQuery.sizeOf(context).shortestSide >= 600
                          ? 32
                          : 27,
                      letterSpacing: -.55,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: AppDimensions.spacingM),
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: AppDimensions.spacingS),
              actions[i],
            ],
          ],
        ],
      ),
    );
  }
}

/// Кнопка техподдержки в шапке главных разделов.
class SupportChatChromeButton extends StatelessWidget {
  const SupportChatChromeButton({super.key, this.onTap});

  final VoidCallback? onTap;

  void _openSupport(BuildContext context) {
    HapticFeedbackHelper.tap();
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SupportChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final handler = onTap ?? () => _openSupport(context);
    return Semantics(
      button: true,
      label: appL10n.supportChatTitle,
      onTap: handler,
      excludeSemantics: true,
      child: Tooltip(
        message: appL10n.supportChatTitle,
        child: AppChromeIconButton(
          icon: Icons.chat_bubble_outline_rounded,
          onTap: handler,
        ),
      ),
    );
  }
}

/// Кнопка рейтинга 40×40 в шапке раздела «Обучение».
class RatingChromeButton extends StatelessWidget {
  const RatingChromeButton({
    super.key,
    required this.onTap,
    this.semanticsLabel,
  });

  final VoidCallback onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final label = semanticsLabel ?? appL10n.ratingTitle;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: appL10n.ratingTitle,
        child: AppChromeIconButton(
          icon: Icons.emoji_events_outlined,
          onTap: onTap,
        ),
      ),
    );
  }
}
