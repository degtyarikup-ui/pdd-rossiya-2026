import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/core/config/game_economy.dart';
import 'package:pdd_app/data/models/progress_snapshot.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/referral_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-app mock backend for dev / test builds.
///
/// Allows full testing of referral code generation, claiming, self-referral
/// prevention, duplicate claim prevention, inviter rewards, and Premium grants
/// without requiring live OAuth registrations or Cloudflare worker deployments.
class DevMockEndpoint {
  DevMockEndpoint._();

  static const String prefixToken = 'dev_token_';
  static const String defaultCodeUser1 = 'DEVTEST1';
  static const String defaultCodeUser2 = 'DEVTEST2';
  static const String seedFriendCode = 'FRIEND26';

  static const Map<String, String> defaultCodeOwners = {
    defaultCodeUser1: 'dev_tester_1',
    defaultCodeUser2: 'dev_tester_2',
    seedFriendCode: 'virtual_friend',
  };

  /// Route by the request credential, never by the currently visible account.
  static bool shouldHandle(Map<String, String>? headers) =>
      AuthService.debugSignInAvailable && _extractUserId(headers) != null;

  static String? _extractUserId(Map<String, String>? headers) {
    final auth = headers?['authorization'];
    const prefix = 'Bearer $prefixToken';
    if (auth == null || !auth.startsWith(prefix)) return null;
    final id = auth.substring(prefix.length);
    return RegExp(r'^(dev_|debug_)[a-zA-Z0-9_]{1,48}$').hasMatch(id)
        ? id
        : null;
  }

  static Future<void> _tail = Future.value();

  static Future<http.Response> _serial(
    Future<http.Response> Function() action,
  ) {
    final request = _tail.then((_) => action());
    _tail = request.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return request;
  }

  static String _defaultCodeForUser(String userId) {
    if (userId == 'dev_tester_1' || userId == 'debug_tester') {
      return defaultCodeUser1;
    }
    if (userId == 'dev_tester_2') {
      return defaultCodeUser2;
    }
    final cleaned = userId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final padded = cleaned.padRight(6, 'X');
    return 'DEV${padded.substring(0, padded.length.clamp(0, 5))}';
  }

