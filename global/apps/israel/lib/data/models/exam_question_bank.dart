import 'dart:math';

import 'package:pdd_israel/core/config/country_config.dart';

class ExamQuestionBank {
  final List<Map<String, dynamic>> questions;
  final ExamRules rules;
  ExamQuestionBank(this.questions, this.rules);
  List<Map<String, dynamic>> mainQuestions(Random random) =>
      (questions.toList()..shuffle(random)).take(rules.mainCount).toList();
  List<Map<String, dynamic>> additionalQuestions({
    required Iterable<int> groups,
    required Set<String> usedIds,
    required Random random,
  }) => [];
}
