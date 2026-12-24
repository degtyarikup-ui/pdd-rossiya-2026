import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';

/// Чип номера вопроса в верхней навигационной полоске.
///
/// Единый вид для экзамена и обучения (билеты/ошибки/избранное/темы) — форма,
/// размер и типографика живут здесь, чтобы экраны не расходились.
///
/// Фон задаёт экран: экзамен прячет верность ответа, обучение её показывает.
/// Для уже отвеченных вопросов экзамена используется синий текст на светлом фоне.
class QuestionNumberChip extends StatelessWidget {
  const QuestionNumberChip({
    super.key,
    required this.number,
    required this.backgroundColor,
    required this.muted,
    required this.onTap,
    this.foregroundColor,
    this.trailingGap = 4,
  });

  /// Отображаемый номер (1-based).
  final int number;

  /// Цвет плашки — решает экран по состоянию вопроса.
  final Color backgroundColor;
  final Color? foregroundColor;

  /// true — нейтральный/предстоящий чип (серая цифра); false — белая.
  final bool muted;

  final VoidCallback? onTap;

  /// В полоске интервал входит в размер элемента, в сетке его задаёт родитель.
  final double trailingGap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(end: trailingGap),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color:
                        foregroundColor ??
                        (muted ? colors.secondaryText : colors.white),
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
