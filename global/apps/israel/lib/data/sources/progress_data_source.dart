import 'dart:convert';
import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/data/models/achievement_stats.dart';
import 'package:pdd_israel/data/models/marathon_progress.dart';
import 'package:pdd_israel/data/models/progress_snapshot.dart';
import 'package:pdd_israel/data/models/question_identity.dart';
import 'package:pdd_israel/data/models/question_answer_source.dart';

import 'package:pdd_israel/data/models/app_settings.dart';
import 'package:pdd_israel/data/models/streak.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/services/progress_sync_service.dart';
import 'package:pdd_israel/data/models/daily_answers.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/sources/profile_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Локальный кэш прогресса в [SharedPreferences].
class ProgressDataSource {
  String _keyFor(TicketCategory c, String first, String second) => switch (c) {
    TicketCategory.b => first,
    TicketCategory.c => second,
    _ => '${first}_${c.name}',
  };

  ProgressDataSource({
    Future<void> Function(Streak, AppLocalizations)? homeWidgetUpdater,
  }) : _homeWidgetUpdater = homeWidgetUpdater;

  final Future<void> Function(Streak, AppLocalizations)? _homeWidgetUpdater;

  static const String _keyAchievementStats = 'achievement_stats';
  static const String _legacyProgress = 'question_progress';
  static const String _legacyTicketProgress = 'ticket_progress';
  static const String _legacyFavorites = 'favorites';
  static const String _legacyExamResults = 'exam_results';

  static const String _keyProgressAb = 'question_progress_ab';
  static const String _keyProgressCd = 'question_progress_cd';
  static const String _keyTicketProgressAb = 'ticket_progress_ab';
  static const String _keyTicketProgressCd = 'ticket_progress_cd';
  static const String _keyResetAt = 'progress_reset_at';
  static const String _keyFavoriteStatesAb = 'favorite_states_ab';
  static const String _keyFavoriteStatesCd = 'favorite_states_cd';
  static const String _keyFavoritesAb = 'favorites_ab';
  static const String _keyFavoritesCd = 'favorites_cd';
  static const String _keyExamResultsAb = 'exam_results_ab';
  static const String _keyExamResultsCd = 'exam_results_cd';
  static const String _keySettings = 'app_settings';

  // --- Серия (стрик) ---
  static const String _keyStreakCurrent = 'streak_current';
  static const String _keyStreakLongest = 'streak_longest';
  static const String _keyStreakLastActive = 'streak_last_active';
  static const String _keyStreakStartDate = 'streak_start_date';
  static const String _keyStreakActiveDays = 'streak_active_days';
  static const String _keyStreakCelebrationPending =
      'streak_celebration_pending';

  /// Незаконченная тренировка: куда вернуться одним нажатием с главной.
  static const String _keyUnfinishedSession = 'unfinished_session';
  static String _marathonKey(TicketCategory category) =>
      'marathon_v1_${category.name}';

  /// Максимум хранимых дней активности в локальном кэше (год для календаря).
  static const int _maxStoredActiveDays = 365;

  /// Исторический размер окна кэша: если на устройстве сохранено не меньше
  /// 30 непрерывных дней, серия длиннее кэша остаётся валидной.
  static const int _minConsistencyWindowDays = 30;

  /// Ключи прежней облачной синхронизации — чистим один раз при апгрейде.
  static const List<String> _obsoleteCloudKeys = [
    'guest_mode',
    'progress_cloud_owner_id',
    'progress_local_updated_ms',
  ];

  late SharedPreferences _raw;
  ProfilePreferences? _fixed;
  String? _owner;

  ProfilePreferences get _prefs =>
      _fixed ?? ProfilePreferences.forOwner(_raw, answerHistoryOwner);

  /// A delayed write stays on the profile where the operation started.
  ProgressDataSource _view(ProfilePreferences prefs, String owner) =>
      ProgressDataSource()
        .._raw = prefs.raw
        .._fixed = prefs
        .._owner = owner;

  ProgressDataSource get _captured =>
      _fixed != null ? this : _view(_prefs, answerHistoryOwner);

  void profileChanged() {
    _imports.add(++_importRevision);
    unawaited(refreshHomeWidget());
  }

  final _imports = StreamController<int>.broadcast();
  Stream<int> get imports => _imports.stream;
  int _importRevision = 0;

  Future<void> init() async {
    _raw = await SharedPreferences.getInstance();
    await ProfilePreferences.initialize(
      _raw,
      matches: (id, legacy) =>
          ProgressSyncService.matchesSavedProgress(_raw, id, _view(legacy, id)),
    );
    _migrateLegacyIfNeeded();
    _migrateQuestionIdentities();
    _purgeObsoleteCloudKeys();
    unawaited(refreshHomeWidget());
  }

  Future<void> _widgetUpdates = Future<void>.value();

  /// Serialize reads so an older publication cannot overwrite a reset/import.
  Future<void> refreshHomeWidget() {
    if (_homeWidgetUpdater == null) return Future<void>.value();
    _widgetUpdates = _widgetUpdates.then((_) async {
      try {
        final settings = await loadAppSettings();
        final l10n = lookupAppLocalizations(
          Locale(settings.effectiveLanguageCode),
        );
        await _homeWidgetUpdater(await loadStreak(), l10n);
      } catch (error) {
        // An optional widget failure must not poison all later publications.
        debugPrint('Home widget refresh failed: ${error.runtimeType}');
      }
    });
    return _widgetUpdates;
  }

  void _migrateLegacyIfNeeded() {
    void migrateString(String legacyKey, String newKey) {
      final legacy = _prefs.getString(legacyKey);
      if (legacy != null &&
          legacy.isNotEmpty &&
          _prefs.getString(newKey) == null) {
        _prefs.setString(newKey, legacy);
      }
      if (legacy != null) {
        _prefs.remove(legacyKey);
      }
    }

    migrateString(_legacyProgress, _keyProgressAb);
    migrateString(_legacyTicketProgress, _keyTicketProgressAb);
    migrateString(_legacyFavorites, _keyFavoritesAb);
    migrateString(_legacyExamResults, _keyExamResultsAb);
  }

