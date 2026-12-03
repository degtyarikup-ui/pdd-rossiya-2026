import 'dart:math';

import 'catalog.dart';

class SerbiaExam {
  SerbiaExam({
    required Iterable<SerbiaQuestion> questions,
    DateTime? startedAt,
    this.duration = standardDuration,
  }) : questions = List.unmodifiable(questions),
       startedAt = startedAt ?? DateTime.now() {
    _questionsById = {
      for (final question in this.questions) question.id: question,
    };
    if (this.questions.isEmpty ||
        _questionsById.length != this.questions.length) {
      throw ArgumentError(
        'The exam requires a nonempty list of unique questions',
      );
    }
    if (duration <= Duration.zero) {
      throw ArgumentError.value(duration, 'duration', 'Must be positive');
    }
  }

  factory SerbiaExam.practice(
    SerbiaCatalog catalog, {
    Random? random,
    DateTime? startedAt,
  }) {
    if (catalog.questions.length < practiceQuestionCount) {
      throw StateError('Insufficient questions for a full practice exam');
    }
    final shuffled = [...catalog.questions]..shuffle(random);
    return SerbiaExam(
      questions: shuffled.take(practiceQuestionCount),
      startedAt: startedAt,
    );
  }

  static const standardDuration = Duration(minutes: 45);
  static const passPercent = 85;

  /// The size used by the existing app's practice exam.
  static const practiceQuestionCount = 41;

  final List<SerbiaQuestion> questions;
  final DateTime startedAt;
  final Duration duration;
  late final Map<String, SerbiaQuestion> _questionsById;
  final _answers = <String, SerbiaAnswerSelection>{};
  SerbiaPracticeExamResult? _result;

  DateTime get deadline => startedAt.add(duration);
  bool get isFinished => _result != null;

  bool isExpiredAt(DateTime now) => !now.isBefore(deadline);

  Duration remainingAt(DateTime now) {
    if (isFinished || isExpiredAt(now)) return Duration.zero;
    if (now.isBefore(startedAt)) return duration;
    return deadline.difference(now);
  }

  SerbiaAnswerSelection? answerFor(String questionId) => _answers[questionId];

  bool answer(
    String questionId,
    SerbiaAnswerSelection selection, {
    DateTime? now,
  }) {
    if (isFinished || isExpiredAt(now ?? DateTime.now())) return false;
    final question = _questionsById[questionId];
    if (question == null) return false;
    if (selection.isEmpty) {
      _answers.remove(questionId);
      return true;
    }
    if (!question.accepts(selection)) return false;
    _answers[questionId] = selection;
    return true;
  }

  SerbiaPracticeExamResult finish({DateTime? now}) {
    final previousResult = _result;
    if (previousResult != null) return previousResult;

    var maxPoints = 0;
    var earnedPoints = 0;
    var correctCount = 0;
    var wrongCount = 0;
    var unansweredCount = 0;
    for (final question in questions) {
      maxPoints += question.points;
      final selection = _answers[question.id];
      if (selection == null) {
        unansweredCount++;
      } else if (question.isCorrect(selection)) {
        earnedPoints += question.points;
        correctCount++;
      } else {
        wrongCount++;
      }
    }

    var finishedAt = now ?? DateTime.now();
    if (finishedAt.isBefore(startedAt)) finishedAt = startedAt;
    if (finishedAt.isAfter(deadline)) finishedAt = deadline;
    return _result = SerbiaPracticeExamResult._(
      earnedPoints: earnedPoints,
      maxPoints: maxPoints,
      correctCount: correctCount,
      wrongCount: wrongCount,
      unansweredCount: unansweredCount,
      finishedAt: finishedAt,
    );
  }
}

class SerbiaPracticeExamResult {
  const SerbiaPracticeExamResult._({
    required this.earnedPoints,
    required this.maxPoints,
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
    required this.finishedAt,
  });

  final int earnedPoints;
  final int maxPoints;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final DateTime finishedAt;

  int get percentage => earnedPoints * 100 ~/ maxPoints;
  bool get passed => earnedPoints * 100 >= maxPoints * SerbiaExam.passPercent;
}
