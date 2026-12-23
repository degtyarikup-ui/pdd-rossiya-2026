import 'dart:math';

import 'package:pdd_israel/data/models/streak.dart';

/// One grow-only counter per local calendar day and app run. A new run gets a
/// random ID so that a copied phone backup cannot create two concurrent writers
/// for the same counter. No hardware or account identifiers go into the payload.
typedef AnswerCounters = Map<String, Map<String, int>>;
typedef AnswerDays = Map<String, AnswerCounters>;

String newAnswerWriter() {
  final random = Random.secure();
  return List.generate(
    12,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String answerDate(DateTime day) => day.toIso8601String().split('T').first;

const dailyHistoryLength = 30;
final _writer = RegExp(r'^(?:[a-f0-9]{24}|v1[0-9]{10,16})$');
final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// The server has no client time zone. Allow one date either side of the
/// 30-day UTC window in transit, then show exactly 30 local dates in the app.
/// Keep in sync with mergeAnswerDays in server/progress.js.
AnswerDays mergeAnswerDays(
  Object? left,
  Object? right, {
  required int reset,
  required DateTime now,
  bool migrateLocal = false,
}) {
  final utc = now.toUtc();
  final current = DateTime.utc(utc.year, utc.month, utc.day);
  final days = <String, AnswerCounters>{};
  for (final source in [left, right]) {
    if (source is! Map) continue;
    for (final MapEntry(:key, :value) in source.entries) {
      if (key is! String || !_date.hasMatch(key) || value is! Map) continue;
      final date = DateTime.tryParse('${key}T00:00:00Z');
      if (date == null || answerDate(date) != key) continue;
      final age = current.difference(date).inDays;
      if (age < -1 || age > dailyHistoryLength) continue;
      // The original device-only bucket held a single total. Use a stable
      // writer for this immutable contribution, even on repeated upgrades.
      final entries = migrateLocal && value['firstAt'] is int
          ? {'v1${value['firstAt']}': value}
          : value;
      for (final entry in entries.entries) {
        final id = entry.key;
        if (id is! String || !_writer.hasMatch(id)) continue;
        if (entry.value case {'count': int count, 'firstAt': int start}) {
          if (count <= 0 ||
              count > 100000 ||
              start <= reset ||
              start > 9007199254740991) {
            continue;
          }
          final bucket = days.putIfAbsent(key, () => {});
          final previous = bucket[id];
          if (previous == null ||
              start > previous['firstAt']! ||
              (start == previous['firstAt'] && count > previous['count']!)) {
            bucket[id] = {'count': count, 'firstAt': start};
          }
        }
      }
    }
  }
  for (final bucket in days.values) {
    if (bucket.length <= 128) continue;
    final ids = bucket.keys.toList()
      ..sort((a, b) {
        final order = bucket[b]!['firstAt']!.compareTo(bucket[a]!['firstAt']!);
        return order != 0 ? order : a.compareTo(b);
      });
    for (final id in ids.skip(128)) {
      bucket.remove(id);
    }
  }
  return days;
}

Map<DateTime, int> dailyTotals(AnswerDays days, DateTime today) {
  final totals = <DateTime, int>{};
  final oldest = Streak.shiftDay(today, 1 - dailyHistoryLength);
  for (var day = oldest; !day.isAfter(today); day = Streak.shiftDay(day, 1)) {
    final bucket = days[answerDate(day)];
    if (bucket != null || totals.isNotEmpty) {
      totals[day] =
          bucket?.values.fold<int>(0, (sum, item) => sum + item['count']!) ?? 0;
    }
  }
  return Map.unmodifiable(totals);
}