  void _purgeObsoleteCloudKeys() {
    for (final key in _obsoleteCloudKeys) {
      if (_raw.containsKey(key)) {
        _raw.remove(key);
      }
    }
  }

  // Older versions shared one record between different ticket illustrations.
  // Preserve that initial state for both variants, then store future changes
  // independently. An explicit new favorite tombstone must never be recreated.
  void _migrateQuestionIdentities() {
    for (final category in TicketCategory.values) {
      final progress = _loadMap(_progressKey(category));
      final favorites = _loadList(_favoritesKey(category));
      final stateKey = _keyFor(
        category,
        _keyFavoriteStatesAb,
        _keyFavoriteStatesCd,
      );
      final states = _loadMap(stateKey);
      var progressChanged = false;
      var favoritesChanged = false;
      var statesChanged = false;
      for (final entry in QuestionIdentity.aliases[category]!.entries) {
        final variant = entry.key;
        final legacy = entry.value;
        if (!progress.containsKey(variant) && progress[legacy] is Map) {
          progress[variant] = jsonDecode(jsonEncode(progress[legacy]));
          progressChanged = true;
        }
        if (!states.containsKey(variant)) {
          final oldState = states[legacy];
          final present = oldState is Map
              ? oldState['present'] == true
              : favorites.contains(legacy);
          if (present) {
            states[variant] = oldState is Map
                ? Map<String, dynamic>.from(oldState)
                : {'present': true, 'updatedAt': 0};
            statesChanged = true;
            if (!favorites.contains(variant)) {
              favorites.add(variant);
              favoritesChanged = true;
            }
          }
        }
      }
      if (progressChanged) _saveMap(_progressKey(category), progress);
      if (favoritesChanged) _saveList(_favoritesKey(category), favorites);
      if (statesChanged) _saveMap(stateKey, states);
    }
  }

  String _progressKey(TicketCategory c) =>
      _keyFor(c, _keyProgressAb, _keyProgressCd);

  String _ticketProgressKey(TicketCategory c) =>
      _keyFor(c, _keyTicketProgressAb, _keyTicketProgressCd);

  String _favoritesKey(TicketCategory c) =>
      _keyFor(c, _keyFavoritesAb, _keyFavoritesCd);

  String _examResultsKey(TicketCategory c) =>
      _keyFor(c, _keyExamResultsAb, _keyExamResultsCd);