  static Future<Map<String, dynamic>> _getUserReferralData(
    SharedPreferences prefs,
    String userId,
  ) async {
    final key = 'dev_mock_referrals_$userId';
    final raw = prefs.getString(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        return {
          ...jsonDecode(raw) as Map<String, dynamic>,
          'friendBonusDays': 2,
        };
      } catch (_) {}
    }
    final code = _defaultCodeForUser(userId);
    final initial = <String, dynamic>{
      'ok': true,
      'code': code,
      'link': 'https://pdd-drive.app/app/?ref=$code',
      'invitedCount': 0,
      'rewardDays': 0,
      'hasUsedReferral': false,
      'referredBy': null,
      'referralCodeUsed': null,
      'friendBonusDays': 2,
      'inviterBonusDays': 2,
    };
    await prefs.setString(key, jsonEncode(initial));
    return initial;
  }

  static Future<void> _saveUserReferralData(
    SharedPreferences prefs,
    String userId,
    Map<String, dynamic> data,
  ) async {
    await prefs.setString('dev_mock_referrals_$userId', jsonEncode(data));
  }

  static Future<Map<String, String>> _getCodeOwners(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString('dev_mock_code_owners');
    final map = <String, String>{...defaultCodeOwners};
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          map[entry.key] = entry.value.toString();
        }
      } catch (_) {}
    }
    return map;
  }

  static Future<void> _registerCodeOwner(
    SharedPreferences prefs,
    String code,
    String userId,
  ) async {
    final owners = await _getCodeOwners(prefs);
    owners[code] = userId;
    await prefs.setString('dev_mock_code_owners', jsonEncode(owners));
  }

  static Future<void> _addPremiumDays(
    SharedPreferences prefs,
    String userId,
    int days, {
    String source = 'referral',
  }) async {
    final key = 'dev_mock_premium_$userId';
    final raw = prefs.getString(key);
    DateTime currentExpiry = DateTime.now();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final exp = DateTime.tryParse(
          decoded['premiumExpiresAt'] as String? ?? '',
        );
        if (exp != null && exp.isAfter(currentExpiry)) {
          currentExpiry = exp;
        }
      } catch (_) {}
    }
    final newExpiry = currentExpiry.add(Duration(days: days));
    final data = {
      'isPremium': true,
      'premiumExpiresAt': newExpiry.toIso8601String(),
      'premiumSource': source,
    };
    await prefs.setString(key, jsonEncode(data));
  }

  static Future<Map<String, dynamic>> _getPremiumData(
    SharedPreferences prefs,
    String userId,
  ) async {
    final key = 'dev_mock_premium_$userId';
    final raw = prefs.getString(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final exp = DateTime.tryParse(
          decoded['premiumExpiresAt'] as String? ?? '',
        );
        final isPremium = exp != null && exp.isAfter(DateTime.now());
        return {
          'isPremium': isPremium,
          'premiumExpiresAt': isPremium ? exp.toIso8601String() : null,
          'premiumSource': isPremium
              ? (decoded['premiumSource'] ?? 'referral')
              : null,
        };
      } catch (_) {}
    }
    return {
      'isPremium': false,
      'premiumExpiresAt': null,
      'premiumSource': null,
    };
  }

  /// The mock account has its own weekly board and cumulative score per run.
  static Future<http.Response> _gameRating(
    SharedPreferences prefs,
    String userId, {
    Map<String, dynamic>? result,
  }) async {
    final moscow = DateTime.now().toUtc().add(const Duration(hours: 3));
    final weekStart = DateTime.utc(
      moscow.year,
      moscow.month,
      moscow.day - (moscow.weekday - DateTime.monday),
    );
    final endsAt = weekStart.add(const Duration(days: 7, hours: -3));
    final week = weekStart.toIso8601String().substring(0, 10);
    final key = 'dev_mock_game_rating_$userId';
    final saved = jsonDecode(prefs.getString(key) ?? '{}') as Map;
    final current = saved['week'] == week;
    final runs = current
        ? Map<String, int>.from(saved['runs'] as Map)
        : <String, int>{};
    var name = current ? saved['name'] as String : '';
    var total = current
        ? (saved['total'] as int? ??
              runs.values.fold<int>(0, (sum, score) => sum + score))
        : 0;
    final initialTotal = total;
    if (result != null) {
      final id = result['runId'];
      final score = result['runScore'] ?? result['score'];
      if (id is! String || id.isEmpty || score is! int || score < 0) {
        return http.Response('{"error":"invalid_score"}', 400);
      }
      final capped = score.clamp(0, GameEconomy.maxRunScore);
      final delta = result['delta'];
      final baseline = result['newRun'] == false && delta is int
          ? (capped - delta).clamp(0, capped)
          : 0;
      final previous = runs[id] ?? baseline;
      if (capped > previous) {
        runs[id] = capped;
        total += capped - previous;
      }
      if (result['name'] is String) name = result['name'] as String;
      await prefs.setString(
        key,
        jsonEncode({'week': week, 'runs': runs, 'name': name, 'total': total}),
      );
    }
    final currentUser = AuthService.instance.currentUser;
    final row = total == 0
        ? null
        : {
            'rank': 1,
            'name': name,
            'score': total,
            'runs': runs.length,
            'isMe': true,
          };
    Map<String, dynamic>? ratingPayload;
    var ratingAwarded = 0;
    if (result != null) {
      ratingAwarded = total > initialTotal ? total - initialTotal : 0;
      ratingPayload = await _recordMockRatingPoints(
        prefs,
        userId,
        delta: ratingAwarded,
        name: name.isNotEmpty ? name : (currentUser?.name ?? 'Тестировщик'),
        newRun: result['newRun'] != false,
      );
    }
    return http.Response(
      jsonEncode({
        'week': week,
        'endsAt': endsAt.toIso8601String(),
        'total': row == null ? 0 : 1,
        'top': [?row],
        'me': row,
        if (result != null) ...{
          'ok': true,
          'rank': row == null ? 0 : 1,
          'weekScore': total,
          'ratingAwarded': ratingAwarded,
          'rating': ratingPayload,
        },
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  static ({
    String week,
    String weekEndsAt,
    String season,
    String seasonEndsAt,
    String day,
  })
  _mockCalendar() {
    final moscow = DateTime.now().toUtc().add(const Duration(hours: 3));
    final day = moscow.toIso8601String().substring(0, 10);
    final weekStart = DateTime.utc(
      moscow.year,
      moscow.month,
      moscow.day - (moscow.weekday - DateTime.monday),
    );
    final weekEnd = weekStart.add(const Duration(days: 7, hours: -3));
    final seasonStart = DateTime.utc(moscow.year, moscow.month, 1);
    final seasonEnd = DateTime.utc(
      moscow.year,
      moscow.month + 1,
      1,
    ).subtract(const Duration(hours: 3));
    final thursday = weekStart.add(const Duration(days: 3));
    final yearStart = DateTime.utc(thursday.year, 1, 1);
    final isoWeek = ((thursday.difference(yearStart).inDays + 1) / 7).ceil();
    final weekKey = '${thursday.year}-W${isoWeek.toString().padLeft(2, '0')}';
    final seasonKey =
        '${seasonStart.year}-${seasonStart.month.toString().padLeft(2, '0')}';
    return (
      week: weekKey,
      weekEndsAt: weekEnd.toIso8601String(),
      season: seasonKey,
      seasonEndsAt: seasonEnd.toIso8601String(),
      day: day,
    );
  }

  static Future<Map<String, dynamic>> _loadMockRating(
    SharedPreferences prefs,
    String userId, {
    String? nameOverride,
  }) async {
    final cal = _mockCalendar();
    final key = 'dev_mock_rating_$userId';
    final raw = prefs.getString(key);
    final saved = raw != null && raw.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
        : <String, dynamic>{};
    final tier = ((saved['tier'] as num?)?.toInt() ?? 1).clamp(1, 6);
    final weekScore = saved['week'] == cal.week
        ? (saved['weekScore'] as num?)?.toInt() ?? 0
        : 0;
    final seasonScore = saved['season'] == cal.season
        ? (saved['seasonScore'] as num?)?.toInt() ?? 0
        : 0;
    final dailyRaw = saved['day'] == cal.day && saved['daily'] is Map
        ? Map<String, dynamic>.from(saved['daily'] as Map)
        : <String, dynamic>{};
    final gameRuns = (dailyRaw['gameRunsToday'] as num?)?.toInt() ?? 0;
    final gamePoints = (dailyRaw['gamePoints'] as num?)?.toInt() ?? 0;
    final studyPoints = (dailyRaw['studyPoints'] as num?)?.toInt() ?? 0;
    final comboDone = dailyRaw['comboDone'] == true;
    final current = AuthService.instance.currentUser;
    final playerName = nameOverride?.isNotEmpty == true
        ? nameOverride!
        : (saved['name'] as String? ?? current?.name ?? 'Тестировщик');
    const names = [
      (
        id: 'cadet',
        name: 'Курсант',
        metal: 'bronze',
        safe: true,
        promote: 10,
        demote: 0,
      ),
      (
        id: 'driver',
        name: 'Водитель',
        metal: 'silver',
        safe: true,
        promote: 8,
        demote: 0,
      ),
      (
        id: 'confident',
        name: 'Уверенный',
        metal: 'gold',
        safe: false,
        promote: 6,
        demote: 5,
      ),
      (
        id: 'pro',
        name: 'Профи',
        metal: 'platinum',
        safe: false,
        promote: 5,
        demote: 5,
      ),
      (
        id: 'instructor',
        name: 'Инструктор',
        metal: 'emerald',
        safe: false,
        promote: 3,
        demote: 6,
      ),
      (
        id: 'legend',
        name: 'Легенда ПДД',
        metal: 'ruby',
        safe: false,
        promote: 0,
        demote: 7,
      ),
    ];
    final cfg = names[tier - 1];
    final top = weekScore > 0
        ? [
            {
              'rank': 1,
              'name': playerName,
              'score': weekScore,
              'league': tier,
              'isMe': true,
              'isPremium':
                  (await _getPremiumData(prefs, userId))['isPremium'] == true,
              'avatarUrl': null,
            },
          ]
        : const <Map<String, dynamic>>[];
    final bestSeasonRank = (saved['bestSeasonRank'] as num?)?.toInt();
    return {
      'ok': true,
      'week': cal.week,
      'weekEndsAt': cal.weekEndsAt,
      'season': cal.season,
      'seasonEndsAt': cal.seasonEndsAt,
      'league': {
        'tier': tier,
        'id': cfg.id,
        'name': cfg.name,
        'metal': cfg.metal,
        'safe': cfg.safe,
      },
      'peakLeague': tier,
      'bestSeasonRank': bestSeasonRank,
      'weekScore': weekScore,
      'seasonScore': seasonScore,
      'medals': {'gold': 0, 'silver': 0, 'bronze': 0},
      'unlockedPaints': [
        if (tier >= 5 ||
            (bestSeasonRank != null &&
                bestSeasonRank >= 1 &&
                bestSeasonRank <= 5))
          'gold_metallic',
        if (tier >= 4 ||
            (bestSeasonRank != null &&
                bestSeasonRank >= 1 &&
                bestSeasonRank <= 5))
          'carbon',
        if (tier >= 6 ||
            (bestSeasonRank != null &&
                bestSeasonRank >= 1 &&
                bestSeasonRank <= 3))
          'ruby',
      ],
      'fuelBoostUntil': saved['fuelBoostUntil'],
      'daily': {
        'day': cal.day,
        'totalPoints': gamePoints + studyPoints,
        'gamePoints': gamePoints,
        'gameDailyCap': 2500,
        'gameRunsToday': gameRuns,
        'currentRunMultiplier': gameRuns < 4
            ? 1.0
            : gameRuns < 8
            ? 0.5
            : gameRuns < 12
            ? 0.2
            : 0.0,
        'studyPoints': studyPoints,
        'studyDailyCap': 2500,
        'examsToday': 0,
        'mistakeFixesToday': 0,
        'mistakeDailyLimit': 10,
        'comboDone': comboDone,
        'streakBonusDone': gamePoints + studyPoints > 0,
      },
      'cohort': {
        'week': cal.week,
        'league': tier,
        'endsAt': cal.weekEndsAt,
        'total': top.length,
        'finalized': false,
        'zones': {
          'promoteCount': top.length >= 3
              ? cfg.promote.clamp(1, top.length)
              : 0,
          'demoteCount': top.length >= 10 ? cfg.demote : 0,
        },
        'top': top,
        'me': top.isNotEmpty ? top.first : null,
      },
      'schoolGroup': null,
      'seasonHistory': const [],
      'pendingResults': saved['pendingResults'] is List
          ? saved['pendingResults']
          : const [],
    };
  }

  static Future<Map<String, dynamic>> _recordMockRatingPoints(
    SharedPreferences prefs,
    String userId, {
    required int delta,
    required String name,
    required bool newRun,
  }) async {
    final cal = _mockCalendar();
    final key = 'dev_mock_rating_$userId';
    final raw = prefs.getString(key);
    final saved = raw != null && raw.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
        : <String, dynamic>{};
    final weekScore =
        (saved['week'] == cal.week
            ? (saved['weekScore'] as num?)?.toInt() ?? 0
            : 0) +
        delta;
    final seasonScore =
        (saved['season'] == cal.season
            ? (saved['seasonScore'] as num?)?.toInt() ?? 0
            : 0) +
        delta;
    final dailyRaw = saved['day'] == cal.day && saved['daily'] is Map
        ? Map<String, dynamic>.from(saved['daily'] as Map)
        : <String, dynamic>{};
    final runsToday =
        ((dailyRaw['gameRunsToday'] as num?)?.toInt() ?? 0) +
        (newRun && delta > 0 ? 1 : 0);
    final gamePoints =
        (((dailyRaw['gamePoints'] as num?)?.toInt() ?? 0) + delta).clamp(
          0,
          2500,
        );
    saved['week'] = cal.week;
    saved['weekScore'] = weekScore;
    saved['season'] = cal.season;
    saved['seasonScore'] = seasonScore;
    saved['day'] = cal.day;
    saved['name'] = name;
    saved['daily'] = {
      ...dailyRaw,
      'gameRunsToday': runsToday,
      'gamePoints': gamePoints,
    };
    await prefs.setString(key, jsonEncode(saved));
    return _loadMockRating(prefs, userId, nameOverride: name);
  }

  /// Handles GET requests for dev mock sessions.
  static Future<http.Response> handleGet(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? query,
  }) => _serial(() async {
    final userId = _extractUserId(headers);
    if (userId == null) return http.Response('{"error":"unauthorized"}', 401);
    final prefs = await SharedPreferences.getInstance();

    if (path == '/api/user/progress') {
      final progress = jsonDecode(
        prefs.getString('dev_mock_progress_$userId') ?? '{}',
      );
      return http.Response(
        jsonEncode({'ok': true, 'progress': progress}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/game/leaderboard') return _gameRating(prefs, userId);

    if (path == '/api/user/rating/overview') {
      final payload = await _loadMockRating(prefs, userId);
      return http.Response(
        jsonEncode(payload),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/user/rating/season') {
      final overview = await _loadMockRating(prefs, userId);
      final score = (overview['seasonScore'] as num?)?.toInt() ?? 0;
      final me = score > 0
          ? {
              'rank': 1,
              'name': AuthService.instance.currentUser?.name ?? 'Тестировщик',
              'score': score,
              'league': (overview['league'] as Map)['tier'],
              'isMe': true,
              'isPremium': false,
              'avatarUrl': null,
            }
          : null;
      return http.Response(
        jsonEncode({
          'ok': true,
          'season': overview['season'],
          'endsAt': overview['seasonEndsAt'],
          'total': me == null ? 0 : 1,
          'finalized': false,
          'top': [?me],
          'me': me,
          'hallOfFame': const [],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/user/rating/school') {
      return http.Response(
        jsonEncode({
          'ok': true,
          'inGroup': false,
          'group': null,
          'mode': query?['mode'] == 'season' ? 'season' : 'week',
          'total': 0,
          'top': const [],
          'me': null,
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/user/referral') {
      final data = await _getUserReferralData(prefs, userId);
      final code = data['code'] as String? ?? _defaultCodeForUser(userId);
      await _registerCodeOwner(prefs, code, userId);
      return http.Response(
        jsonEncode(data),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/user/status') {
      final status = await _getPremiumData(prefs, userId);
      return http.Response(
        jsonEncode(status),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    return http.Response('{"error":"not_found"}', 404);
  });

  /// Handles POST requests for dev mock sessions.
  static Future<http.Response> handlePost(
    String path, {
    Map<String, String>? headers,
    String? body,
  }) => _serial(() async {
    final userId = _extractUserId(headers);
    if (userId == null) return http.Response('{"error":"unauthorized"}', 401);
    final prefs = await SharedPreferences.getInstance();

    if (path == '/api/user/progress/sync') {
      final payload = jsonDecode(body ?? '{}');
      if (payload is! Map ||
          payload['userId'] != userId ||
          payload['progress'] is! Map<String, dynamic>) {
        return http.Response('{"error":"invalid_progress"}', 400);
      }
      final key = 'dev_mock_progress_$userId';
      final previous =
          jsonDecode(prefs.getString(key) ?? '{}') as Map<String, dynamic>;
      final merged = mergeProgressSnapshots(previous, payload['progress']);
      await prefs.setString(key, jsonEncode(merged));
      return http.Response(
        jsonEncode({'ok': true, 'progress': merged}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (path == '/api/game/run') {
      return http.Response('{"ok":true,"ranked":true}', 200);
    }
    if (path == '/api/game/score') {
      return _gameRating(
        prefs,
        userId,
        result: jsonDecode(body ?? '{}') as Map<String, dynamic>,
      );
    }

    if (path == '/api/user/rating/ack') {
      final raw = prefs.getString('dev_mock_rating_$userId');
      if (raw != null && raw.isNotEmpty) {
        final saved = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final acked = {
          for (final id
              in (jsonDecode(body ?? '{}') as Map)['ids'] as List? ?? const [])
            if (id is String) id,
        };
        final existing = (saved['pendingResults'] as List? ?? const [])
            .whereType<Map>()
            .where((item) => !acked.contains(item['id']))
            .toList();
        saved['pendingResults'] = existing;
        await prefs.setString('dev_mock_rating_$userId', jsonEncode(saved));
        return http.Response(
          jsonEncode({'ok': true, 'pendingResults': existing}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode({'ok': true, 'pendingResults': const []}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/user/referral/claim' || path == '/api/user/promo/claim') {
      Map<String, dynamic> bodyJson = {};
      try {
        if (body != null && body.isNotEmpty) {
          bodyJson = jsonDecode(body) as Map<String, dynamic>;
        }
      } catch (_) {}

      final cleanCode = normalizeReferralCode(bodyJson['code']);

      if (cleanCode == null) {
        return http.Response(
          jsonEncode({'error': 'invalid_code'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path == '/api/user/promo/claim' && cleanCode == 'PREMIUM7') {
        final receipt = 'dev_mock_promo_${userId}_$cleanCode';
        final alreadyApplied = prefs.getBool(receipt) == true;
        if (!alreadyApplied) {
          await _addPremiumDays(prefs, userId, 7, source: 'promo');
          await prefs.setBool(receipt, true);
        }
        return http.Response(
          jsonEncode({
            'ok': true,
            'kind': 'promotion',
            'alreadyApplied': alreadyApplied,
            'daysAdded': 7,
            ...await _getPremiumData(prefs, userId),
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      final userData = await _getUserReferralData(prefs, userId);
      final userOwnCode = userData['code'] as String?;

      if (userOwnCode == cleanCode) {
        return http.Response(
          jsonEncode({'error': 'cannot_refer_self'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (userData['hasUsedReferral'] == true &&
          userData['referralCodeUsed'] == cleanCode) {
        return _claimSuccess(prefs, userId, alreadyApplied: true);
      }
      if (userData['hasUsedReferral'] == true) {
        return http.Response(
          jsonEncode({'error': 'already_claimed'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      final createdKey = 'dev_mock_created_$userId';
      final created =
          prefs.getInt(createdKey) ?? DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt(createdKey, created);
      if (DateTime.now().millisecondsSinceEpoch - created >
          const Duration(days: 7).inMilliseconds) {
        return http.Response(
          jsonEncode({'error': 'referral_ineligible'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      final owners = await _getCodeOwners(prefs);
      final inviterId = owners[cleanCode];

      if (inviterId == null) {
        return http.Response(
          jsonEncode({'error': 'code_not_found'}),
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (inviterId == userId) {
        return http.Response(
          jsonEncode({'error': 'cannot_refer_self'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      // 1. Reward friend (current user) +2 days of Premium
      userData['hasUsedReferral'] = true;
      userData['referralCodeUsed'] = cleanCode;
      await _saveUserReferralData(prefs, userId, userData);
      await _addPremiumDays(prefs, userId, 2);

      // 2. Reward inviter if known test user (+1 invite, +2 bonus days)
      if (inviterId != 'virtual_friend') {
        final inviterData = await _getUserReferralData(prefs, inviterId);
        final currentCount =
            (inviterData['invitedCount'] as num?)?.toInt() ?? 0;
        final currentDays = (inviterData['rewardDays'] as num?)?.toInt() ?? 0;
        inviterData['invitedCount'] = currentCount + 1;
        inviterData['rewardDays'] = currentDays + 2;
        await _saveUserReferralData(prefs, inviterId, inviterData);
        await _addPremiumDays(prefs, inviterId, 2);
      }

      return _claimSuccess(prefs, userId);
    }

    final profileKey = 'dev_mock_profile_$userId';
    if (path == '/api/user/profile' || path == '/api/user/sync') {
      final settings =
          jsonDecode(prefs.getString(profileKey) ?? '{}')
              as Map<String, dynamic>;
      if (path == '/api/user/profile') {
        final patch = jsonDecode(body ?? '{}') as Map<String, dynamic>;
        if (patch['id'] != userId) return http.Response('{}', 403);
        settings['id'] = userId;
        settings['revision'] = (settings['revision'] as int? ?? 0) + 1;
        if (patch.containsKey('nickname')) {
          settings['nickname'] = patch['nickname'];
        }
        if (patch.containsKey('avatar')) {
          settings['useDefaultAvatar'] = patch['avatar'] == 'cone';
          settings['photo'] = patch['photo'];
          settings['avatarId'] = patch['photo'] == null
              ? null
              : 'dev_${settings['revision']}';
        }
        await prefs.setString(profileKey, jsonEncode(settings));
        return http.Response(
          jsonEncode({'ok': true, 'profile': settings}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      final premium = await _getPremiumData(prefs, userId);
      final current = AuthService.instance.currentUser;
      return http.Response(
        jsonEncode({
          'ok': true,
          if (settings.isNotEmpty) 'profile': settings,
          'user': {
            'id': userId,
            'name': current?.name ?? 'Тестировщик',
            'email': current?.email ?? '$userId@example.com',
            'provider': current?.provider.name ?? 'google',
          },
          'isPremium': premium['isPremium'],
          'premiumExpiresAt': premium['premiumExpiresAt'],
          'premiumSource': premium['premiumSource'],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/user/delete') {
      await prefs.remove(profileKey);
      await prefs.remove('dev_mock_referrals_$userId');
      await prefs.remove('dev_mock_premium_$userId');
      await prefs.remove('dev_mock_progress_$userId');
      await prefs.remove('dev_mock_game_rating_$userId');
      await prefs.remove('dev_mock_rating_$userId');
      return http.Response(
        jsonEncode({'ok': true, 'deleted': userId}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/auth/logout') {
      return http.Response(
        jsonEncode({'ok': true}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    return http.Response('{"error":"not_found"}', 404);
  });

  static Future<http.Response> _claimSuccess(
    SharedPreferences prefs,
    String userId, {
    bool alreadyApplied = false,
  }) async => http.Response(
    jsonEncode({
      'ok': true,
      'daysAdded': 2,
      'inviterDaysAdded': 2,
      'alreadyApplied': alreadyApplied,
      ...await _getPremiumData(prefs, userId),
    }),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  @visibleForTesting
  static Future<void> resetForTesting() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs
        .getKeys()
        .where(
          (k) =>
              k.startsWith('dev_mock_profile_') ||
              k.startsWith('dev_mock_referrals_') ||
              k.startsWith('dev_mock_premium_') ||
              k.startsWith('dev_mock_progress_') ||
              k.startsWith('dev_mock_game_rating_') ||
              k.startsWith('dev_mock_rating_') ||
              k == 'dev_mock_code_owners',
        )
        .toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }
}
