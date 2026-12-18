import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/pdd_point_refs.dart';
import 'package:pdd_israel/data/services/pdd_point_index.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/pdd/pdd_screen.dart';

/// Текст разбора вопроса, в котором номера пунктов Правил кликабельны.
///
/// Один виджет на все экраны с разбором (обучение, разбор экзамена): раньше
/// комментарий рисовался одинаковым `Text` в двух местах, и любая правка
/// требовала помнить про оба.
class PddCommentText extends StatefulWidget {
  const PddCommentText(this.comment, {super.key});

  final String comment;

  @override
  State<PddCommentText> createState() => _PddCommentTextState();
}

class _PddCommentTextState extends State<PddCommentText> {
  /// Распознаватели живут ровно столько же, сколько построенные с ними спаны.
  /// Пересоздавать их в build() нельзя: перерисовка (хоть от setState
  /// родителя, хоть от hot reload) уничтожала бы распознаватель, который
  /// прямо сейчас участвует в разборе жеста, и тап переставал доходить.
  final List<TapGestureRecognizer> _recognizers = [];

  PddPointIndex? _index;
  String? _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang =
        Localizations.of<AppLocalizations>(
          context,
          AppLocalizations,
        )?.localeName ??
        appL10n.localeName;
    if (_lang == lang) return;
    _lang = lang;
    _index = PddPointIndex.cachedFor(lang);
    if (_index == null) {
      // Указатель строится один раз за запуск. Пока он не готов, показываем
      // обычный текст — это доли секунды и только при первом открытии разбора.
      PddPointIndex.load(lang).then((value) {
        if (!mounted || _lang != lang) return;
        setState(() {
          _index = value;
        });
      });
    }
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  InlineSpan? _buildSpan(AppThemeColors colors) {
    _clearRecognizers();

    final index = _index;
    final text = widget.comment;

    final baseStyle = TextStyle(
      fontSize: 14,
      color: colors.primaryText,
      height: 1.45,
    );

    final linkStyle = TextStyle(
      color: colors.accent,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: colors.accent,
    );

    // Ссылка живая, только если пункт действительно есть в тексте Правил.
    // Часть разборов ссылается на «Перечень неисправностей» — это отдельный
    // документ, вести туда некуда, и подчёркивать такое нельзя.
    final refs = index == null
        ? const <PddPointRef>[]
        : findPddPointRefs(
            text,
            lang: _lang ?? 'ru',
          ).where((r) => index.contains(r.point)).toList();

    if (refs.isEmpty) {
      return null;
    }

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final ref in refs) {
      if (ref.start < cursor) continue; // перекрытие — пропускаем
      if (ref.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, ref.start)));
      }
      final point = ref.point;
      final recognizer = TapGestureRecognizer()..onTap = () => _open(point);
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(
          text: text.substring(ref.start, ref.end),
          style: linkStyle,
          recognizer: recognizer,
        ),
      );
      cursor = ref.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  void _open(String point) {
    final section = _index?.sectionOf(point);
    if (section == null || !mounted) return;
    HapticFeedbackHelper.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PddDetailScreen(
          title: section['title'] ?? '',
          content: section['content'] ?? '',
          highlightPoint: point,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final span = _buildSpan(colors);
    final baseStyle = TextStyle(
      fontSize: 14,
      color: colors.primaryText,
      height: 1.45,
    );
    if (span == null) return Text(widget.comment, style: baseStyle);
    return Text.rich(span);
  }
}
