import 'dart:async';
import 'dart:convert';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum GameScoreDelivery { confirmed, pending, unranked }

typedef ScoreResponse = Map<String, dynamic>;

/// Per-account outbox. A retry always uses the original registered ID and
/// cumulative score. It must never create a new run after the game has ended.
class GameScoreOutbox {
  GameScoreOutbox({
    required String userId,
    required this.current,
    required this.send,
    required this.confirmed,
    DateTime Function()? clock,
  }) : _key = 'profile:user:${Uri.encodeComponent(userId)}:game_score_queue_v1',
       _clock = clock ?? DateTime.now;

  final String _key;
  // Concurrent submissions await the same future, including on cold start.
  // The first asynchronous getInstance otherwise resolves after a cached one.
  late final Future<SharedPreferences> _prefs = SharedPreferences.getInstance();
  final bool Function() current;
  final Future<http.Response> Function(Map<String, dynamic>) send;
  final Future<void> Function(ScoreResponse) confirmed;
  final DateTime Function() _clock;
  final delivery = ValueNotifier(GameScoreDelivery.confirmed);
  Future<void> _tail = Future.value();
  Timer? _timer;
  bool _closed = false;
  bool get _active => !_closed && current();
  int get _now => _clock().millisecondsSinceEpoch;

  void close() {
    _closed = true;
    _timer?.cancel();
  }

  List<Map<String, dynamic>> _read(SharedPreferences prefs) {
    final result = <Map<String, dynamic>>[];
    for (final item in prefs.getStringList(_key) ?? const <String>[]) {
      try {
        final entry = jsonDecode(item) as Map<String, dynamic>;
        final payload = entry['payload'] as Map;
        if (entry['until'] is int &&
            entry['next'] is int &&
            payload['runId'] is String &&
            (payload['runScore'] ?? payload['score']) is int) {
          result.add(entry);
        }
      } catch (_) {
        // Keep other intact entries if a previously interrupted write was bad.
      }
    }
    return result;
  }

  Future<void> _save(
    SharedPreferences prefs,
    List<Map<String, dynamic>> rows,
  ) async {
    if (!_active) return;
    if (rows.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setStringList(_key, rows.map(jsonEncode).toList());
    }
  }

  Future<ScoreResponse?> submit(Map<String, dynamic> score) async {
    if (!_active) return null;
    final id = score['runId'] as String;
    try {
      final prefs = await _prefs;
      if (!_active) return null;
      // Preferences update their in-memory view synchronously. Re-read after
      // every network await so new rounds arriving mid-flight are preserved.
      final rows = _read(prefs);
      final at = rows.indexWhere((r) => r['payload']['runId'] == id);
      final old = at >= 0 ? rows[at] : null;
      final previous = old?['payload'];
      if (old == null ||
          (previous['runScore'] ?? previous['score']) <=
              (score['runScore'] ?? score['score'])) {
        final row = {
          'payload': score,
          'next': old?['next'] ?? _now,
          'until':
              old?['until'] ?? _now + const Duration(days: 1).inMilliseconds,
        };
        if (at >= 0) {
          rows[at] = row;
        } else {
          rows.add(row);
        }
        await _save(prefs, rows);
      }
      return await _enqueue(id);
    } catch (e) {
      if (_active) delivery.value = GameScoreDelivery.unranked;
      debugPrint('Cannot queue game score: $e');
      return null;
    }
  }

  Future<void> flush() async {
    await _enqueue(null);
  }

  Future<ScoreResponse?> _enqueue(String? id) {
    final operation = _tail.then((_) => _drain(id)).catchError((Object e) {
      debugPrint('Game score delivery: $e');
      if (_active) {
        delivery.value = GameScoreDelivery.pending;
        _retryIn(const Duration(minutes: 1));
      }
      return null;
    });
    _tail = operation.then<void>((_) {});
    return operation;
  }

  void _retryIn(Duration wait) {
    _timer?.cancel();
    if (_active) _timer = Timer(wait, flush);
  }

  Future<ScoreResponse?> _drain(String? requested) async {
    if (!_active) return null;
    final prefs = await _prefs;
    if (!_active) return null;
    _timer?.cancel();
    var rejected = false;
    var accepted = false;
    ScoreResponse? result;
    // FIFO. Stop on throttling so a batch cannot keep exhausting a shared
    // allowance. Fresh submissions never shorten the existing Retry-After.
    while (_active) {
      final rows = _read(prefs);
      if (rows.isEmpty) break;
      final row = rows.first;
      if (row['until'] <= _now) {
        rejected = true;
        await _save(prefs, rows..removeAt(0));
        continue;
      }
      if (row['next'] > _now) {
        final wake = min<int>(row['next'], row['until']);
        _retryIn(Duration(milliseconds: wake - _now));
        delivery.value = GameScoreDelivery.pending;
        return result;
      }
      final payload = row['payload'] as Map<String, dynamic>;
      final id = payload['runId'];
      ScoreResponse? reply;
      int? retry;
      try {
        final response = await send(payload);
        if (!_active) return null;
        final code = response.statusCode;
        if (code == 200) {
          final data = jsonDecode(response.body) as ScoreResponse;
          if (data['ranked'] != false && data['ok'] != false) reply = data;
        } else if (code == 429 || code == 408 || code >= 500) {
          retry = (int.tryParse(response.headers['retry-after'] ?? '') ?? 30)
              .clamp(1, 86400);
        }
      } catch (_) {
        retry = 30;
      }
      if (!_active) return null;
      final latest = _read(prefs);
      if (latest.isEmpty || latest.first['payload']['runId'] != id) continue;
      if (retry != null) {
        latest.first['next'] = _now + retry * 1000;
        await _save(prefs, latest);
        continue;
      }
      if (jsonEncode(latest.first['payload']) == jsonEncode(payload)) {
        await _save(prefs, latest..removeAt(0));
      }
      if (!_active) return null;
      if (reply == null) {
        rejected = true;
      } else {
        accepted = true;
        if (requested == id) result = reply;
        await confirmed(reply);
      }
      // Each immediate caller waits only for its own response, or for the
      // existing cooldown. Other queued calls and timers drain the remainder.
      if (requested == id && latest.isNotEmpty) {
        _retryIn(Duration.zero);
        break;
      }
    }
    if (_active) {
      if (rejected) {
        delivery.value = GameScoreDelivery.unranked;
      } else if (accepted) {
        delivery.value = GameScoreDelivery.confirmed;
      }
    }
    return result;
  }
}