  Map<String, dynamic> _loadMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(json.decode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  void _saveMap(String key, Map<String, dynamic> data) {
    _prefs.setString(key, json.encode(data));
  }

  List<String> _loadList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      return List<String>.from(json.decode(raw) as List);
    } catch (_) {
      return [];
    }
  }

  void _saveList(String key, List<String> data) {
    _prefs.setString(key, json.encode(data));
  }

  Future<bool> isQuestionAnswered(
    String questionId,
    TicketCategory category,
  ) async {
    final progress = _loadMap(_progressKey(category));
    return progress.containsKey(questionId);
  }

  Future<Map<String, dynamic>?> getQuestionProgress(
    String questionId,
    TicketCategory category,
  ) async {
    final progress = _loadMap(_progressKey(category));
    return progress[questionId] as Map<String, dynamic>?;
  }

  Future<Map<String, dynamic>> getAllQuestionProgress(
    TicketCategory category,
  ) async {
    return _loadMap(_progressKey(category));
  }

  String get answerHistoryOwner =>
      _owner ?? AuthService.instance.currentUser?.id ?? '';

  String _dailyAnswersKey(TicketCategory category, String owner) =>
      owner.isEmpty
      ? ProfilePreferences.guestDayKey(category, _prefs.dailySlot)
      : 'daily_answers_v1:${category.name}:${Uri.encodeComponent(owner)}';

  /// Reserve both guest stores synchronously, before an account switch or
  /// any outgoing snapshot. Both transfers are idempotent across a restart.
  Future<void> claimGuestAnswers(String owner) async {
    if (owner.isEmpty ||
        owner != answerHistoryOwner ||
        !AuthService.instance.hasServerSession) {
      return;
    }
    _migrateLegacyIfNeeded();
    _migrateQuestionIdentities();
    final pendingActivity = _activityWrites;
    await ProfilePreferences.claim(
      _raw,
      owner,
      pendingActivity: _pendingGuestActivities > 0,
      merge: (to, guests, dailySlots) async {
        await pendingActivity;
        final account = _view(to, owner);
        account._copyGuestDays(owner, dailySlots);
        for (final from in guests) {
          final guest = _view(from, '');
          final snapshot = guest.exportProgressSnapshot();
          // A guest reset must never erase the account's previous learning.
          final reset = to.getInt(_keyResetAt) ?? 0;
          snapshot['resetAt'] = reset;
          snapshot['dailyAnswers'] = account._dailySnapshot(owner);
          for (final category in TicketCategory.values) {
            final suffix = category.label;
            account._includeEarlierAttempts(
              category,
              snapshot['questionProgress$suffix'] as Map,
            );
            (snapshot['favoriteStates$suffix'] as Map).removeWhere(
              (_, value) => value is! Map || value['present'] != true,
            );
          }
          await account._importSnapshot(snapshot, transfer: true);
          await account._adoptLocalState(guest);
        }
        if (answerHistoryOwner == owner) profileChanged();
      },
    );
  }

  // A new guest result may replace an older account answer. Keep earlier
  // attempts without adding them a second time if this copy is retried.
  void _includeEarlierAttempts(TicketCategory category, Map incoming) {
    final existing = _loadMap(_progressKey(category));
    int stamp(Object? value) => value is int
        ? value
        : value is String
        ? DateTime.tryParse(value)?.millisecondsSinceEpoch ?? 0
        : 0;
    for (final entry in incoming.entries) {
      final before = existing[entry.key];
      final after = entry.value;
      if (before is! Map ||
          after is! Map ||
          stamp(after['answeredAt']) <= stamp(before['answeredAt'])) {
        continue;
      }
      for (final key in ['attemptsCount', 'correctAttempts', 'wrongAttempts']) {
        if (before[key] is int && after[key] is int) {
          after[key] = (after[key] as int) + (before[key] as int);
        }
      }
    }
  }

  Future<void> _adoptLocalState(ProgressDataSource guest) async {
    final source = guest._prefs;
    final target = _prefs;
    final reset = target.getInt(_keyResetAt) ?? 0;
    final session = guest._loadMap(_keyUnfinishedSession);
    final existing = _loadMap(_keyUnfinishedSession);
    final saved = (session['savedAt'] as int?) ?? 0;
    if (saved > reset && saved > ((existing['savedAt'] as int?) ?? 0)) {
      await target.setString(_keyUnfinishedSession, jsonEncode(session));
    }
    for (final category in TicketCategory.values) {
      final key = _marathonKey(category);
      final marathon = guest.loadMarathon(category);
      if (marathon != null &&
          (loadMarathon(category)?.answers.length ?? -1) <
              marathon.answers.length) {
        await target.setString(key, jsonEncode(marathon.toJson()));
      }
      final awards = 'achievement_awards_v1/${category.name}';
      final shown = _loadMap(awards);
      for (final entry in guest._loadMap(awards).entries) {
        if (entry.value is int && (shown[entry.key] ?? -1) < entry.value) {
          shown[entry.key] = entry.value;
        }
      }
      if (shown.isNotEmpty) await target.setString(awards, jsonEncode(shown));
    }
    if (source.getBool(_keyStreakCelebrationPending) == true &&
        source.getString(_keyStreakLastActive) ==
            target.getString(_keyStreakLastActive)) {
      await target.setBool(_keyStreakCelebrationPending, true);
    }
  }

  void _copyGuestDays(String owner, List<String> slots) {
    if (slots.isEmpty) return;
    final now = DateTime.now();
    for (final category in TicketCategory.values) {
      var days = _readDailyAnswers(category, owner, now);
      for (final slot in slots) {
        final key = ProfilePreferences.guestDayKey(category, slot);
        if (_prefs.get(key) is! String) continue;
        days = mergeAnswerDays(
          days,
          _loadMap(key),
          reset: _dailyReset(owner),
          now: now,
          migrateLocal: true,
        );
      }
      if (days.isNotEmpty) {
        _prefs.setString(_dailyAnswersKey(category, owner), jsonEncode(days));
      }
    }
  }

  String _dailyResetKey(String owner) =>
      'daily_answers_reset:${Uri.encodeComponent(owner)}';

  int _dailyReset(String owner) => _prefs.getInt(_dailyResetKey(owner)) ?? 0;

  final _writers = <String, String>{};

  AnswerDays _readDailyAnswers(
    TicketCategory category,
    String owner,
    DateTime now,
  ) {
    final key = _dailyAnswersKey(category, owner);
    if (_prefs.get(key) is! String) return {};
    return mergeAnswerDays(
      _loadMap(key),
      null,
      reset: _dailyReset(owner),
      now: now,
      migrateLocal: true,
    );
  }

  Map<DateTime, int> dailyAnswerCounts(TicketCategory category) {
    final now = DateTime.now();
    return dailyTotals(
      _readDailyAnswers(category, answerHistoryOwner, now),
      Streak.day(now),
    );
  }

  Map<String, dynamic> _dailySnapshot(String owner) {
    final now = DateTime.now();
    return {
      'resetAt': _dailyReset(owner),
      for (final category in TicketCategory.values)
        category.name: _readDailyAnswers(category, owner, now),
    };
  }

  // The SharedPreferences cache changes synchronously. Do this before taking
  // the outbox snapshot, including when several attempts happen in one frame.
  Future<void> _recordDailyAnswer(
    TicketCategory category,
    String owner,
    DateTime answeredAt,
    int stamp,
  ) async {
    try {
      final now = DateTime.now();
      final day = Streak.day(answeredAt.toLocal());
      final age = Streak.dayDistance(day, Streak.day(now));
      if (age < 0 || age >= dailyHistoryLength || stamp <= _dailyReset(owner)) {
        return;
      }
      final key = _dailyAnswersKey(category, owner);
      final days = _readDailyAnswers(category, owner, now);
      final counters = days.putIfAbsent(answerDate(day), () => {});
      final writer = _writers.putIfAbsent(key, newAnswerWriter);
      final current = counters[writer];
      // An older answer delivered out of order gets its own contribution.
      if (current != null && current['firstAt']! > stamp) {
        counters[newAnswerWriter()] = {'count': 1, 'firstAt': stamp};
      } else {
        counters[writer] = {
          'count': (current?['count'] ?? 0) + 1,
          'firstAt': current?['firstAt'] ?? stamp,
        };
      }
      await _prefs.setString(key, jsonEncode(days));
    } catch (error) {
      debugPrint('Daily answer count unavailable: ${error.runtimeType}');
    }
  }

  Future<void> _clearDailyAnswers(int reset) async {
    final owner = answerHistoryOwner;
    await Future.wait([
      _prefs.setInt(_dailyResetKey(owner), reset),
      for (final category in TicketCategory.values)
        _prefs.remove(_dailyAnswersKey(category, owner)),
    ]);
  }

  void _importDailyAnswers(String owner, Map<String, dynamic> history) {
    final reset = history['resetAt'] as int;
    if (reset > _dailyReset(owner)) _prefs.setInt(_dailyResetKey(owner), reset);
    for (final category in TicketCategory.values) {
      final key = _dailyAnswersKey(category, owner);
      final counts = history[category.name] as AnswerDays;
      if (counts.isEmpty) {
        if (_prefs.containsKey(key)) _prefs.remove(key);
      } else {
        final raw = jsonEncode(counts);
        if (_prefs.get(key) != raw) _prefs.setString(key, raw);
      }
    }
  }

  Future<void> saveAnswer({
    required String questionId,
    required bool isCorrect,
    required int selectedAnswerIndex,
    required TicketCategory category,
    QuestionAnswerSource source = QuestionAnswerSource.training,
    DateTime? answeredAt,
  }) async {
    final key = _progressKey(category);
    final progress = _loadMap(key);
    final previous = progress[questionId] is Map<String, dynamic>
        ? progress[questionId] as Map<String, dynamic>
        : <String, dynamic>{};

    // An older answer must never undo a newer correction or a progress reset.
    final answerTime = answeredAt?.millisecondsSinceEpoch;
    if (answerTime != null) {
      final previousStamp = previous['answeredAt'];
      final previousTime = previousStamp is String
          ? DateTime.tryParse(previousStamp)?.millisecondsSinceEpoch ?? 0
          : previousStamp is int
          ? previousStamp
          : 0;
      if (answerTime <= previousTime ||
          answerTime <= (_prefs.getInt(_keyResetAt) ?? 0)) {
        return;
      }
    }

    final attemptsCount = previous['attemptsCount'] as int? ?? 0;
    final correctAttempts = previous['correctAttempts'] as int? ?? 0;
    final wrongAttempts = previous['wrongAttempts'] as int? ?? 0;

    final answerDate = answeredAt ?? DateTime.now();
    final stamp = answerTime ?? _nextMutationTime();
    progress[questionId] = {
      'isCorrect': isCorrect,
      'selectedAnswerIndex': selectedAnswerIndex,
      'source': source.name,
      'answeredAt': DateTime.fromMillisecondsSinceEpoch(
        stamp,
      ).toIso8601String(),
      'attemptsCount': attemptsCount + 1,
      'correctAttempts': correctAttempts + (isCorrect ? 1 : 0),
      'wrongAttempts': wrongAttempts + (isCorrect ? 0 : 1),
    };
    _saveMap(key, progress);
    _markStreakActivityToday();
    final recorded = _recordDailyAnswer(
      category,
      answerHistoryOwner,
      answerDate,
      stamp,
    );
    ProgressSyncService.instance.scheduleSync();
    await recorded;
  }

  Future<void> saveTicketProgress({
    required int ticketNumber,
    required int correctAnswers,
    required int totalAnswered,
    required TicketCategory category,
  }) async {
    final tkey = _ticketProgressKey(category);
    final ticketProgress = _loadMap(tkey);
    ticketProgress[ticketNumber.toString()] = {
      'correctAnswers': correctAnswers,
      'totalAnswered': totalAnswered,
      'answeredAt': DateTime.fromMillisecondsSinceEpoch(
        _nextMutationTime(),
      ).toIso8601String(),
    };
    _saveMap(tkey, ticketProgress);
    ProgressSyncService.instance.scheduleSync();
  }

  Future<int?> getTicketCorrectAnswers(
    int ticketNumber,
    TicketCategory category,
  ) async {
    final ticketProgress = _loadMap(_ticketProgressKey(category));
    final data = ticketProgress[ticketNumber.toString()];
    if (data is Map) return data['correctAnswers'] as int?;
    return null;
  }

  Future<Map<int, int>> getAllTicketProgress(TicketCategory category) async {
    final ticketProgress = _loadMap(_ticketProgressKey(category));
    final Map<int, int> result = {};
    ticketProgress.forEach((key, value) {
      if (value is Map) {
        result[int.tryParse(key) ?? 0] = value['correctAnswers'] as int? ?? 0;
      }
    });
    return result;
  }

  Future<bool> isFavorite(String questionId, TicketCategory category) async {
    final favs = _loadList(_favoritesKey(category));
    return favs.contains(questionId);
  }

  Future<void> toggleFavorite(
    String questionId,
    TicketCategory category,
  ) async {
    final fkey = _favoritesKey(category);
    final favs = _loadList(fkey);
    if (favs.contains(questionId)) {
      favs.remove(questionId);
    } else {
      favs.add(questionId);
    }
    _saveList(fkey, favs);
    final stateKey = _keyFor(
      category,
      _keyFavoriteStatesAb,
      _keyFavoriteStatesCd,
    );
    final states = _loadMap(stateKey);
    states[questionId] = {
      'present': favs.contains(questionId),
      'updatedAt': _nextMutationTime(),
    };
    _saveMap(stateKey, states);
    ProgressSyncService.instance.scheduleSync();
  }

  Future<List<String>> getFavoriteQuestionIds(TicketCategory category) async {
    return _loadList(_favoritesKey(category));
  }

  Future<AppSettings> loadAppSettings() async {
    final settings = _loadMap(_keySettings);
    return AppSettings.fromJson(settings);
  }

  Future<void> saveAppSettings(AppSettings settings) async {
    if (!await _prefs.setString(_keySettings, json.encode(settings.toJson()))) {
      throw StateError('Failed to save app settings');
    }
    unawaited(refreshHomeWidget());
    ProgressSyncService.instance.scheduleSync();
  }

  // A reset followed by a guest answer in the same millisecond must keep
  // their real order even when the answer is later claimed by the account.
  static const _deviceClock = 'progress_device_clock_v1';
  int _nextMutationTime() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final previous = [
      _raw.getInt(_deviceClock) ?? 0,
      _prefs.getInt('progress_mutation_clock') ?? 0,
      _prefs.getInt(_keyResetAt) ?? 0,
    ].reduce((a, b) => a > b ? a : b);
    final next = now > previous ? now : previous + 1;
    _raw.setInt(_deviceClock, next);
    _prefs.setInt('progress_mutation_clock', next);
    return next;
  }

  Future<void> resetAllProgress() async {
    final captured = _captured;
    await _activityWrites;
    await captured._reset();
    profileChanged();
    ProgressSyncService.instance.scheduleSync();
  }

  Future<void> _reset() async {
    final reset = _nextMutationTime();
    await Future.wait([
      _prefs.setInt(_keyResetAt, reset),
      _clearDailyAnswers(reset),
    ]);
    for (final c in TicketCategory.values) {
      for (final key in [
        _keyFor(c, _keyFavoriteStatesAb, _keyFavoriteStatesCd),
        _progressKey(c),
        _ticketProgressKey(c),
        _favoritesKey(c),
        _examResultsKey(c),
      ]) {
        await _prefs.remove(key);
      }
    }
    await _prefs.remove(_legacyProgress);
    await _prefs.remove(_legacyTicketProgress);
    await _prefs.remove(_legacyFavorites);
    await _prefs.remove(_legacyExamResults);
    // Незаконченная тренировка тоже часть прогресса: после сброса
    // возвращать человека в старую сессию было бы странно.
    await _prefs.remove(_keyUnfinishedSession);
    for (final category in TicketCategory.values) {
      await _prefs.remove(_marathonKey(category));
    }
    // Стрик — часть прогресса, чистим вместе со всем.
    await _prefs.remove(_keyStreakCurrent);
    await _prefs.remove(_keyStreakLongest);
    await _prefs.remove(_keyStreakLastActive);
    await _prefs.remove(_keyStreakStartDate);
    await _prefs.remove(_keyStreakActiveDays);
    await _prefs.remove(_keyStreakCelebrationPending);
    await _prefs.remove(_keyAchievementStats);
  }

  // --- Стрик: служебные методы ---

  /// Привести дату к началу календарного дня (локальное время устройства).
  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Сериализация даты в формат `yyyy-MM-dd` (стабильный, парсится DateTime.parse).
  String _isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Записать активность за сегодня. Вызывается из [saveAnswer].
  ///
  /// Логика:
  /// - Если последняя активность была сегодня — ничего не делаем.
  /// - Если вчера — увеличиваем серию на 1.
  /// - Иначе — серия начинается заново (1).
  /// - Обновляем longest, сегодняшний день добавляем в список активных,
  ///   ставим флаг pendingCelebration, чтобы UI смог показать поздравление.
  void _markStreakActivityToday() => unawaited(recordActivity());

  Future<void> _activityWrites = Future<void>.value();
  int _pendingGuestActivities = 0;

  /// Any successfully started learning activity counts, even before an
  /// answer. The receipt is consumed only by a completed activity's queue.
  Future<void> recordActivity({DateTime? date}) {
    // Capture the lesson's day before queuing, including across midnight.
    final now = date ?? DateTime.now();
    final target = _captured;
    final guest = target.answerHistoryOwner.isEmpty;
    if (guest) _pendingGuestActivities++;
    final write = _activityWrites.then((_) async {
      if (await target._recordActivity(now) &&
          target.answerHistoryOwner == answerHistoryOwner) {
        unawaited(refreshHomeWidget());
        ProgressSyncService.instance.scheduleSync();
      }
    });
    // A failed write must not prevent the next lesson from being recorded.
    _activityWrites = write
        .whenComplete(() {
          if (guest) _pendingGuestActivities--;
        })
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }

  Future<bool> _recordActivity(DateTime now) async {
    final today = _dateOnly(now);
    final lastIso = _prefs.getString(_keyStreakLastActive);
    final last = lastIso != null ? DateTime.tryParse(lastIso) : null;
    final lastDay = last != null ? _dateOnly(last) : null;
    await _recordActivityAchievements(now, today, lastDay);

    if (lastDay != null && !today.isAfter(lastDay)) {
      // День уже зачтён — стрик и так растёт корректно.
      return false;
    }

    final yesterday = Streak.shiftDay(today, -1);
    final stored = _prefs.getInt(_keyStreakCurrent) ?? 0;
    final isConsecutive =
        lastDay != null && lastDay.isAtSameMomentAs(yesterday);
    final nextCurrent = isConsecutive ? stored + 1 : 1;

    final storedLongest = _prefs.getInt(_keyStreakLongest) ?? 0;
    final nextLongest = nextCurrent > storedLongest
        ? nextCurrent
        : storedLongest;

    // Дата старта серии. Не трогаем, если серия продолжается; перезаписываем
    // на сегодня, если серия начинается заново (новая или после перерыва).
    if (!isConsecutive) {
      _prefs.setString(_keyStreakStartDate, _isoDate(today));
    }

    // Поддерживаем компактный список активных дней (до года для календаря).
    final activeRaw = _prefs.getStringList(_keyStreakActiveDays) ?? <String>[];
    final activeSet = activeRaw.toSet()..add(_isoDate(today));
    final activeSorted = activeSet.toList()..sort();
    if (activeSorted.length > _maxStoredActiveDays) {
      activeSorted.removeRange(0, activeSorted.length - _maxStoredActiveDays);
    }

    await Future.wait([
      _prefs.setInt(_keyStreakCurrent, nextCurrent),
      _prefs.setInt(_keyStreakLongest, nextLongest),
      _prefs.setString(_keyStreakLastActive, _isoDate(today)),
      _prefs.setStringList(_keyStreakActiveDays, activeSorted),
      _prefs.setBool(_keyStreakCelebrationPending, true),
    ]);
    return true;
  }

  /// Счётчики ачивок «Ранняя пташка», «Ночной водитель» и «Возвращение».
  /// Время суток засчитывается раз в день и даже если день уже зачтён в
  /// серию: вечернее занятие после утреннего тоже считается.
  Future<void> _recordActivityAchievements(
    DateTime now,
    DateTime today,
    DateTime? lastDay,
  ) async {
    final stats = getAchievementStats();
    final day = _isoDate(today);
    var next = stats;
    if (AchievementStats.isEarly(now) && stats.earlyLast != day) {
      next = next.copyWith(earlyDays: next.earlyDays + 1, earlyLast: day);
    }
    if (AchievementStats.isNight(now) && stats.nightLast != day) {
      next = next.copyWith(nightDays: next.nightDays + 1, nightLast: day);
    }
    if (lastDay != null &&
        Streak.dayDistance(lastDay, today) >=
            AchievementStats.comebackGapDays) {
      next = next.copyWith(comebacks: next.comebacks + 1);
    }
    if (!identical(next, stats)) await _saveAchievementStats(next);
  }

  AchievementStats getAchievementStats() =>
      AchievementStats.fromJson(_loadMap(_keyAchievementStats));

  Future<void> _saveAchievementStats(AchievementStats stats) async {
    await _prefs.setString(_keyAchievementStats, json.encode(stats.toJson()));
    ProgressSyncService.instance.scheduleSync();
  }

  /// Знак открыт в справочнике — для ачивки «Знаток знаков».
  Future<void> recordSignViewed(String signNumber) async {
    final stats = getAchievementStats();
    if (signNumber.isEmpty || stats.signsViewed.contains(signNumber)) return;
    await _saveAchievementStats(
      stats.copyWith(signsViewed: {...stats.signsViewed, signNumber}),
    );
  }

  /// Прочитать текущее состояние серии.
  ///
  /// Логика возврата `current`:
  /// - Никогда не тренировался → 0
  /// - Последняя активность сегодня или вчера → сохранённое значение
  /// - Перерыв больше суток → 0 (серия прервана, но UI узнаёт об этом)
  ///
  /// Если счётчик разошёлся со списком дней (синхронизация с другим
  /// устройством), он исправляется по списку и сохраняется.
  Future<Streak> loadStreak({DateTime? now}) async {
    if (_fixed == null) return _captured.loadStreak(now: now);
    final storedCurrent = _prefs.getInt(_keyStreakCurrent) ?? 0;
    final storedLongest = _prefs.getInt(_keyStreakLongest) ?? 0;
    final lastIso = _prefs.getString(_keyStreakLastActive);
    final last = lastIso != null ? DateTime.tryParse(lastIso) : null;
    final lastDay = last != null ? _dateOnly(last) : null;
    final startIso = _prefs.getString(_keyStreakStartDate);
    final start = startIso != null ? DateTime.tryParse(startIso) : null;
    final startDay = start != null ? _dateOnly(start) : null;

    final today = _dateOnly(now ?? DateTime.now());
    int actualCurrent = storedCurrent;
    DateTime? effectiveStart = startDay;
    if (lastDay == null) {
      actualCurrent = 0;
      effectiveStart = null;
    } else {
      final diff = Streak.dayDistance(lastDay, today);
      if (diff > 1) {
        // Серия прервана — стартовая дата уже не актуальна.
        actualCurrent = 0;
        effectiveStart = null;
      }
    }

    final activeRaw = _prefs.getStringList(_keyStreakActiveDays) ?? <String>[];
    final activeDays = activeRaw
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .map(_dateOnly)
        .toSet();

    // Источник правды — сами дни с занятиями. Счётчик и дата последней
    // активности приходят ещё и с сервера (с другого устройства), и раньше
    // могли разойтись со списком дней: «11 дней подряд» при пустой пятнице.
    // Серия — это непрерывный ряд дней, кончающийся последним активным.
    // Список хранит историю до года (в старых версиях — 30 дней): ряд длиннее
    // упирается в его край, тогда верим сохранённому числу.
    if (actualCurrent > 0 && lastDay != null && activeDays.contains(lastDay)) {
      var run = 0;
      var d = lastDay;
      while (activeDays.contains(d)) {
        run++;
        d = Streak.shiftDay(d, -1);
      }
      final oldest = activeDays.reduce((a, b) => a.isBefore(b) ? a : b);
      final reachesWindowEdge =
          !d.isAfter(Streak.shiftDay(oldest, -1)) &&
          activeDays.length >= _minConsistencyWindowDays;
      if (run > actualCurrent || (!reachesWindowEdge && run != actualCurrent)) {
        actualCurrent = run;
        effectiveStart = Streak.shiftDay(lastDay, 1 - run);
        await _prefs.setInt(_keyStreakCurrent, run);
        await _prefs.setString(_keyStreakStartDate, _isoDate(effectiveStart));
      }
    }

    if (actualCurrent > storedLongest) {
      await _prefs.setInt(_keyStreakLongest, actualCurrent);
    }
    return Streak(
      current: actualCurrent,
      longest: storedLongest < actualCurrent ? actualCurrent : storedLongest,
      lastActiveDate: lastDay,
      startDate: effectiveStart,
      activeDays: activeDays,
    );
  }

  /// Проверить и сбросить флаг «нужно показать поздравление».
  /// Возвращает `true`, если флаг был выставлен (и теперь снят).
  // --- Незаконченная тренировка ------------------------------------------
  // Хранятся не сами вопросы, а их id: список восстанавливается из базы при
  // возврате. Так запись остаётся крошечной, а если вопрос из базы исчез
  // (пересобрали контент) — он просто выпадет из восстановленного набора,
  // вместо того чтобы тянуть за собой устаревшую копию текста.

  /// Запоминает, где человек остановился. Вызывается по ходу тренировки,
  /// поэтому пишем без await-цепочек на каждый ответ.
  Future<void> saveUnfinishedSession({
    String? usageFeature,
    required String title,
    required List<String> questionIds,
    required int index,
    required TicketCategory category,
  }) async {
    await _prefs.setString(
      _keyUnfinishedSession,
      jsonEncode({
        'title': title,
        'questionIds': questionIds,
        'usageFeature': ?usageFeature,
        'index': index,
        'category': category.name,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  /// Запоминает прерванный экзамен целиком: кроме набора вопросов нужны
  /// ответы, остаток времени и состояние доп. фазы — без них возврат
  /// означал бы новый экзамен, а не продолжение прежнего.
  ///
  /// Остаток времени сохраняется намеренно: продолжить с полным таймером
  /// значило бы дать способ обнулять время выходом на главный экран.
  Future<void> saveUnfinishedExam({
    required List<String> questionIds,
    required List<int?> answers,
    required int index,
    required int remainingSeconds,
    required int totalSeconds,
    required bool additionalPhase,
    required int additionalQuestionsCount,
    required int initialWrongCount,
    List<int>? examGroups,
    required TicketCategory category,
  }) async {
    await _prefs.setString(
      _keyUnfinishedSession,
      jsonEncode({
        'kind': 'exam',
        'questionIds': questionIds,
        'answers': answers,
        'index': index,
        'remainingSeconds': remainingSeconds,
        'totalSeconds': totalSeconds,
        'additionalPhase': additionalPhase,
        'additionalQuestionsCount': additionalQuestionsCount,
        'initialWrongCount': initialWrongCount,
        'examGroups': ?examGroups,
        'category': category.name,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  /// Возвращает сохранённую сессию или null, если её нет либо она относится
  /// к другой категории билетов (человек переключил B ↔ C1 — набор
  /// вопросов там другой, возвращать в него бессмысленно).
  Map<String, dynamic>? loadUnfinishedSession(TicketCategory category) {
    final raw = _prefs.getString(_keyUnfinishedSession);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['category'] != category.name) return null;
      final ids = (map['questionIds'] as List?)?.cast<String>() ?? const [];
      if (ids.isEmpty) return null;
      return map;
    } catch (_) {
      // Битая запись — молча забываем, это всего лишь удобство.
      return null;
    }
  }

  Future<void> clearUnfinishedSession() async {
    await _prefs.remove(_keyUnfinishedSession);
  }

  MarathonProgress? loadMarathon(TicketCategory category) {
    final raw = _prefs.getString(_marathonKey(category));
    if (raw == null) return null;
    try {
      return MarathonProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveMarathon(
    TicketCategory category,
    MarathonProgress progress,
  ) async {
    if (_fixed == null) return _captured.saveMarathon(category, progress);
    final saved = await _prefs.setString(
      _marathonKey(category),
      jsonEncode(progress.toJson()),
    );
    if (!saved) throw StateError('Could not save marathon');
    final stats = getAchievementStats();
    if (progress.answers.length > stats.marathonBest) {
      await _saveAchievementStats(
        stats.copyWith(marathonBest: progress.answers.length),
      );
    }
  }

  Future<bool> consumePendingStreakCelebration() async {
    final pending = _prefs.getBool(_keyStreakCelebrationPending) ?? false;
    if (pending) {
      await _prefs.setBool(_keyStreakCelebrationPending, false);
    }
    return pending;
  }

  Future<Streak?> pendingStreakCelebration() async {
    if (!(_prefs.getBool(_keyStreakCelebrationPending) ?? false)) return null;
    final streak = await loadStreak();
    return streak.current > 0 ? streak : null;
  }

  Future<void> acknowledgeStreakCelebration(DateTime day) async {
    if (_prefs.getString(_keyStreakLastActive) == _isoDate(day)) {
      await _prefs.setBool(_keyStreakCelebrationPending, false);
    }
  }

  Future<void> saveExamResult({
    required int ticketNumber,
    required int correctAnswers,
    required int wrongAnswers,
    required bool passed,
    required TicketCategory category,
  }) async {
    final ekey = _examResultsKey(category);
    final results = _loadList(ekey);
    results.add(
      json.encode({
        'ticketNumber': ticketNumber,
        'correctAnswers': correctAnswers,
        'wrongAnswers': wrongAnswers,
        'passed': passed,
        'completedAt': DateTime.fromMillisecondsSinceEpoch(
          _nextMutationTime(),
        ).toIso8601String(),
      }),
    );
    _saveList(ekey, results);
    ProgressSyncService.instance.scheduleSync();
  }

  Future<List<Map<String, dynamic>>> getExamResults(
    TicketCategory category,
  ) async {
    final ekey = _examResultsKey(category);
    final List<dynamic> rawList;
    try {
      final raw = _prefs.get(ekey);
      if (raw is List) {
        rawList = raw;
      } else if (raw is String) {
        final decoded = json.decode(raw);
        if (decoded is List) {
          rawList = decoded;
        } else {
          return [];
        }
      } else {
        return [];
      }
    } catch (_) {
      return [];
    }

    final List<Map<String, dynamic>> results = [];
    for (final item in rawList) {
      try {
        if (item is Map) {
          results.add(Map<String, dynamic>.from(item));
        } else if (item is String) {
          final decoded = json.decode(item);
          if (decoded is Map) {
            results.add(Map<String, dynamic>.from(decoded));
          }
        }
      } catch (_) {
        // Пропускаем битые записи
      }
    }
    return results;
  }

  /// Экспорт полного слепка прогресса пользователя для облачной синхронизации.
  Map<String, dynamic> exportProgressSnapshot() {
    return {
      'achievementStats': getAchievementStats().toJson(),
      'resetAt': _prefs.getInt(_keyResetAt) ?? 0,
      'dailyAnswers': _dailySnapshot(answerHistoryOwner),
      for (final c in TicketCategory.values) ...{
        'favoriteStates${c.label}': _loadMap(
          _keyFor(c, _keyFavoriteStatesAb, _keyFavoriteStatesCd),
        ),
        'questionProgress${c.label}': _loadMap(_progressKey(c)),
        'ticketProgress${c.label}': _loadMap(_ticketProgressKey(c)),
        'favorites${c.label}': _loadList(_favoritesKey(c)),
        'examResults${c.label}': _loadList(_examResultsKey(c)),
      },
      'streak': {
        'current': _prefs.getInt(_keyStreakCurrent) ?? 0,
        'longest': _prefs.getInt(_keyStreakLongest) ?? 0,
        'lastActiveDate': _prefs.getString(_keyStreakLastActive),
        'startDate': _prefs.getString(_keyStreakStartDate),
        'activeDays': _prefs.getStringList(_keyStreakActiveDays) ?? <String>[],
      },
      'settings': _loadMap(_keySettings),
    };
  }

  /// Импорт и сохранение слепка прогресса из облака.
  Future<void> importProgressSnapshot(
    Map<String, dynamic> data, {
    bool Function()? stillCurrent,
  }) async {
    final captured = _captured;
    bool current() =>
        captured.answerHistoryOwner == answerHistoryOwner &&
        (stillCurrent?.call() ?? true);
    if (data.isEmpty || !current()) return;
    await captured._importSnapshot(data, stillCurrent: current);
    if (current()) profileChanged();
  }

  Future<void> _importSnapshot(
    Map<String, dynamic> data, {
    bool Function()? stillCurrent,
    bool transfer = false,
  }) async {
    final owner = answerHistoryOwner;
    bool current() => stillCurrent?.call() ?? true;
    if (data.isEmpty || !current()) return;
    final previousReset = _prefs.getInt(_keyResetAt) ?? 0;
    data = mergeProgressSnapshots(exportProgressSnapshot(), data);
    final reset = data['resetAt'] as int;
    var clock = (_prefs.getInt('progress_mutation_clock') ?? 0);
    if (reset > clock) clock = reset;
    for (final suffix in TicketCategory.values.map((c) => c.label)) {
      for (final entry in (data['favoriteStates$suffix'] as Map).values) {
        final stamp = (entry['updatedAt'] as num?)?.toInt() ?? 0;
        if (stamp > clock) clock = stamp;
      }
    }
    _prefs.setInt('progress_mutation_clock', clock);
    if (clock > (_raw.getInt(_deviceClock) ?? 0)) {
      _raw.setInt(_deviceClock, clock);
    }

    if (reset > previousReset) {
      _prefs.setInt(_keyResetAt, reset);
      _prefs.remove(_keyUnfinishedSession);
      for (final category in TicketCategory.values) {
        await _prefs.remove(_marathonKey(category));
        if (!current()) return;
      }
      for (final key in [
        _keyStreakCurrent,
        _keyStreakLongest,
        _keyStreakLastActive,
        _keyStreakStartDate,
        _keyStreakActiveDays,
        _keyStreakCelebrationPending,
        _keyAchievementStats,
      ]) {
        _prefs.remove(key);
      }
    }
    if (!current()) return;
    data = mergeProgressSnapshots(exportProgressSnapshot(), data);
    if (!transfer) {
      _importDailyAnswers(owner, data['dailyAnswers'] as Map<String, dynamic>);
    }
    if (data['achievementStats'] is Map) {
      _saveMap(
        _keyAchievementStats,
        Map<String, dynamic>.from(data['achievementStats'] as Map),
      );
    }
    for (final c in TicketCategory.values) {
      final suffix = c.label;
      _saveMap(
        _keyFor(c, _keyFavoriteStatesAb, _keyFavoriteStatesCd),
        Map<String, dynamic>.from(data['favoriteStates$suffix'] as Map),
      );
      _saveMap(
        _progressKey(c),
        Map<String, dynamic>.from(data['questionProgress$suffix'] as Map),
      );
      _saveMap(
        _ticketProgressKey(c),
        Map<String, dynamic>.from(data['ticketProgress$suffix'] as Map),
      );
      _saveList(
        _favoritesKey(c),
        (data['favorites$suffix'] as List).cast<String>(),
      );
      _saveList(
        _examResultsKey(c),
        (data['examResults$suffix'] as List).cast<String>(),
      );
    }
    if (data['streak'] is Map) {
      final s = data['streak'] as Map;
      final cur = s['current'] as int? ?? 0;
      final lon = s['longest'] as int? ?? 0;
      final last = s['lastActiveDate'] as String?;
      final start = s['startDate'] as String?;
      final active = (s['activeDays'] as List?)?.cast<String>() ?? <String>[];

      if (cur > (_prefs.getInt(_keyStreakCurrent) ?? 0)) {
        await _prefs.setInt(_keyStreakCurrent, cur);
        if (!current()) return;
      }
      if (lon > (_prefs.getInt(_keyStreakLongest) ?? 0)) {
        await _prefs.setInt(_keyStreakLongest, lon);
        if (!current()) return;
      }
      // Дата с сервера принимается, только если она не старше своей:
      // иначе устройство «забывало» сегодняшний день.
      final localLast = _prefs.getString(_keyStreakLastActive);
      if (last != null &&
          last.isNotEmpty &&
          (localLast == null || last.compareTo(localLast) >= 0)) {
        await _prefs.setString(_keyStreakLastActive, last);
        if (!current()) return;
        if (start != null && start.isNotEmpty) {
          await _prefs.setString(_keyStreakStartDate, start);
          if (!current()) return;
        }
      }
      if (active.isNotEmpty) {
        final existingActive =
            _prefs.getStringList(_keyStreakActiveDays) ?? <String>[];
        final union = {...existingActive, ...active}.toList()..sort();
        if (union.length > _maxStoredActiveDays) {
          union.removeRange(0, union.length - _maxStoredActiveDays);
        }
        await _prefs.setStringList(_keyStreakActiveDays, union);
        if (!current()) return;
        // Joined activity from adjacent days can create a new personal best.
        await loadStreak();
        if (!current()) return;
      }
    }
    _migrateQuestionIdentities();
  }
}
