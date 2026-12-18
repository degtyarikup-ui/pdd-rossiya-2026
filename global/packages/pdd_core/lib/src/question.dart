import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import 'country_config.dart';

class LocalizedQuestionContent {
  final String text;
  final List<String> answers;
  final String explanation;
  final String topic;
  final List<String> licenseClasses;

  const LocalizedQuestionContent({
    required this.text,
    required this.answers,
    required this.explanation,
    required this.topic,
    this.licenseClasses = const [],
  });

  factory LocalizedQuestionContent.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'] as List<dynamic>? ?? const [];
    return LocalizedQuestionContent(
      licenseClasses: (json['licenseClasses'] as List<dynamic>? ?? const [])
          .cast<String>(),
      text: (json['text'] as String? ?? '').trim(),
      answers: rawAnswers
          .map((e) => e.toString().trim())
          .toList(growable: false),
      explanation: (json['explanation'] as String? ?? '').trim(),
      topic: (json['topic'] as String? ?? '').trim(),
    );
  }
}

class Question {
  final String id;
  final String topicId;
  final QuestionMode mode;
  final List<int> correctIndices;
  final String? imageAsset;
  final String? imageUrl;
  final Map<String, LocalizedQuestionContent> translations;

  Question({
    required this.id,
    required this.topicId,
    required this.correctIndices,
    required this.translations,
    this.mode = QuestionMode.singleChoice,
    this.imageAsset,
    this.imageUrl,
  }) : assert(id.isNotEmpty),
       assert(correctIndices.isNotEmpty),
       assert(translations.isNotEmpty);

  LocalizedQuestionContent contentFor(String langCode, String fallbackCode) {
    return translations[langCode] ??
        translations[fallbackCode] ??
        translations.values.first;
  }

  bool isCorrectSelection(Set<int> selected) {
    final expected = correctIndices.toSet();
    return selected.length == expected.length && selected.containsAll(expected);
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    final modeStr = (json['mode'] as String? ?? 'singleChoice');
    final mode = QuestionMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => QuestionMode.singleChoice,
    );

    final rawCorrect = json['correctIndices'] as List<dynamic>?;
    final singleIndex = json['correctIndex'] as int?;
    final correctIndices = rawCorrect != null
        ? rawCorrect.map((e) => (e as num).toInt()).toList(growable: false)
        : (singleIndex != null ? [singleIndex] : const <int>[]);

    final rawTranslations =
        json['translations'] as Map<String, dynamic>? ?? const {};
    final translations = <String, LocalizedQuestionContent>{
      for (final entry in rawTranslations.entries)
        entry.key: LocalizedQuestionContent.fromJson(
          entry.value as Map<String, dynamic>,
        ),
    };

    if (correctIndices.isEmpty) {
      throw FormatException('Question ${json['id']} has no correct index');
    }
    for (final content in translations.values) {
      for (final idx in correctIndices) {
        if (idx < 0 || idx >= content.answers.length) {
          throw FormatException(
            'Question ${json['id']} correct index $idx out of bounds',
          );
        }
      }
    }

    return Question(
      id: json['id'].toString(),
      topicId: (json['topicId'] ?? 'general').toString(),
      mode: mode,
      correctIndices: correctIndices,
      imageAsset: json['imageAsset'] as String?,
      imageUrl: json['imageUrl'] as String?,
      translations: translations,
    );
  }
}

class QuestionBank {
  final String countryCode;
  final String version;
  final String sourceName;
  final List<Question> questions;

  const QuestionBank({
    required this.countryCode,
    required this.version,
    required this.sourceName,
    required this.questions,
  });

  factory QuestionBank.fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final items = decoded['questions'] as List<dynamic>? ?? const [];
    return QuestionBank(
      countryCode: (decoded['countryCode'] as String? ?? '').toLowerCase(),
      version: (decoded['version'] as String? ?? '0.0.0'),
      sourceName: (decoded['sourceName'] as String? ?? ''),
      questions: items
          .map((e) => Question.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  static Future<QuestionBank> loadFromAsset(
    String assetPath, {
    AssetBundle? bundle,
  }) async {
    final loader = bundle ?? rootBundle;
    final raw = await loader.loadString(assetPath);
    return QuestionBank.fromJsonString(raw);
  }

  QuestionBank forLicenseClass(String language, String licenseClass) {
    return QuestionBank(
      countryCode: countryCode,
      version: version,
      sourceName: sourceName,
      questions: questions
          .where(
            (q) =>
                q.translations[language]?.licenseClasses.contains(
                  licenseClass,
                ) ??
                false,
          )
          .toList(growable: false),
    );
  }

  List<Question> sampleForExam(int count, {Random? random}) {
    if (questions.isEmpty) return const [];
    final copy = List<Question>.from(questions);
    copy.shuffle(random ?? Random());
    return copy.take(min(count, copy.length)).toList(growable: false);
  }

  Map<String, List<Question>> groupByTopic() {
    final map = <String, List<Question>>{};
    for (final q in questions) {
      map.putIfAbsent(q.topicId, () => <Question>[]).add(q);
    }
    return map;
  }
}
