import 'country_config.dart';
import 'question.dart';

enum ExamOutcome { passed, failed, expired, abandoned }

class ExamSession {
  final List<Question> questions;
  final ExamRules rules;
  final DateTime startedAt;
  final Map<String, Set<int>> _answers = {};
  ExamOutcome? _outcome;

  ExamSession({
    required this.questions,
    required this.rules,
    required this.startedAt,
  }) : assert(questions.isNotEmpty);

  Map<String, Set<int>> get answers => Map.unmodifiable(_answers);
  ExamOutcome? get outcome => _outcome;
  bool get isFinished => _outcome != null;

  Duration remaining(DateTime now) {
    final elapsed = now.difference(startedAt);
    final left = rules.duration - elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  int get answeredCount => _answers.length;

  int get correctCount {
    var count = 0;
    for (final q in questions) {
      final sel = _answers[q.id];
      if (sel != null && q.isCorrectSelection(sel)) {
        count++;
      }
    }
    return count;
  }

  int get mistakeCount {
    var count = 0;
    for (final q in questions) {
      final sel = _answers[q.id];
      if (sel != null && !q.isCorrectSelection(sel)) {
        count++;
      }
    }
    return count;
  }

  List<Question> get wrongQuestions {
    return questions
        .where((q) {
          final sel = _answers[q.id];
          return sel == null || !q.isCorrectSelection(sel);
        })
        .toList(growable: false);
  }

  bool tick(DateTime now) {
    if (_outcome != null) return false;
    if (remaining(now) == Duration.zero) {
      _outcome = ExamOutcome.expired;
      return true;
    }
    return false;
  }

  bool submit(String questionId, Set<int> selectedIndices, DateTime now) {
    if (_outcome != null) return false;
    if (tick(now)) return false;
    if (_answers.containsKey(questionId)) return false;
    if (selectedIndices.isEmpty) return false;

    final exists = questions.any((q) => q.id == questionId);
    if (!exists) return false;

    _answers[questionId] = Set<int>.unmodifiable(selectedIndices);

    if (rules.stopOnMaxMistakes && mistakeCount > rules.maxMistakes) {
      _outcome = ExamOutcome.failed;
      return true;
    }

    if (_answers.length == questions.length) {
      _outcome = mistakeCount <= rules.maxMistakes
          ? ExamOutcome.passed
          : ExamOutcome.failed;
    }
    return true;
  }

  void finishEarly(DateTime now) {
    if (_outcome != null) return;
    if (tick(now)) return;
    final unanswered = questions.length - _answers.length;
    final totalMistakes = mistakeCount + unanswered;
    _outcome = totalMistakes <= rules.maxMistakes
        ? ExamOutcome.passed
        : ExamOutcome.failed;
  }

  void abandon() {
    _outcome ??= ExamOutcome.abandoned;
  }
}
