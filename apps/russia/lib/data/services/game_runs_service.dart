import 'package:flutter/foundation.dart';
import 'package:pdd_app/data/services/notification_service.dart';
import 'package:pdd_app/data/sources/profile_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs of the driving game for free players: up to [maxRuns] in stock, one
/// spent when a run starts. The entire stock returns [refillInterval] after
/// the first run spent from a full stock. Later runs do not restart the clock.
/// Premium is unlimited.
/// Stored as the count plus the moment the refill clock started, so the
/// refill is computed on read and survives restarts.
class GameRunsService {
  GameRunsService._()
    : _now = DateTime.now,
      _scheduleReminder = StreakNotifier.instance.scheduleGameRunReady,
      _cancelReminder = StreakNotifier.instance.cancelGameRunReady;

  @visibleForTesting
  GameRunsService.forTesting({
    required DateTime Function() now,
    Future<void> Function(DateTime)? scheduleReminder,
    Future<void> Function()? cancelReminder,
  }) : _now = now,
       _scheduleReminder = scheduleReminder ?? ((_) async {}),
       _cancelReminder = cancelReminder ?? (() async {});

  static GameRunsService? _active;
  final String _owner = ProfilePreferences.owner;
  final int _generation = ProfilePreferences.generation;

  static GameRunsService get instance {
    final current = _active;
    if (current != null &&
        current._owner == ProfilePreferences.owner &&
        current._generation == ProfilePreferences.generation) {
      return current;
    }
    return _active = GameRunsService._();
  }

  static const int maxRuns = 3;

  /// Whether a free player may start or resume a city run. A saved run does
  /// not bypass the limit: resuming needs a run in stock too. Premium or an
  /// active rating fuel boost is unlimited.
  static bool canRide({
    required bool premium,
    required int runs,
    bool fuelBoost = false,
  }) => premium || fuelBoost || runs > 0;

  static const Duration refillInterval = Duration(hours: 1);
  static const _runsKey = 'game_runs';
  static const _sinceKey = 'game_runs_since';
  static const _fuelBoostKey = 'game_fuel_boost_until_v1';

  final DateTime Function() _now;
  final Future<void> Function(DateTime) _scheduleReminder;
  final Future<void> Function() _cancelReminder;
  int _runs = maxRuns;
  late DateTime _since = _now();
  DateTime? _fuelBoostUntil;
  bool _loaded = false;

  int get runs => _runs;
  DateTime? get fuelBoostUntil => hasFuelBoost() ? _fuelBoostUntil : null;
  bool hasFuelBoost([DateTime? at]) {
    final until = _fuelBoostUntil;
    return until != null && until.isAfter(at ?? _now());
  }

  Future<void> setFuelBoostUntil(DateTime? until) async {
    if (!_loaded) await load();
    _fuelBoostUntil = until;
    if (hasFuelBoost()) await _cancelReminder();
    try {
      final prefs = ProfilePreferences.forOwner(
        await SharedPreferences.getInstance(),
        _owner,
      );
      if (until == null) {
        await prefs.remove(_fuelBoostKey);
      } else {
        await prefs.setInt(_fuelBoostKey, until.millisecondsSinceEpoch);
      }
    } catch (_) {}
  }

  /// When the entire stock returns, or null when it is already full.
  DateTime? get nextRefillAt =>
      _runs >= maxRuns ? null : _since.add(refillInterval);

  /// When play is possible again (for the "no runs" countdown).
  DateTime? get firstUnitAt => _runs > 0 ? null : nextRefillAt;

  Future<int> load() async {
    _runs = maxRuns;
    _since = _now();
    try {
      final prefs = ProfilePreferences.forOwner(
        await SharedPreferences.getInstance(),
        _owner,
      );
      _runs = prefs.getInt(_runsKey) ?? maxRuns;
      // DateTime supports at most 100,000,000 days from the Unix epoch.
      // An invalid saved value must not prevent reading the remaining runs.
      _since = DateTime.fromMillisecondsSinceEpoch(
        (prefs.getInt(_sinceKey) ?? _now().millisecondsSinceEpoch).clamp(
          -8640000000000000,
          8640000000000000,
        ),
      );
      final boostMs = prefs.getInt(_fuelBoostKey);
      _fuelBoostUntil = boostMs != null
          ? DateTime.fromMillisecondsSinceEpoch(boostMs)
          : null;
    } catch (_) {
      /* No store: a full stock this session. */
    }
    _loaded = true;
    return _tick();
  }

  /// Applies the time-based refill and returns the current stock.
  int refresh() => _tick();

  int _tick() {
    final now = _now();
    var changed = false;
    final boundedRuns = _runs.clamp(0, maxRuns);
    if (_runs != boundedRuns) {
      _runs = boundedRuns;
      changed = true;
    }
    // A corrected device clock cannot leave the player waiting indefinitely.
    if (_since.isAfter(now)) {
      _since = now;
      changed = true;
    }
    if (_runs < maxRuns && now.difference(_since) >= refillInterval) {
      _runs = maxRuns;
      _since = now;
      changed = true;
    }
    if (changed) _persist();
    return _runs;
  }

  /// Spends one run; false when none is left.
  Future<bool> consume() async {
    _tick();
    if (_runs <= 0) return false;
    // The refill clock starts with the first run taken from a full stock.
    if (_runs >= maxRuns) _since = _now();
    _runs--;
    await _persist();
    // The last run is gone: a local notification says when the next is back.
    final at = nextRefillAt;
    if (_runs <= 0 && at != null && _owner == ProfilePreferences.owner) {
      await _scheduleReminder(at);
    }
    return true;
  }

  /// No reminder is needed any more (premium, or a run is in stock).
  Future<void> cancelReminder() => _cancelReminder();

  Future<void> _persist() async {
    if (!_loaded) return;
    try {
      final prefs = ProfilePreferences.forOwner(
        await SharedPreferences.getInstance(),
        _owner,
      );
      await prefs.setInt(_runsKey, _runs);
      await prefs.setInt(_sinceKey, _since.millisecondsSinceEpoch);
    } catch (_) {
      /* Keep the in-memory value. */
    }
  }
}
