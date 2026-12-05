import 'dart:convert';

import 'package:flutter/services.dart';

const _assetRoot = 'assets/countries/rs';
const _dataRoot = '$_assetRoot/questions';

enum SerbiaQuestionKind { singleChoice, multipleChoice, numeric }

class SerbiaAnswer {
  const SerbiaAnswer({required this.text, required this.correct});

  final String text;
  final bool correct;
}

class SerbiaAnswerSelection {
  SerbiaAnswerSelection({Iterable<int> indexes = const [], this.number})
    : indexes = Set.unmodifiable(indexes);

  final Set<int> indexes;
  final String? number;

  bool get isEmpty => indexes.isEmpty && (number?.trim().isEmpty ?? true);
}

class SerbiaQuestion {
  SerbiaQuestion({
    required this.id,
    required this.question,
    required Iterable<SerbiaAnswer> answers,
    required this.points,
    this.imageAsset,
    this.comment = '',
    Iterable<String> pddPoints = const [],
    Iterable<String> topics = const [],
    this.ticketNumber,
    this.numericAnswer,
  }) : answers = List.unmodifiable(answers),
       pddPoints = List.unmodifiable(pddPoints),
       topics = List.unmodifiable(topics) {
    if (id.trim().isEmpty || question.trim().isEmpty || points <= 0) {
      throw FormatException('Invalid question: $id');
    }

    correctIndexes = Set.unmodifiable({
      for (var index = 0; index < this.answers.length; index++)
        if (this.answers[index].correct) index,
    });

    if (numericAnswer != null) {
      if (this.answers.isNotEmpty || _normalizeNumber(numericAnswer) == null) {
        throw FormatException('Invalid numeric answer for $id');
      }
      kind = SerbiaQuestionKind.numeric;
    } else {
      if (this.answers.length < 2 ||
          correctIndexes.isEmpty ||
          this.answers.any((answer) => answer.text.trim().isEmpty)) {
        throw FormatException('Invalid answer options for $id');
      }
      kind = correctIndexes.length > 1
          ? SerbiaQuestionKind.multipleChoice
          : SerbiaQuestionKind.singleChoice;
    }
  }

  factory SerbiaQuestion.fromJson(Map<String, dynamic> json) {
    final image = json['image'] as String?;
    final answerData = (json['answers'] as List<dynamic>?) ?? const [];
    return SerbiaQuestion(
      id: json['id'] as String,
      question: json['question'] as String,
      answers: answerData.map((answer) {
        final row = answer as Map<String, dynamic>;
        return SerbiaAnswer(
          text: row['text'] as String,
          correct: row['correct'] as bool,
        );
      }),
      points: json['points'] as int,
      imageAsset: image == null
          ? null
          : '$_assetRoot/images/questions_ab/$image.webp',
      comment: (json['comment'] as String?) ?? '',
      pddPoints:
          (json['pddPoints'] as List<dynamic>?)?.cast<String>() ?? const [],
      topics: (json['topic'] as List<dynamic>?)?.cast<String>() ?? const [],
      ticketNumber: json['ticketNumber'] as int?,
      numericAnswer: json['numericAnswer']?.toString(),
    );
  }

  final String id;
  final String question;
  final List<SerbiaAnswer> answers;
  final int points;
  final String? imageAsset;
  final String comment;
  final List<String> pddPoints;
  final List<String> topics;
  final int? ticketNumber;
  final String? numericAnswer;
  late final SerbiaQuestionKind kind;
  late final Set<int> correctIndexes;

  bool accepts(SerbiaAnswerSelection selection) {
    if (kind == SerbiaQuestionKind.numeric) {
      return selection.indexes.isEmpty &&
          _normalizeNumber(selection.number) != null;
    }
    if (selection.number != null || selection.indexes.isEmpty) return false;
    if (kind == SerbiaQuestionKind.singleChoice &&
        selection.indexes.length != 1) {
      return false;
    }
    return selection.indexes.every(
      (index) => index >= 0 && index < answers.length,
    );
  }

  bool isCorrect(SerbiaAnswerSelection selection) {
    if (!accepts(selection)) return false;
    if (kind == SerbiaQuestionKind.numeric) {
      return _normalizeNumber(selection.number) ==
          _normalizeNumber(numericAnswer);
    }
    return selection.indexes.length == correctIndexes.length &&
        correctIndexes.containsAll(selection.indexes);
  }
}

final _decimalNumber = RegExp(r'^([+-]?)([0-9]*)(?:[.,]([0-9]+))?$');
final _leadingZero = RegExp(r'^0+');
final _trailingZero = RegExp(r'0+$');

String? _normalizeNumber(String? value) {
  if (value == null) return null;
  final match = _decimalNumber.firstMatch(value.trim());
  if (match == null) return null;

  final rawInteger = match.group(2)!;
  final rawFraction = match.group(3) ?? '';
  if (rawInteger.isEmpty && rawFraction.isEmpty) return null;

  final digits = rawInteger.replaceFirst(_leadingZero, '');
  final integer = digits.isEmpty ? '0' : digits;
  final fraction = rawFraction.replaceFirst(_trailingZero, '');
  if (integer == '0' && fraction.isEmpty) return '0';
  final sign = match.group(1) == '-' ? '-' : '';
  return fraction.isEmpty ? '$sign$integer' : '$sign$integer.$fraction';
}

