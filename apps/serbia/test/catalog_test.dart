import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_serbia/catalog.dart';
import 'package:pdd_serbia/exam.dart';

const _dataRoot = 'assets/countries/rs/questions';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SerbiaCatalog catalog;
  setUpAll(() async => catalog = await SerbiaCatalog.load());

  test('loads the published bank and its bundled reference material', () async {
    expect(catalog.questions, hasLength(1747));
    expect(catalog.questionById, hasLength(1747));
    expect(catalog.tickets, hasLength(43));
    expect(catalog.topics, hasLength(7));
    expect(
      catalog.questions.where((question) => question.imageAsset != null),
      hasLength(745),
    );
    expect(catalog.questions.map((question) => question.kind).toSet(), {
      SerbiaQuestionKind.singleChoice,
    });
    expect(catalog.questions.map((question) => question.points).toSet(), {
      1,
      2,
      3,
    });
    expect(catalog.signs.values.expand((group) => group), hasLength(101));
    expect(catalog.markup.values.expand((group) => group), hasLength(8));
    expect(catalog.lawSections, hasLength(22));

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assetPaths = manifest.listAssets().toSet();
    expect(assetPaths, isNot(contains('$_dataRoot/questions_ab.json')));
    expect(assetPaths, isNot(contains('$_dataRoot/topics_ab.json')));
    for (final question in catalog.questions) {
      if (question.imageAsset case final image?) {
        expect(assetPaths, contains(image), reason: question.id);
      }
    }
    for (final sign in catalog.signs.values.expand((group) => group)) {
      expect(assetPaths, contains(sign.imageAsset), reason: sign.number);
    }
  });

  test('keeps the legacy ticket and topic order and answer indices', () async {
    final legacyTickets = await _archivedGroups('questions_ab.json', 'tickets');
    final legacyTopics = await _archivedGroups('topics_ab.json', 'topics');

    expect(
      catalog.tickets.map((ticket) => ticket.number),
      legacyTickets.map((row) => row['number']),
    );
    expect(
      catalog.topics.map((topic) => topic.name),
      legacyTopics.map((row) => row['name']),
    );
    for (var i = 0; i < legacyTickets.length; i++) {
      _expectSameQuestions(catalog.tickets[i].questions, legacyTickets[i]);
    }
    for (var i = 0; i < legacyTopics.length; i++) {
      _expectSameQuestions(catalog.topics[i].questions, legacyTopics[i]);
    }
  });

  test('samples 41 distinct questions for the 45 minute practice exam', () {
    final start = DateTime.utc(2026, 12, 3);
    final exam = SerbiaExam.practice(
      catalog,
      random: Random(4),
      startedAt: start,
    );

    expect(
      exam.questions.map((question) => question.id).toSet(),
      hasLength(41),
    );
    expect(exam.remainingAt(start), const Duration(minutes: 45));
    expect(exam.deadline, start.add(const Duration(minutes: 45)));
    expect(
      exam.questions.every(
        (question) => catalog.questionById[question.id] == question,
      ),
      isTrue,
    );
  });
}

Future<List<Map<String, dynamic>>> _archivedGroups(
  String file,
  String key,
) async {
  final data =
      jsonDecode(await File('$_dataRoot/$file').readAsString())
          as Map<String, dynamic>;
  return (data[key] as List).cast<Map<String, dynamic>>();
}

void _expectSameQuestions(
  List<SerbiaQuestion> actual,
  Map<String, dynamic> legacyGroup,
) {
  final legacy = (legacyGroup['questions'] as List)
      .cast<Map<String, dynamic>>();
  expect(actual.map((question) => question.id), legacy.map((row) => row['id']));
  for (var i = 0; i < legacy.length; i++) {
    final legacyAnswers = (legacy[i]['answers'] as List)
        .cast<Map<String, dynamic>>();
    expect(
      actual[i].answers.map((answer) => (answer.text, answer.correct)),
      legacyAnswers.map((answer) => (answer['text'], answer['correct'])),
      reason: actual[i].id,
    );
  }
}
