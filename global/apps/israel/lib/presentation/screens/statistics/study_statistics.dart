import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/models/question.dart';
import 'package:pdd_israel/data/repositories/providers.dart';

/// Derive both sections from the exact same bank and filtered answer snapshots
/// as the home card. Scrubbing a ticket never reads storage or rebuilds topics.
final studyStatisticsProvider = FutureProvider.autoDispose<StudyStatistics>((
  ref,
) async {
  final tickets = ref.watch(ticketsProvider.future);
  final topics = ref.watch(topicsProvider.future);
  final progress = ref.watch(trackedQuestionProgressProvider.future);
  final data = await (tickets, topics, progress).wait;
  return StudyStatistics.fromBank(data.$1, data.$2, data.$3);
});

class StudyStatistics {
  StudyStatistics._(this.tickets, this.topics, this.latestTicketIndex);

  final List<TicketStats> tickets;
  final List<TopicStats> topics;
  final int latestTicketIndex;
  late final int passed = tickets.where((t) => t.passed).length;

  factory StudyStatistics.fromBank(
    List<Map<String, dynamic>> ticketBank,
    List<Map<String, dynamic>> topicBank,
    Map<String, dynamic> progress,
  ) {
    final tickets = <TicketStats>[];
    int latestTime = 0;
    int latestIndex = 0;
    for (final ticket in ticketBank) {
      final questions = (ticket['questions'] as List).cast<Question>();
      if (questions.isEmpty) continue;
      final results = <bool?>[];
      for (final question in questions) {
        final snapshot = progress[question.id];
        results.add(snapshot?['isCorrect'] as bool?);
        final time = switch (snapshot?['answeredAt']) {
          int ms => ms,
          String iso => DateTime.tryParse(iso)?.millisecondsSinceEpoch ?? 0,
          _ => 0,
        };
        if (time > latestTime) {
          latestTime = time;
          latestIndex = tickets.length;
        }
      }
      tickets.add(TicketStats(ticket['number'] as int, questions, results));
    }

    final topics = <TopicStats>[];
    for (final (index, topic) in topicBank.indexed) {
      final questions = (topic['questions'] as List).cast<Question>();
      if (questions.isEmpty) continue;
      final answered = questions
          .where((q) => progress.containsKey(q.id))
          .length;
      topics.add(
        TopicStats(index, topic['name'] as String, questions, answered),
      );
    }
    topics.sort((a, b) {
      final coverage = b.fraction.compareTo(a.fraction);
      if (coverage != 0) return coverage;
      final count = b.answered.compareTo(a.answered);
      return count != 0 ? count : a.index.compareTo(b.index);
    });
    return StudyStatistics._(tickets, topics, latestIndex);
  }
}

class TicketStats {
  TicketStats(this.number, this.questions, this.results);

  final int number;
  final List<Question> questions;
  final List<bool?> results;
  late final int correct = results.where((v) => v == true).length;
  late final bool started = results.any((v) => v != null);
  late final bool passed =
      !results.contains(null) &&
      correct >=
          CountryConfig.current.examRules.passThreshold(questions.length);
}

class TopicStats {
  const TopicStats(this.index, this.name, this.questions, this.answered);

  final int index;
  final String name;
  final List<Question> questions;
  final int answered;

  double get fraction => answered / questions.length;
}
