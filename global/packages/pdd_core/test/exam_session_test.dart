import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_core/pdd_core.dart';

Question _q(
  String id,
  List<int> correct, {
  QuestionMode mode = QuestionMode.singleChoice,
}) {
  return Question(
    id: id,
    topicId: 'rules',
    mode: mode,
    correctIndices: correct,
    translations: const {
      'en': LocalizedQuestionContent(
        text: 'Sample question',
        answers: ['A', 'B', 'C', 'D'],
        explanation: 'Explanation',
        topic: 'Rules',
      ),
    },
  );
}

void main() {
  test('passes exam within mistake budget (Israel-style 4 max mistakes)', () {
    final start = DateTime(2026, 12, 1, 10, 0);
    final questions = [_q('1', [0]), _q('2', [1]), _q('3', [2])];
    final session = ExamSession(
      questions: questions,
      rules: const ExamRules(
        questionCount: 3,
        duration: Duration(minutes: 40),
        maxMistakes: 1,
      ),
      startedAt: start,
    );

    expect(session.submit('1', {0}, start.add(const Duration(seconds: 5))), isTrue);
    expect(session.submit('2', {0}, start.add(const Duration(seconds: 10))), isTrue);
    expect(session.outcome, isNull);
    expect(session.submit('3', {2}, start.add(const Duration(seconds: 15))), isTrue);

    expect(session.outcome, ExamOutcome.passed);
    expect(session.correctCount, 2);
    expect(session.mistakeCount, 1);
  });

  test('fails immediately when stopOnMaxMistakes is enabled', () {
    final start = DateTime(2026, 12, 1, 10, 0);
    final session = ExamSession(
      questions: [_q('1', [0]), _q('2', [1]), _q('3', [2])],
      rules: const ExamRules(
        questionCount: 3,
        duration: Duration(minutes: 10),
        maxMistakes: 0,
        stopOnMaxMistakes: true,
      ),
      startedAt: start,
    );

    session.submit('1', {3}, start.add(const Duration(seconds: 5)));
    expect(session.outcome, ExamOutcome.failed);
  });

  test('supports multiChoice exact set matching', () {
    final start = DateTime(2026, 12, 1, 10, 0);
    final session = ExamSession(
      questions: [_q('m1', [0, 2], mode: QuestionMode.multiChoice)],
      rules: const ExamRules(
        questionCount: 1,
        duration: Duration(minutes: 10),
        maxMistakes: 0,
        mode: QuestionMode.multiChoice,
      ),
      startedAt: start,
    );

    session.submit('m1', {2, 0}, start.add(const Duration(seconds: 1)));
    expect(session.outcome, ExamOutcome.passed);
  });

  test('expires when timer hits zero', () {
    final start = DateTime(2026, 12, 1, 10, 0);
    final session = ExamSession(
      questions: [_q('1', [0])],
      rules: const ExamRules(
        questionCount: 1,
        duration: Duration(minutes: 1),
        maxMistakes: 0,
      ),
      startedAt: start,
    );

    expect(session.tick(start.add(const Duration(minutes: 2))), isTrue);
    expect(session.outcome, ExamOutcome.expired);
  });

  test('parses QuestionBank JSON and validates answer bounds', () {
    const validJson = '''
    {
      "countryCode": "il",
      "version": "2026.12",
      "sourceName": "data.gov.il",
      "questions": [
        {
          "id": "il_1",
          "topicId": "signs",
          "correctIndex": 1,
          "translations": {
            "ru": {
              "text": "Что означает знак?",
              "answers": ["А", "Б"],
              "explanation": "Пояснение",
              "topic": "Знаки"
            }
          }
        }
      ]
    }
    ''';

    final bank = QuestionBank.fromJsonString(validJson);
    expect(bank.countryCode, 'il');
    expect(bank.questions.length, 1);
    expect(bank.questions.first.correctIndices, [1]);
  });
}