class SerbiaTicket {
  SerbiaTicket(this.number, Iterable<SerbiaQuestion> questions)
    : questions = List.unmodifiable(questions);

  final int number;
  final List<SerbiaQuestion> questions;
}

class SerbiaTopic {
  SerbiaTopic(this.name, Iterable<SerbiaQuestion> questions)
    : questions = List.unmodifiable(questions);

  final String name;
  final List<SerbiaQuestion> questions;
}

class SerbiaSign {
  const SerbiaSign({
    required this.number,
    required this.title,
    required this.description,
    required this.imageAsset,
  });

  factory SerbiaSign.fromJson(Map<String, dynamic> json) => SerbiaSign(
    number: json['number'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    imageAsset: '$_assetRoot/images/signs/${json['image'] as String}',
  );

  final String number;
  final String title;
  final String description;
  final String imageAsset;
}

class SerbiaMarkup {
  const SerbiaMarkup({required this.title, required this.description});

  factory SerbiaMarkup.fromJson(Map<String, dynamic> json) => SerbiaMarkup(
    title: json['title'] as String,
    description: json['description'] as String,
  );

  final String title;
  final String description;
}

class SerbiaLawSection {
  const SerbiaLawSection({required this.title, required this.content});

  factory SerbiaLawSection.fromJson(Map<String, dynamic> json) =>
      SerbiaLawSection(
        title: json['title'] as String,
        content: json['content'] as String,
      );

  final String title;
  final String content;
}

class SerbiaCatalog {
  SerbiaCatalog._({
    required this.questions,
    required this.questionById,
    required this.tickets,
    required this.topics,
    required this.signs,
    required this.markup,
    required this.lawSections,
  });

  final List<SerbiaQuestion> questions;
  final Map<String, SerbiaQuestion> questionById;
  final List<SerbiaTicket> tickets;
  final List<SerbiaTopic> topics;
  final Map<String, List<SerbiaSign>> signs;
  final Map<String, List<SerbiaMarkup>> markup;
  final List<SerbiaLawSection> lawSections;

  static Future<SerbiaCatalog> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final [questionsText, signsText, markupText, lawText] = await Future.wait([
      assets.loadString('$_dataRoot/official_questions.json'),
      assets.loadString('$_dataRoot/signs.json'),
      assets.loadString('$_dataRoot/markup.json'),
      assets.loadString('$_dataRoot/pdd_sections.json'),
    ]);

    final questions = (jsonDecode(questionsText) as List)
        .cast<Map<String, dynamic>>()
        .map(SerbiaQuestion.fromJson)
        .toList();
    final questionById = <String, SerbiaQuestion>{};
    final ticketQuestions = <int, List<SerbiaQuestion>>{};
    final topicQuestions = <String, List<SerbiaQuestion>>{};
    for (final question in questions) {
      if (questionById.containsKey(question.id)) {
        throw FormatException('Duplicate question ID: ${question.id}');
      }
      questionById[question.id] = question;
      if (question.ticketNumber case final number?) {
        (ticketQuestions[number] ??= []).add(question);
      }
      for (final topic in question.topics) {
        (topicQuestions[topic] ??= []).add(question);
      }
    }

    final signsData = jsonDecode(signsText) as Map<String, dynamic>;
    final markupData = jsonDecode(markupText) as Map<String, dynamic>;
    final lawData = (jsonDecode(lawText) as List).cast<Map<String, dynamic>>();
    final ticketNumbers = ticketQuestions.keys.toList()..sort();

    return SerbiaCatalog._(
      questions: List.unmodifiable(questions),
      questionById: Map.unmodifiable(questionById),
      tickets: List.unmodifiable(
        ticketNumbers.map(
          (number) => SerbiaTicket(number, ticketQuestions[number]!),
        ),
      ),
      topics: List.unmodifiable(
        topicQuestions.entries.map(
          (entry) => SerbiaTopic(entry.key, entry.value),
        ),
      ),
      signs: Map.unmodifiable(
        signsData.map(
          (group, rows) => MapEntry(
            group,
            List<SerbiaSign>.unmodifiable(
              (rows as Map<String, dynamic>).values
                  .cast<Map<String, dynamic>>()
                  .map(SerbiaSign.fromJson),
            ),
          ),
        ),
      ),
      markup: Map.unmodifiable(
        markupData.map(
          (group, rows) => MapEntry(
            group,
            List<SerbiaMarkup>.unmodifiable(
              (rows as List).cast<Map<String, dynamic>>().map(
                SerbiaMarkup.fromJson,
              ),
            ),
          ),
        ),
      ),
      lawSections: List.unmodifiable(lawData.map(SerbiaLawSection.fromJson)),
    );
  }
}
