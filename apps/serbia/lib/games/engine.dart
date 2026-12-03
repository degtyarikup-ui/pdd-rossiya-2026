import 'dart:math';

import '../catalog.dart';

enum SerbiaGameMode { signCards, roadSigns }

class SerbiaGameQuestion {
  SerbiaGameQuestion._({
    required this.target,
    required this.promptTitle,
    required this.correctIndex,
    List<SerbiaSign> options = const [],
  }) : options = List.unmodifiable(options);

  final SerbiaSign target;
  final String promptTitle;
  final int correctIndex;
  final List<SerbiaSign> options;
}

/// The two Flutter sign games use Serbia's catalog and keep its images and
/// wording together. Similar-looking options from the same group take priority.
class SerbiaGamesEngine {
  SerbiaGamesEngine(Map<String, List<SerbiaSign>> signs, {Random? random})
    : _random = random ?? Random(),
      _signs = [
        for (final group in signs.entries)
          for (final sign in group.value)
            if (sign.title.trim().isNotEmpty && sign.imageAsset.isNotEmpty)
              (group: group.key, sign: sign),
      ];

  final Random _random;
  final List<({String group, SerbiaSign sign})> _signs;

  List<SerbiaGameQuestion> buildDeck(
    SerbiaGameMode mode, {
    String? group,
    int count = 25,
    String? previousSignNumber,
  }) {
    if (count < 1) return const [];
    final pool = [
      for (final entry in _signs)
        if (group == null || entry.group == group) entry,
    ]..shuffle(_random);
    if (pool.length > 1 && pool.first.sign.number == previousSignNumber) {
      pool.add(pool.removeAt(0));
    }
    final firstMatches = _random.nextBool();
    final truth = [
      for (var index = 0; index < min(pool.length, count); index++)
        index.isEven == firstMatches,
    ]..shuffle(_random);
    final deck = <SerbiaGameQuestion>[];
    for (final entry in pool) {
      final question = switch (mode) {
        SerbiaGameMode.signCards => _card(
          entry.sign,
          entry.group,
          truth[deck.length],
        ),
        SerbiaGameMode.roadSigns => _quiz(entry.sign, entry.group),
      };
      if (question != null) deck.add(question);
      if (deck.length == count) break;
    }
    return deck;
  }

  SerbiaGameQuestion? _card(SerbiaSign target, String group, bool isMatch) {
    final alternate = _alternatives(target, group, count: 1).firstOrNull;
    if (alternate == null) return null;
    return SerbiaGameQuestion._(
      target: target,
      promptTitle: isMatch ? target.title : alternate.title,
      correctIndex: isMatch ? 1 : 0,
    );
  }

  SerbiaGameQuestion? _quiz(SerbiaSign target, String group) {
    final alternatives = _alternatives(target, group, count: 3);
    if (alternatives.length != 3) return null;
    final options = [target, ...alternatives]..shuffle(_random);
    return SerbiaGameQuestion._(
      target: target,
      promptTitle: target.title,
      options: options,
      correctIndex: options.indexOf(target),
    );
  }

  List<SerbiaSign> _alternatives(
    SerbiaSign target,
    String group, {
    required int count,
  }) {
    final sameGroup = [
      for (final entry in _signs)
        if (entry.group == group) entry.sign,
    ]..shuffle(_random);
    final otherGroups = [
      for (final entry in _signs)
        if (entry.group != group) entry.sign,
    ]..shuffle(_random);
    final numbers = {target.number};
    final titles = {_normalizedTitle(target.title)};
    final images = {target.imageAsset};
    final result = <SerbiaSign>[];
    for (final sign in [...sameGroup, ...otherGroups]) {
      final title = _normalizedTitle(sign.title);
      if (numbers.any((used) => _relatedSigns(used, sign.number)) ||
          titles.any((used) => _overlappingTitles(used, title)) ||
          images.contains(sign.imageAsset)) {
        continue;
      }
      numbers.add(sign.number);
      titles.add(title);
      images.add(sign.imageAsset);
      result.add(sign);
      if (result.length == count) break;
    }
    return result;
  }
}

final _titleSeparators = RegExp(r'[^a-zčćžšđ0-9]+');

String _normalizedTitle(String value) =>
    value.toLowerCase().replaceAll(_titleSeparators, ' ').trim();

// For example, “Neravan kolovoz” (I-8) can also describe “Neravan kolovoz —
// opasno ulegnuće” (I-9). Keep these titles out of each other's wrong choices.
bool _overlappingTitles(String first, String second) =>
    first == second ||
    first.startsWith('$second ') ||
    second.startsWith('$first ');

// Some catalogue names overlap without sharing their first words: the two
// rockfall and crossing signs, parking versus parking garage, and the two
// parking prohibitions. Their meaning is still taught against other options.
const _relatedSignPairs = {
  ('I-13', 'I-13.1'),
  ('I-14', 'III-6'),
  ('II-34', 'II-35'),
  ('III-30', 'III-31'),
};

bool _relatedSigns(String first, String second) =>
    first == second ||
    _relatedSignPairs.contains((first, second)) ||
    _relatedSignPairs.contains((second, first));

class SerbiaGameScore {
  static const roundSeconds = 60;
  static const initialLives = 5;
  static const maximumScore = 1500;

  int _score = 0;
  int _lives = initialLives;
  int _combo = 0;
  int _bestCombo = 0;
  int _correct = 0;
  int _answered = 0;

  int get score => _score;
  int get lives => _lives;
  int get combo => _combo;
  int get bestCombo => _bestCombo;
  int get correct => _correct;
  int get answered => _answered;

  int record(bool correct) {
    if (_lives == 0) return 0;
    _answered++;
    if (!correct) {
      _combo = 0;
      _lives--;
      return 0;
    }
    _correct++;
    _combo++;
    _bestCombo = max(_bestCombo, _combo);
    final points = min(12 + (_combo - 1).clamp(0, 4), maximumScore - _score);
    _score += points;
    return points;
  }
}
