import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';

/// Квадратная кнопка-иконка «хром» приложения (закрыть, назад, поделиться…).
///
/// По умолчанию — нейтральная (подложка [AppColors.cardBackground], тёмная
/// иконка). Цвета можно переопределить, не ломая существующие вызовы: напр.
/// синяя кнопка «поделиться» — `backgroundColor: AppColors.accentFill`,
/// `iconColor: AppColors.white`.
class AppChromeIconButton extends StatelessWidget {
  const AppChromeIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.backgroundColor,
    this.iconColor,
  });

  static const double size = 40;
  static const double radius = 12;

  final IconData icon;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: backgroundColor ?? colors.cardBackground,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: 18, color: iconColor ?? colors.primaryText),
        ),
      ),
    );
  }
}
