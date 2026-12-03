import 'package:flutter/material.dart';
import 'package:pdd_ui/exam_hero.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExamHeroCard extends StatelessWidget {
  const ExamHeroCard({
    super.key,
    required this.height,
    required this.title,
    required this.questionsBadge,
    required this.timeBadge,
    required this.categoryBadge,
    required this.onTap,
  });

  final double height;
  final String title;
  final String questionsBadge;
  final String timeBadge;
  final String categoryBadge;
  final VoidCallback onTap;

  static const _preferenceKey = 'rs_home_exam_concept_index';
  static final _concepts = ExamCardConcept.values
      .where((concept) => concept != ExamCardConcept.signU)
      .toList(growable: false);

  static Future<ExamCardConcept> _rotateConcept() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getInt(_preferenceKey) ?? 0;
      final index = current % _concepts.length;
      await prefs.setInt(_preferenceKey, (index + 1) % _concepts.length);
      return _concepts[index];
    } catch (_) {
      return ExamCardConcept.license;
    }
  }

  @override
  Widget build(BuildContext context) => PddExamHeroCard(
    height: height,
    title: title,
    questionsBadge: questionsBadge,
    timeBadge: timeBadge,
    categoryBadge: categoryBadge,
    selectConcept: _rotateConcept,
    onTap: onTap,
  );
}
