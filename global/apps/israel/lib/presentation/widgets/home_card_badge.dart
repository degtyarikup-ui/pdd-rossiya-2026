import 'package:flutter/material.dart';

/// Общая капсула-бейдж карточек на главной («Экзамен», счётчики «Ошибок»
/// и «Избранного»): единые шрифт, внутренние отступы и форма.
class HomeCardBadge extends StatelessWidget {
  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 5,
  );
  static const TextStyle textStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    letterSpacing: 0.2,
  );

  final String label;
  final Color backgroundColor;
  final Color textColor;

  const HomeCardBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    this.textColor = Colors.white,
  });

  const HomeCardBadge.count({
    super.key,
    required int count,
    int maxCount = 999,
    required this.backgroundColor,
    this.textColor = Colors.white,
  }) : assert(count >= 0, 'count must be non-negative'),
       assert(maxCount > 0, 'maxCount must be positive'),
       label = count > maxCount ? '$maxCount+' : '$count';

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(textStyle.copyWith(color: textColor));
    return Badge(
      backgroundColor: backgroundColor,
      textColor: textColor,
      padding: padding,
      textStyle: style,
      label: Text(label, maxLines: 1, softWrap: false),
    );
  }
}
