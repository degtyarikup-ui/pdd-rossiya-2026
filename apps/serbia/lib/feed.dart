import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'catalog.dart';
import 'progress.dart';

/// A visible answer with null selection represents a timed-out card.
class SerbiaFeedResponse {
  const SerbiaFeedResponse(this.selection);

  final SerbiaAnswerSelection? selection;

  bool isCorrect(SerbiaQuestion question) {
    final chosen = selection;
    return chosen != null && question.isCorrect(chosen);
  }

  static SerbiaFeedResponse? _decode(Object? data, SerbiaQuestion question) {
    if (data == null) return const SerbiaFeedResponse(null);
    if (data is! Map<String, dynamic>) return null;
    final rawIndexes = data['indexes'];
    final number = data['number'];
    final selection = SerbiaAnswerSelection(
      indexes: rawIndexes is List ? rawIndexes.whereType<int>() : const [],
      number: number is String ? number : null,
    );
    return question.accepts(selection) ? SerbiaFeedResponse(selection) : null;
  }

  Map<String, Object?>? _encode() {
    final chosen = selection;
    return chosen == null
        ? null
        : {'indexes': chosen.indexes.toList(), 'number': chosen.number};
  }
}

class SerbiaFeedDeck {
  SerbiaFeedDeck._(this.cards, this.index, this._responses, this._history);

  factory SerbiaFeedDeck.restore({
    required Iterable<SerbiaQuestion> questions,
    required Map<String, SerbiaQuestionProgress> training,
    required Random random,
    String? stored,
  }) {
    final byId = {for (final question in questions) question.id: question};
    final state = _loadState(stored);
    final history = <String, _FeedHistory>{};
    final rawHistory = state['history'];
    if (rawHistory is Map<String, dynamic>) {
      for (final entry in rawHistory.entries) {
        if (!byId.containsKey(entry.key)) continue;
        final value = _FeedHistory.decode(entry.value);
        if (value != null) history[entry.key] = value;
      }
    }

    final queueIds = state['ids'];
    final seen = <String>{};
    final cards = <SerbiaQuestion>[
      if (queueIds is List)
        for (final id in queueIds.whereType<String>())
          if (byId.containsKey(id) && seen.add(id)) byId[id]!,
    ];
    cards.addAll(
      _ordered(
        byId.values.where((question) => !seen.contains(question.id)),
        training,
        history,
        random,
      ),
    );

    final responses = <String, SerbiaFeedResponse>{};
    final rawResponses = state['responses'];
    if (rawResponses is Map<String, dynamic>) {
      for (final entry in rawResponses.entries) {
        final question = byId[entry.key];
        if (question == null || !seen.contains(question.id)) continue;
        final response = SerbiaFeedResponse._decode(entry.value, question);
        if (response != null) responses[entry.key] = response;
      }
    }

    final currentIndex = cards.indexWhere(
      (card) => card.id == state['current'],
    );
    return SerbiaFeedDeck._(
      List.unmodifiable(cards),
      max(currentIndex, 0),
      responses,
      history,
    );
  }

  List<SerbiaQuestion> cards;
  int index;
  final Map<String, SerbiaFeedResponse> _responses;
  final Map<String, _FeedHistory> _history;

  SerbiaQuestion get current => cards[index];

  SerbiaFeedResponse? responseFor(String id) => _responses[id];

  bool record(SerbiaAnswerSelection? selection, {required DateTime at}) {
    final question = current;
    if (_responses.containsKey(question.id) ||
        (selection != null && !question.accepts(selection))) {
      return false;
    }
    final response = SerbiaFeedResponse(selection);
    final previous = _history[question.id];
    final correct = response.isCorrect(question);
    _responses[question.id] = response;
    _history[question.id] = _FeedHistory(
      correct,
      previous?.missed == true || !correct,
      at.millisecondsSinceEpoch,
    );
    return true;
  }

  void reshuffle(Map<String, SerbiaQuestionProgress> training, Random random) {
    final lastId = cards.isEmpty ? null : current.id;
    final next = _ordered(cards, training, _history, random);
    if (next.length > 1 && next.first.id == lastId) {
      final previous = next.removeAt(0);
      next.add(previous);
    }
    cards = List.unmodifiable(next);
    _responses.clear();
    index = 0;
  }

  String encode() => jsonEncode({
    'ids': [for (final question in cards) question.id],
    'current': cards.isEmpty ? null : current.id,
    'responses': _responses.map(
      (id, response) => MapEntry(id, response._encode()),
    ),
    'history': _history.map((id, history) => MapEntry(id, history.encode())),
  });
}

class _FeedHistory {
  const _FeedHistory(this.correct, this.missed, this.answeredAt);

  final bool correct;
  final bool missed;
  final int answeredAt;

  static _FeedHistory? decode(Object? data) {
    return switch (data) {
      [final bool correct, final bool missed, final int at] => _FeedHistory(
        correct,
        missed,
        at,
      ),
      _ => null,
    };
  }

  List<Object> encode() => [correct, missed, answeredAt];
}

Map<String, dynamic> _loadState(String? stored) {
  if (stored == null) return const {};
  try {
    final state = jsonDecode(stored);
    return state is Map<String, dynamic> ? state : const {};
  } on FormatException {
    return const {};
  }
}

List<SerbiaQuestion> _ordered(
  Iterable<SerbiaQuestion> questions,
  Map<String, SerbiaQuestionProgress> training,
  Map<String, _FeedHistory> history,
  Random random,
) {
  final mistakes = <SerbiaQuestion>[];
  final weakSpots = <SerbiaQuestion>[];
  final unseen = <SerbiaQuestion>[];
  final mastered = <(int, SerbiaQuestion)>[];
  for (final question in questions) {
    final feed = history[question.id];
    final practice = training[question.id];
    final correct = feed?.correct ?? practice?.isCorrect;
    if (correct == null) {
      unseen.add(question);
    } else if (!correct) {
      mistakes.add(question);
    } else if (feed?.missed == true || (practice?.wrongAttempts ?? 0) > 0) {
      weakSpots.add(question);
    } else {
      mastered.add((
        feed?.answeredAt ?? practice?.answeredAt?.millisecondsSinceEpoch ?? 0,
        question,
      ));
    }
  }

  final mistakesQueue = Queue.of(mistakes..shuffle(random));
  final weakQueue = Queue.of(weakSpots..shuffle(random));
  final unseenQueue = Queue.of(unseen..shuffle(random));
  mastered.shuffle(random);
  mastered.sort((first, second) => first.$1.compareTo(second.$1));

  final order = <SerbiaQuestion>[];
  while (mistakesQueue.isNotEmpty ||
      weakQueue.isNotEmpty ||
      unseenQueue.isNotEmpty) {
    order.addAll([
      for (var i = 0; i < 2 && mistakesQueue.isNotEmpty; i++)
        mistakesQueue.removeFirst(),
      if (weakQueue.isNotEmpty) weakQueue.removeFirst(),
      for (var i = 0; i < 3 && unseenQueue.isNotEmpty; i++)
        unseenQueue.removeFirst(),
    ]);
  }
  order.addAll(mastered.map((entry) => entry.$2));
  return order;
}
