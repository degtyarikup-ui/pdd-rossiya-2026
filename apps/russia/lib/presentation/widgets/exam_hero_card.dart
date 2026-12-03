import 'package:flutter/material.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_ui/exam_hero.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:pdd_ui/exam_hero.dart' show ExamCardConcept;

class ExamHeroCard extends StatelessWidget {
  const ExamHeroCard({
    super.key,
    required this.height,
    required this.onTap,
    required this.questionsBadge,
    required this.timeBadge,
    required this.categoryBadge,
    this.forcedConcept,
  });

  final double height;
  final VoidCallback onTap;
  final String questionsBadge;
  final String timeBadge;
  final String categoryBadge;
  final ExamCardConcept? forcedConcept;

  static const _preferenceKey = 'home_exam_concept_index';

  static Rect fitArt({
    required Size card,
    required Rect badges,
    required Rect title,
  }) => PddExamHeroCard.fitArt(card: card, badges: badges, title: title);

  static Future<ExamCardConcept> getAndRotateConcept() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getInt(_preferenceKey) ?? 0;
      final next = (current + 1) % ExamCardConcept.values.length;
      await prefs.setInt(_preferenceKey, next);
      return ExamCardConcept.fromId(current);
    } catch (_) {
      return ExamCardConcept.signU;
    }
  }

  @override
  Widget build(BuildContext context) => PddExamHeroCard(
    height: height,
    title: appL10n.exam,
    questionsBadge: questionsBadge,
    timeBadge: timeBadge,
    categoryBadge: categoryBadge,
    initialConcept: ExamCardConcept.signU,
    forcedConcept: forcedConcept,
    selectConcept: getAndRotateConcept,
    countrySign: const _SignUPainter(),
    onTap: () {
      HapticFeedbackHelper.tap();
      onTap();
    },
  );
}

class ExamHeroArtwork extends StatelessWidget {
  const ExamHeroArtwork({super.key, this.concept = ExamCardConcept.license});
  final ExamCardConcept concept;

  @override
  Widget build(BuildContext context) =>
      PddExamHeroArtwork(concept: concept, countrySign: const _SignUPainter());
}

// Знак «Учебное транспортное средство»
class _SignUPainter extends ExamArtPainter {
  const _SignUPainter() : super(tilt: -6);

  @override
  void paintArt(Canvas canvas) {
    canvas.drawPath(
      roundedExamArtworkPolygon(const [
        Offset(0, -47),
        Offset(50, 39),
        Offset(-50, 39),
      ], 9),
      Paint()..color = ExamArtColors.red,
    );
    canvas.drawPath(
      roundedExamArtworkPolygon(const [
        Offset(0, -28),
        Offset(34, 30),
        Offset(-34, 30),
      ], 5),
      Paint()..color = ExamArtColors.paper,
    );
    final letter = TextPainter(
      text: const TextSpan(
        text: 'У',
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: ExamArtColors.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    letter.paint(canvas, Offset(-letter.width / 2, -14));
  }
}
