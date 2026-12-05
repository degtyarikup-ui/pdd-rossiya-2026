import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/exam.dart';

void main() {
  final start = DateTime.utc(2026, 12, 3);

  test(
    'passes at exactly 85 percent by points and fails below the threshold',
    () {
      final questions = [
        for (var index = 0; index < 7; index++)
          _choice('q-$index', points: index == 6 ? 2 : 3),
      ];
      final exam = SerbiaExam(questions: questions, startedAt: start);
      for (final question in questions.skip(1)) {
        expect(
          exam.answer(
            question.id,
            SerbiaAnswerSelection(indexes: [0]),
            now: start,
          ),
          isTrue,
        );
      }
      final result = exam.finish(now: start);

      expect(result.earnedPoints, 17);
      expect(result.maxPoints, 20);
      expect(result.passed, isTrue);
      expect(result.percentage, 85);
      expect(result.correctCount, 6);
      expect(result.unansweredCount, 1);

      final failed = SerbiaExam(questions: questions, startedAt: start);
      for (final question in questions.take(5)) {
        failed.answer(
          question.id,
          SerbiaAnswerSelection(indexes: [0]),
          now: start,
        );
      }
      failed.answer(
        questions[5].id,
        SerbiaAnswerSelection(indexes: [1]),
        now: start,
      );
      final failedResult = failed.finish(now: start);
      expect(failedResult.earnedPoints, 15);
      expect(failedResult.passed, isFalse);
      expect(failedResult.wrongCount, 1);
    },
  );

  test(
    'requires all correct selections and accepts a localized numeric answer',
    () {
      final multi = SerbiaQuestion.fromJson({
        'id': 'multi',
        'question': 'Primer sa više odgovora',
        'points': 3,
        'answers': [
          {'text': 'A', 'correct': true},
          {'text': 'B', 'correct': false},
          {'text': 'C', 'correct': true},
        ],
      });
      final numeric = SerbiaQuestion.fromJson({
        'id': 'numeric',
        'question': 'Primer sa brojem',
        'points': 2,
        'numericAnswer': '3.5',
      });

      expect(multi.kind, SerbiaQuestionKind.multipleChoice);
      expect(multi.isCorrect(SerbiaAnswerSelection(indexes: [2, 0])), isTrue);
      expect(multi.isCorrect(SerbiaAnswerSelection(indexes: [0])), isFalse);
      expect(
        multi.isCorrect(SerbiaAnswerSelection(indexes: [2, 0, 1])),
        isFalse,
      );
      expect(numeric.kind, SerbiaQuestionKind.numeric);
      expect(
        numeric.isCorrect(SerbiaAnswerSelection(number: ' 03,50 ')),
        isTrue,
      );
      expect(
        numeric.isCorrect(SerbiaAnswerSelection(number: '3,5 m')),
        isFalse,
      );
      expect(numeric.isCorrect(SerbiaAnswerSelection(number: '3,6')), isFalse);

      final exam = SerbiaExam(questions: [multi, numeric], startedAt: start);
      exam.answer(multi.id, SerbiaAnswerSelection(indexes: [0]), now: start);
      exam.answer(numeric.id, SerbiaAnswerSelection(number: '3,5'), now: start);
      expect(exam.finish(now: start).earnedPoints, 2);
    },
  );

  test('rejects late or invalid input and freezes the result', () {
    final exam = SerbiaExam(
      questions: [_choice('first'), _choice('second')],
      startedAt: start,
    );
    expect(
      exam.answer('first', SerbiaAnswerSelection(indexes: [3]), now: start),
      isFalse,
    );
    expect(
      exam.answer('unknown', SerbiaAnswerSelection(indexes: [0]), now: start),
      isFalse,
    );
    expect(
      exam.answer('first', SerbiaAnswerSelection(indexes: [0]), now: start),
      isTrue,
    );
    expect(exam.answer('first', SerbiaAnswerSelection(), now: start), isTrue);
    expect(exam.answerFor('first'), isNull);
    expect(
      exam.answer(
        'first',
        SerbiaAnswerSelection(indexes: [0]),
        now: exam.deadline.subtract(const Duration(milliseconds: 1)),
      ),
      isTrue,
    );
    expect(
      exam.answer(
        'second',
        SerbiaAnswerSelection(indexes: [0]),
        now: exam.deadline,
      ),
      isFalse,
    );
    expect(exam.remainingAt(exam.deadline), Duration.zero);

    final result = exam.finish(
      now: exam.deadline.add(const Duration(seconds: 1)),
    );
    expect(exam.isFinished, isTrue);
    expect(result.finishedAt, exam.deadline);
    expect(result.unansweredCount, 1);
    expect(
      exam.answer('first', SerbiaAnswerSelection(indexes: [1]), now: start),
      isFalse,
    );
    expect(exam.finish(now: start), same(result));
  });
}

SerbiaQuestion _choice(String id, {int points = 2}) => SerbiaQuestion(
  id: id,
  question: 'Primer pitanja',
  answers: const [
    SerbiaAnswer(text: 'A', correct: true),
    SerbiaAnswer(text: 'B', correct: false),
  ],
  points: points,
);
