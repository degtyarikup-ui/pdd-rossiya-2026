import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Only for anonymous mode starts and technical diagnostics. Never use for
/// receipts, account state, progress or other authoritative records.
class TelemetryQueue {
  static final _id = RegExp(r'^[a-f0-9]{32}$');

  /// The server validates the whole batch. Keep a bad local row from blocking
  /// later rows, and retain the number of malformed entries without their data.
  static Future<List<Map<String, dynamic>>> restore(
    SharedPreferences prefs,
    String key, {
    required int now,
    required Duration retention,
    required bool Function(Map<String, dynamic>) valid,
  }) async {
    final saved = prefs.get(key);
    if (saved == null) return [];
    Object? decoded;
    if (saved is String) {
      try {
        decoded = jsonDecode(saved);
      } on FormatException {
        // An unreadable list must not prevent the next event being saved.
      }
    }
    var rejected = decoded is List ? 0 : 1;
    final events = <Map<String, dynamic>>[];
    if (decoded is List) {
      for (final row in decoded) {
        if (row is! Map<String, dynamic> ||
            row['ts'] is! int ||
            row['id'] is! String ||
            !_id.hasMatch(row['id']) ||
            !valid(row)) {
          rejected++;
          continue;
        }
        if (now - (row['ts'] as int) < retention.inMilliseconds) {
          events.add(row);
        }
      }
    }
    if (rejected > 0) {
      final counter = '${key}_malformed';
      final previous = prefs.get(counter);
      await prefs.setInt(counter, (previous is int ? previous : 0) + rejected);
    }
    return events;
  }

  /// If the device clock moved back, leave later events in the outbox until
  /// they fit the server's time window. Never change the original timestamp.
  static bool ready(Map<String, dynamic> event, int now) =>
      (event['ts'] as int) <= now + const Duration(minutes: 5).inMilliseconds;
}
