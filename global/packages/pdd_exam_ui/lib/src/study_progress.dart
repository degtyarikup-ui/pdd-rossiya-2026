import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:pdd_core/pdd_core.dart';

/// One local progress record per country, language and licence class.
class StudyProgress extends ChangeNotifier {
  final String? Function(String)? read;
  final void Function(String, String)? write;
  final String key;
  final mastered = <String>{};
  final mistakes = <String>{};
  final favorites = <String>{};
  final order = <String>[];
  final choices = <String, int>{};

  StudyProgress(this.key, {this.read, this.write}) {
    final raw = read?.call(key);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    mastered.addAll(List<String>.from(data['mastered'] as List<dynamic>));
    mistakes.addAll(List<String>.from(data['mistakes'] as List<dynamic>));
    favorites.addAll(List<String>.from(data['favorites'] as List<dynamic>));
    order.addAll(List<String>.from(data['order'] as List<dynamic>));
    choices.addAll(
      Map<String, int>.from(data['choices'] as Map<String, dynamic>),
    );
  }

  void _save() {
    write?.call(
      key,
      jsonEncode({
        'mastered': mastered.toList(),
        'mistakes': mistakes.toList(),
        'favorites': favorites.toList(),
        'order': order,
        'choices': choices,
      }),
    );
    notifyListeners();
  }

  void toggle(String id) {
    if (!favorites.remove(id)) favorites.add(id);
    _save();
  }

  void answer(Question q, Set<int> answer, {bool marathon = false}) {
    if (q.isCorrectSelection(answer)) {
      mastered.add(q.id);
      mistakes.remove(q.id);
    } else {
      mistakes.add(q.id);
      mastered.remove(q.id);
    }
    if (marathon) {
      choices[q.id] = answer.single;
      if (choices.length == order.length) {
        order.clear();
        choices.clear();
      }
    }
    _save();
  }

  List<Question> marathon(List<Question> bank, {bool restart = false}) {
    final byId = {for (final q in bank) q.id: q};
    if (restart ||
        order.length != byId.length ||
        !order.every(byId.containsKey)) {
      choices.clear();
      order
        ..clear()
        ..addAll(byId.keys)
        ..shuffle();
      _save();
    }
    return [for (final id in order) byId[id]!];
  }
}
