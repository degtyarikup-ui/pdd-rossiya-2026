import 'package:pdd_app/core/config/school_pilot.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/data/services/game_runs_service.dart';
import 'package:pdd_app/data/services/notification_service.dart';
import 'package:pdd_app/data/services/notifier_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef RatingGetFn =
    Future<http.Response> Function(
      String path, {
      Map<String, String>? headers,
      Map<String, String>? query,
    });

typedef RatingPostFn =
    Future<http.Response> Function(
      String path, {
      required bool idempotent,
      Map<String, String>? headers,
      String? body,
    });

/// Unified rating service coordinating league cohorts, monthly seasons,
/// driving school groups, unlocked garage paints, fuel boosts, and result ack.
class RatingService extends ChangeNotifier {
  RatingService._({
    AuthService? auth,
    GameGarageService? garage,
    GameRunsService? runs,
    StreakNotifier? notifier,
    RatingGetFn? getFn,
    RatingPostFn? postFn,
    DateTime Function()? now,
  }) : _auth = auth ?? AuthService.instance,
       _fixedGarage = garage,
       _fixedRuns = runs,
       _notifier = notifier ?? StreakNotifier.instance,
       _getFn = getFn ?? NotifierApi.get,
       _postFn = postFn ?? NotifierApi.post,
       _now = now ?? DateTime.now;

  static final RatingService instance = RatingService._();

  @visibleForTesting
  factory RatingService.forTesting({
    AuthService? auth,
    GameGarageService? garage,
    GameRunsService? runs,
    StreakNotifier? notifier,
    RatingGetFn? getFn,
    RatingPostFn? postFn,
    DateTime Function()? now,
  }) => RatingService._(
    auth: auth,
    garage: garage,
    runs: runs,
    notifier: notifier,
    getFn: getFn,
    postFn: postFn,
    now: now,
  );

  static const _cacheKey = 'rating_overview_cache_v1';
  static String cacheKeyForUser(String userId) => '$_cacheKey:$userId';
  static const _minRefreshGap = Duration(seconds: 10);

  final AuthService _auth;
  final GameGarageService? _fixedGarage;
  GameGarageService get _garage => _fixedGarage ?? GameGarageService.instance;
  final GameRunsService? _fixedRuns;
  GameRunsService get _runs => _fixedRuns ?? GameRunsService.instance;
  final StreakNotifier _notifier;
  final RatingGetFn _getFn;
  final RatingPostFn _postFn;
  final DateTime Function() _now;

  RatingOverview? _overview;
  RatingSeasonBoard? _seasonBoard;
  RatingSchoolBoard? _schoolBoard;
  bool _initialized = false;
  int _authGeneration = 0;
  String? _lastUserId;
  DateTime? _lastOverviewFetch;
  Future<RatingOverview?>? _inFlightOverview;

  /// Transient toast trigger when learning or game awards new rating points.
  final ValueNotifier<({int points, int seq})?> recentAward = ValueNotifier(
    null,
  );

  RatingOverview? get overview => _overview;
  RatingSeasonBoard? get seasonBoard => _seasonBoard;
  RatingSchoolBoard? get schoolBoard => _schoolBoard;

