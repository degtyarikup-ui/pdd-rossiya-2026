import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/models/question.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';

/// MOT RSS snapshots, with original numeric identities shared by all languages.
/// Exclude stale answers on documents and the young driver escort programme.
const heldQuestions = {'il_0049', 'il_0266', 'il_0267'};

class QuestionsDataSource {
  static Future<List<dynamic>>? _rows;
  Future<List<dynamic>> _load() => _rows ??= rootBundle
      .loadString('assets/content/full_bank.json')
      .then((raw) => compute(_decode, raw));
  final _cache = <(TicketCategory, String), List<Question>>{};

  Future<List<Question>> loadTickets(
    TicketCategory category, [
    String? lang,
  ]) async {
    final code = lang ?? 'ru';
    final rows = await _load();
    return _cache.putIfAbsent((
      category,
      code,
    ), () => parseBank(rows, category, code));
  }

  Future<List<Map<String, dynamic>>> loadTopics(
    TicketCategory category, [
    String? lang,
  ]) async {
    final groups = <String, List<Question>>{};
    for (final q in await loadTickets(category, lang)) {
      (groups[q.topic.single] ??= []).add(q);
    }
    return [
      for (final g in groups.entries)
        {'name': g.key, 'topicId': g.value.first.topicId, 'questions': g.value},
    ];
  }

  Future<Map<String, dynamic>> loadSigns([String? lang]) async {
    final signs = <String, dynamic>{};
    String? title;
    for (final row in await _load()) {
      if (row['topicId'] != 'signs' || row['imageAsset'] == null) continue;
      final data = row['translations'][lang ?? 'ru'];
      if (data == null) continue;
      title = data['topic'] as String;
      final answer = data['answers'][row['correctIndex']];
      signs[(row['id'] as String).substring(3)] = {
        'title': data['text'],
        'image': (row['imageAsset'] as String).split('/').last,
        'description': answer,
      };
    }
    return {?title: signs};
  }

  // The ministry publishes markings and signs in the same topic.
  Future<Map<String, List<Map<String, String>>>> loadMarkup([
    String? lang,
  ]) async => {};
  Future<List<Map<String, dynamic>>> loadSignsFeedManifest([
    String? lang,
  ]) async => [];

  /// Use the ministry's text Q&A as a study reference, never Russian law.
  Future<List<Map<String, String>>> loadPddSections([String? lang]) async {
    final rows = await _load();
    final chapters = <String, List<String>>{};
    for (final row in rows) {
      if (heldQuestions.contains(row['id']) || row['imageAsset'] != null) {
        continue;
      }
      final data = row['translations'][lang ?? 'ru'];
      if (data == null) continue;
      (chapters[data['topic'] as String] ??= []).add(
        '${data['text']}\n${data['answers'][row['correctIndex']]}',
      );
    }
    return [
      for (final item in chapters.entries)
        for (int start = 0; start < item.value.length; start += 15)
          {
            'title': '${item.key} · ${1 + start ~/ 15}',
            'content': item.value.skip(start).take(15).join('\n\n'),
          },
    ];
  }
}

List<dynamic> _decode(String raw) =>
    (jsonDecode(raw) as Map<String, dynamic>)['questions'] as List<dynamic>;

List<Question> parseBank(
  List<dynamic> rows,
  TicketCategory category,
  String lang,
) {
  final questions = <Question>[];
  final count = CountryConfig.current.examRules.mainCount;
  for (final row in rows) {
    if (heldQuestions.contains(row['id'])) continue;
    final data = row['translations'][lang];
    if (data == null ||
        !(data['licenseClasses'] as List<dynamic>).contains(category.label)) {
      continue;
    }
    final options = (data['answers'] as List<dynamic>).cast<String>();
    final i = questions.length;
    questions.add(
      Question(
        id: row['id'] as String,
        question: data['text'] as String,
        answers: [
          for (final (j, text) in options.indexed)
            Answer(text: text, isCorrect: j == row['correctIndex']),
        ],
        image: row['imageAsset'] as String?,
        topic: [data['topic'] as String],
        topicId: row['topicId'] as String?,
        ticketNumber: i ~/ count + 1,
        questionNumber: i % count + 1,
      ),
    );
  }
  return questions;
}