  bool get _canNetwork =>
      _auth.hasServerSession &&
      (BackendConfig.hasNotifier || _auth.isDevSession);

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _auth.addListener(_onAuthChanged);
    _lastUserId = _auth.currentUser?.id;
    await loadCached(userId: _lastUserId);
  }

  @visibleForTesting
  void disposeService() {
    if (_initialized) {
      _auth.removeListener(_onAuthChanged);
      _initialized = false;
    }
    recentAward.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    final nextUserId = _auth.currentUser?.id;
    if (nextUserId == _lastUserId) return;
    _authGeneration++;
    _lastUserId = nextUserId;
    _overview = null;
    _seasonBoard = null;
    _schoolBoard = null;
    _lastOverviewFetch = null;
    _inFlightOverview = null;
    recentAward.value = null;
    // Each account reloads its own rewards, including when offline.
    unawaited(_runs.cancelReminder());
    // Explicitly supplied services are shared across sessions.
    if (_fixedGarage != null) unawaited(_garage.syncRatingPaints(const []));
    if (_fixedRuns != null) unawaited(_runs.setFuelBoostUntil(null));
    unawaited(_notifier.cancelRatingReminder());
    notifyListeners();
    if (nextUserId != null) {
      unawaited(loadCached(userId: nextUserId));
      unawaited(fetchOverview(force: true));
    }
  }

  Future<RatingOverview?> loadCached({String? userId}) async {
    final uid = userId ?? _auth.currentUser?.id;
    if (uid == null) return null;
    final generation = _authGeneration;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_authGeneration != generation || _auth.currentUser?.id != uid) {
        return null;
      }
      if (_overview != null && !_overview!.stale) {
        return _overview;
      }
      final raw = prefs.getString(cacheKeyForUser(uid));
      if (raw == null || raw.isEmpty) return null;
      final saved = jsonDecode(raw);
      if (saved is! Map) return null;
      final body = saved['body'];
      if (body is! Map) return null;
      final fetchedMs = (saved['savedAt'] as num?)?.toInt();
      var parsed = RatingOverview.fromJson(
        Map<String, dynamic>.from(body),
        fetchedAt: fetchedMs != null
            ? DateTime.fromMillisecondsSinceEpoch(fetchedMs)
            : null,
        stale: true,
      );
      if (!parsed.isCurrentAt(_now())) {
        // Week rolled over offline: keep lifetime league/paints, clear stale week rows.
        parsed = parsed.copyWith(weekScore: 0, cohort: const RatingCohort());
      }
      if (_authGeneration != generation ||
          _auth.currentUser?.id != uid ||
          (_overview != null && !_overview!.stale)) {
        return _overview;
      }
      await _applyOverview(uid, parsed, persist: false);
      return _authGeneration == generation && _auth.currentUser?.id == uid
          ? parsed
          : null;
    } catch (_) {
      return null;
    }
  }

  Future<RatingOverview?> fetchOverview({bool force = false}) {
    final user = _auth.currentUser;
    if (user == null || !_canNetwork) return Future.value(_overview);
    if (!force && _inFlightOverview != null) return _inFlightOverview!;
    final now = _now();
    if (!force &&
        _overview != null &&
        !_overview!.stale &&
        _lastOverviewFetch != null &&
        now.difference(_lastOverviewFetch!) < _minRefreshGap) {
      return Future.value(_overview);
    }
    final userId = user.id;
    final generation = _authGeneration;
    final headers = _auth.serverHeaders;
    late final Future<RatingOverview?> future;
    future = () async {
      try {
        final resp = await _getFn(
          '/api/user/rating/overview',
          headers: headers,
        );
        if (_authGeneration != generation || _auth.currentUser?.id != userId) {
          return null;
        }
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body);
          if (data is Map && data['ok'] == true) {
            final next = RatingOverview.fromJson(
              Map<String, dynamic>.from(data),
              fetchedAt: _now(),
            );
            await _applyOverview(userId, next);
            if (_authGeneration != generation ||
                _auth.currentUser?.id != userId) {
              return null;
            }
            return _overview;
          }
        }
      } catch (e) {
        debugPrint('RatingService.fetchOverview: $e');
      } finally {
        if (identical(_inFlightOverview, future)) {
          _inFlightOverview = null;
        }
      }
      if (_authGeneration != generation || _auth.currentUser?.id != userId) {
        return null;
      }
      return _overview ?? await loadCached(userId: userId);
    }();
    _inFlightOverview = future;
    return future;
  }

  Future<RatingSeasonBoard?> fetchSeason({String? month}) async {
    final user = _auth.currentUser;
    if (user == null || !_canNetwork) return null;
    final userId = user.id;
    final generation = _authGeneration;
    bool current() =>
        generation == _authGeneration && _auth.currentUser?.id == userId;
    final headers = _auth.serverHeaders;
    try {
      final resp = await _getFn(
        '/api/user/rating/season',
        headers: headers,
        query: month == null ? null : {'month': month},
      );
      if (!current()) return null;
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is Map && data['ok'] == true) {
          final board = RatingSeasonBoard.fromJson(
            Map<String, dynamic>.from(data),
            fetchedAt: _now(),
          );
          if (month == null || month == _overview?.season) {
            _seasonBoard = board;
            notifyListeners();
          }
          return current() ? board : null;
        }
      }
    } catch (e) {
      debugPrint('RatingService.fetchSeason: $e');
    }
    return current() && month == null ? _seasonBoard : null;
  }

  Future<RatingSchoolBoard?> fetchSchool({String mode = 'week'}) async {
    if (!schoolPilotEnabled) return null;
    final user = _auth.currentUser;
    if (user == null || !_canNetwork) return null;
    final userId = user.id;
    final generation = _authGeneration;
    bool current() =>
        generation == _authGeneration && _auth.currentUser?.id == userId;
    final headers = _auth.serverHeaders;
    try {
      final resp = await _getFn(
        '/api/user/rating/school',
        headers: headers,
        query: {'mode': mode},
      );
      if (!current()) return null;
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is Map && data['ok'] == true) {
          final board = RatingSchoolBoard.fromJson(
            Map<String, dynamic>.from(data),
            fetchedAt: _now(),
          );
          _schoolBoard = board;
          if (_overview != null) {
            final nextGroupId = board.inGroup ? board.group!.id : null;
            if (_overview!.schoolGroupId != nextGroupId) {
              await _applyOverview(
                userId,
                nextGroupId == null
                    ? _overview!.copyWith(clearSchoolGroup: true)
                    : _overview!.copyWith(schoolGroupId: nextGroupId),
              );
            } else {
              notifyListeners();
            }
          } else {
            notifyListeners();
          }
          return current() ? board : null;
        }
      }
    } catch (e) {
      debugPrint('RatingService.fetchSchool: $e');
    }
    return current() ? _schoolBoard : null;
  }

  void setSchoolGroupId(String? groupId) {
    final overview = _overview;
    if (overview == null || overview.schoolGroupId == groupId) return;
    final next = groupId == null
        ? overview.copyWith(clearSchoolGroup: true)
        : overview.copyWith(schoolGroupId: groupId);
    _overview = next;
    _schoolBoard = null;
    final uid = _auth.currentUser?.id;
    if (uid != null) unawaited(_saveCache(uid, next));
    notifyListeners();
  }

  Future<bool> acknowledgeResults(List<String> ids) async {
    final user = _auth.currentUser;
    if (user == null || ids.isEmpty || !_canNetwork) return false;
    final userId = user.id;
    final generation = _authGeneration;
    bool current() =>
        generation == _authGeneration && _auth.currentUser?.id == userId;
    final headers = _auth.serverHeaders;
    try {
      final resp = await _postFn(
        '/api/user/rating/ack',
        idempotent: true,
        headers: headers,
        body: jsonEncode({'ids': ids}),
      );
      if (!current() || resp.statusCode != 200) {
        return false;
      }
      final data = jsonDecode(resp.body);
      if (data is! Map || data['ok'] != true) return false;
      final remaining = data['pendingResults'] is List
          ? [
              for (final item in data['pendingResults'] as List<dynamic>)
                if (item is Map && (item['id'] as String? ?? '').isNotEmpty)
                  RatingPendingResult.fromJson(item),
            ]
          : (_overview?.pendingResults
                    .where((r) => !ids.contains(r.id))
                    .toList(growable: false) ??
                const <RatingPendingResult>[]);
      if (_overview != null) {
        await _applyOverview(
          userId,
          _overview!.copyWith(pendingResults: remaining),
        );
      }
      return current();
    } catch (e) {
      debugPrint('RatingService.acknowledgeResults: $e');
      return false;
    }
  }

  Future<void> applyProgressSyncResponse(Map<String, dynamic> data) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) return;
    final generation = _authGeneration;
    final rawPaints = data['unlockedPaints'];
    if (rawPaints is List) {
      final paints = [
        for (final p in rawPaints)
          if (p is String) p,
      ];
      await _garage.syncRatingPaints(paints);
      if (generation != _authGeneration || _auth.currentUser?.id != userId) {
        return;
      }
      if (_overview != null && !listEquals(_overview!.unlockedPaints, paints)) {
        await _applyOverview(
          userId,
          _overview!.copyWith(unlockedPaints: paints),
        );
      }
    }
    if (generation != _authGeneration || _auth.currentUser?.id != userId) {
      return;
    }
    final awarded = (data['ratingAwarded'] as num?)?.toInt() ?? 0;
    if (awarded > 0) {
      recentAward.value = (
        points: awarded,
        seq: (recentAward.value?.seq ?? 0) + 1,
      );
    }
    if (awarded > 0 ||
        data['hasPendingResults'] == true ||
        (_overview != null && !_overview!.isCurrentAt(_now()))) {
      unawaited(fetchOverview(force: true));
    }
  }

  Future<void> applyGameScoreResponse(Map<String, dynamic> data) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) return;
    final awarded = (data['ratingAwarded'] as num?)?.toInt() ?? 0;
    if (awarded > 0) {
      recentAward.value = (
        points: awarded,
        seq: (recentAward.value?.seq ?? 0) + 1,
      );
    }
    final rawRating = data['rating'];
    if (rawRating is Map) {
      final rawCohort = rawRating['cohort'];
      final hasFreshCohort =
          rawCohort is Map &&
          ((rawCohort['top'] as List?)?.isNotEmpty == true ||
              rawCohort['me'] is Map);
      final parsed = RatingOverview.fromJson(
        Map<String, dynamic>.from(rawRating),
        fetchedAt: _now(),
      ).preserveCohortIfEmpty(_overview);
      await _applyOverview(userId, parsed);
      if (!hasFreshCohort &&
          (parsed.weekScore > 0 ||
              awarded > 0 ||
              parsed.pendingResults.isNotEmpty)) {
        unawaited(fetchOverview(force: true));
      }
    } else if (awarded > 0) {
      unawaited(fetchOverview(force: true));
    }
  }

  Future<void> _applyOverview(
    String userId,
    RatingOverview next, {
    bool persist = true,
  }) async {
    if (_auth.currentUser?.id != userId) return;
    final generation = _authGeneration;
    _overview = next;
    _lastOverviewFetch = next.fetchedAt ?? _now();
    await Future.wait([
      _garage.syncRatingPaints(next.unlockedPaints),
      _runs.setFuelBoostUntil(next.fuelBoostUntil),
    ]);
    if (generation != _authGeneration ||
        _auth.currentUser?.id != userId ||
        !identical(_overview, next)) {
      return;
    }
    unawaited(_notifier.refreshRatingReminder(next));
    if (persist) unawaited(_saveCache(userId, next));
    notifyListeners();
  }

  Future<void> _saveCache(String userId, RatingOverview overview) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        cacheKeyForUser(userId),
        jsonEncode({
          'savedAt': _now().millisecondsSinceEpoch,
          'body': overview.toJson(),
        }),
      );
    } catch (_) {}
  }

  @visibleForTesting
  void setOverviewForTest(RatingOverview? overview) {
    _overview = overview;
    if (overview != null) {
      unawaited(_garage.syncRatingPaints(overview.unlockedPaints));
      unawaited(_runs.setFuelBoostUntil(overview.fuelBoostUntil));
    }
    notifyListeners();
  }

  @visibleForTesting
  void setBoardsForTest({
    RatingOverview? overview,
    RatingSeasonBoard? season,
    RatingSchoolBoard? school,
  }) {
    if (overview != null) _overview = overview;
    if (season != null) _seasonBoard = season;
    if (school != null) _schoolBoard = school;
    notifyListeners();
  }
}
