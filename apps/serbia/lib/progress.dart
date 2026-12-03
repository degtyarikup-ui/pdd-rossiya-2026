import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'progress_replica.dart';
part 'progress_account.dart';

class SerbiaProgressStore {
  SerbiaProgressStore(
    this._preferences, {
    DateTime Function()? now,
    String? writerId,
  }) : _now = now ?? DateTime.now,
       _installationId = writerId;

  static const _storageKey = 'serbia_progress_v1';

  final SharedPreferences _preferences;
  final DateTime Function() _now;
  Future<void> _pendingWrite = Future<void>.value();
  int _resetRevision = 0;
  String? _owner;
  String? _installationId;
  _AccountProgress? _account;
  void Function()? onDirty;
  int scopeRevision = 0;
  bool get hasPendingChanges => _account?.dirty == true;
  String? get accountId => _owner;

  int get resetRevision => _resetRevision;

  // Keep the daily allowance independent of resetting learning progress.
  static const freeFeedCards = 5;
  static const _feedAllowanceKey = 'serbia_feed_daily_cards';

  List<String> get _feedAllowance {
    final today = _calendarDay(_now()).toIso8601String();
    final saved = _preferences.getStringList(_feedAllowanceKey);
    return saved != null && saved.isNotEmpty && saved.first == today
        ? saved
        : [today];
  }

  bool canViewFeedCard(String id) {
    final saved = _feedAllowance;
    return saved.skip(1).contains(id) || saved.length <= freeFeedCards;
  }

  Future<void> markFeedCardViewed(String id) async {
    final saved = _feedAllowance;
    if (saved.skip(1).contains(id) || saved.length > freeFeedCards) return;
    if (!await _preferences.setStringList(_feedAllowanceKey, [...saved, id])) {
      throw StateError('Could not save the daily feed allowance.');
    }
  }

  Future<SerbiaProgress> load() => _enqueue(_read);

  Future<void> recordAnswer(
    String questionId, {
    required bool correct,
    required Iterable<int> selectedAnswers,
    String? numericAnswer,
    DateTime? at,
    SerbiaSession? session,
  }) {
    final answer = SerbiaCompletedAnswer(
      correct: correct,
      selectedAnswers: selectedAnswers,
      numericAnswer: numericAnswer,
    );
    return _update((state) {
      final date = at ?? _now();
      return state._copyWith(
        questions: _recordAnswers(state.questions, {questionId: answer}, date),
        streak: state.streak._record(date, _now()),
        session: session,
      );
    });
  }

  Future<void> toggleFavorite(String questionId) => _update((state) {
    final favorites = Set<String>.of(state.favorites);
    if (!favorites.remove(questionId)) favorites.add(questionId);
    return state._copyWith(favorites: favorites);
  });

  Future<void> recordExam(
    SerbiaExamResult result, {
    bool clearSession = false,
  }) => _update((state) {
    if (_hasCompleted(state, result)) return state;
    return state._copyWith(
      exams: [...state.exams, result],
      clearSession: clearSession,
    );
  });

  Future<void> completeExam(
    SerbiaExamResult result,
    Map<String, SerbiaCompletedAnswer> answers,
  ) {
    final completedAnswers = Map<String, SerbiaCompletedAnswer>.of(answers);
    return _update((state) {
      if (_hasCompleted(state, result)) return state;
      return state._copyWith(
        exams: [...state.exams, result],
        questions: _recordAnswers(
          state.questions,
          completedAnswers,
          result.completedAt,
        ),
        streak: completedAnswers.isEmpty
            ? state.streak
            : state.streak._record(result.completedAt, _now()),
        clearSession: state.session?.kind == 'exam',
      );
    });
  }

  Future<void> recordTicket(
    int ticketNumber, {
    required int correctAnswers,
    required int totalAnswered,
    bool clearSession = false,
  }) => _update((state) {
    return state._copyWith(
      ticketProgress: {
        ...state.ticketProgress,
        ticketNumber: SerbiaTicketProgress(
          correctAnswers: correctAnswers,
          totalAnswered: totalAnswered,
        ),
      },
      clearSession: clearSession,
    );
  });

  Future<void> saveSession(SerbiaSession? session) => _update(
    (state) => state._copyWith(session: session, clearSession: session == null),
  );

  Future<void> saveSettings(SerbiaSettings settings) =>
      _update((state) => state._copyWith(settings: settings));

  Future<void> recordGameScore(
    String game, {
    required int score,
    required int combo,
  }) => _update((state) {
    final previous = state.games[game] ?? const SerbiaGameProgress();
    if (score <= previous.bestScore && combo <= previous.bestCombo) {
      return state;
    }
    return state._copyWith(
      games: {
        ...state.games,
        game: SerbiaGameProgress(
          bestScore: score > previous.bestScore ? score : previous.bestScore,
          bestCombo: combo > previous.bestCombo ? combo : previous.bestCombo,
        ),
      },
    );
  });

  Future<void> saveFeed(String feedState, {required int resetRevision}) =>
      _update(
        (state) => resetRevision == _resetRevision
            ? state._copyWith(feedState: feedState)
            : state,
      );

  Future<void> resetProgress() {
    _resetRevision++;
    return _update(
      (state) => SerbiaProgress._(
        settings: state.settings,
        streak: SerbiaStreak._(observedAt: _now()),
      ),
      reset: true,
    );
  }

  Future<T> _enqueue<T>(Future<T> Function() work) {
    final next = _pendingWrite.then((_) => work());
    _pendingWrite = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return next;
  }

  Future<void> _update(
    SerbiaProgress Function(SerbiaProgress) change, {
    bool reset = false,
  }) {
    final generation = scopeRevision;
    return _enqueue(() async {
      if (generation != scopeRevision) return;
      final previous = await _read();
      final updated = change(previous);
      if (identical(updated, previous)) return;
      if (_owner == null) {
        await _write(updated);
      } else {
        await _saveChange(previous, updated, reset);
      }
    });
  }

  Future<SerbiaProgress> _read() async {
    final now = _now();
    if (_account != null) {
      return _account!.replica.materialize(
        now,
        _preferences.getBool(_remindersKey) ?? false,
      );
    }
    if (_preferences.containsKey(_storageKey)) {
      final guest = _object(_decode(_preferences.get(_storageKey)));
      if (guest.containsKey('_claim')) await _finishClaim(guest);
      final data = guest.containsKey('_claim') ? <String, Object?>{} : guest;
      final reminders = _preferences.getBool(_remindersKey);
      return SerbiaProgress._fromJson({
        ...data,
        if (reminders != null)
          'settings': {
            ..._object(data['settings']),
            'remindersEnabled': reminders,
          },
      }, now);
    }
    final legacy = _legacySnapshot();
    final state = SerbiaProgress._fromJson(legacy, now);
    if (legacy.isNotEmpty) await _write(state);
    return state;
  }

  Future<void> _write(SerbiaProgress state) async {
    try {
      if (_preferences.containsKey(_remindersKey) &&
          !await _preferences.setBool(
            _remindersKey,
            state.settings.remindersEnabled,
          )) {
        throw StateError('Could not save reminders.');
      }
      final saved = await _preferences.setString(
        _storageKey,
        jsonEncode(state._toJson()),
      );
      if (!saved) throw StateError('Could not save Serbia learning progress.');
    } catch (_) {
      // SharedPreferences updates its cache before the platform write.
      await _preferences.reload();
      rethrow;
    }
  }

  Map<String, Object?> _legacySnapshot() {
    Object? legacyValue(String key) {
      final abValue = _decode(_preferences.get('${key}_ab'));
      return abValue ?? _decode(_preferences.get(key));
    }

    final legacy = <String, Object?>{
      'questions': legacyValue('question_progress'),
      'tickets': legacyValue('ticket_progress'),
      'favorites': legacyValue('favorites'),
      'exams': legacyValue('exam_results'),
      'settings': _decode(_preferences.get('app_settings')),
    };
    final session = _object(_decode(_preferences.get('unfinished_session')));
    if (session['category'] == null || session['category'] == 'ab') {
      legacy['session'] = session.isEmpty ? null : session;
    }
    final streak = <String, Object?>{
      'current': _preferences.get('streak_current'),
      'longest': _preferences.get('streak_longest'),
      'lastActiveDate': _preferences.get('streak_last_active'),
      'startDate': _preferences.get('streak_start_date'),
      'activeDays': _preferences.get('streak_active_days'),
    }..removeWhere((_, value) => value == null);
    if (streak.isNotEmpty) legacy['streak'] = streak;
    return legacy..removeWhere((_, value) => value == null);
  }

  static bool _hasCompleted(SerbiaProgress state, SerbiaExamResult result) =>
      result.sessionId != null &&
      state.exams.any((entry) => entry.sessionId == result.sessionId);

  static Map<String, SerbiaQuestionProgress> _recordAnswers(
    Map<String, SerbiaQuestionProgress> previous,
    Map<String, SerbiaCompletedAnswer> answers,
    DateTime at,
  ) {
    return {
      ...previous,
      for (final entry in answers.entries)
        entry.key: SerbiaQuestionProgress._record(
          previous[entry.key],
          entry.value,
          at,
        ),
    };
  }
}

class SerbiaProgress {
  SerbiaProgress._({
    Map<String, SerbiaQuestionProgress> questions = const {},
    Map<int, SerbiaTicketProgress> ticketProgress = const {},
    Set<String> favorites = const {},
    List<SerbiaExamResult> exams = const [],
    Map<String, SerbiaGameProgress> games = const {},
    this.feedState,
    this.session,
    this.settings = const SerbiaSettings(),
    required this.streak,
  }) : questions = Map.unmodifiable(questions),
       ticketProgress = Map.unmodifiable(ticketProgress),
       favorites = Set.unmodifiable(favorites),
       exams = List.unmodifiable(exams),
       games = Map.unmodifiable(games);

  final Map<String, SerbiaQuestionProgress> questions;
  final Map<int, SerbiaTicketProgress> ticketProgress;
  final Set<String> favorites;
  final List<SerbiaExamResult> exams;
  final Map<String, SerbiaGameProgress> games;
  final String? feedState;
  final SerbiaSession? session;
  final SerbiaSettings settings;
  final SerbiaStreak streak;

  Set<String> get mistakes => {
    for (final question in questions.entries)
      if (!question.value.isCorrect) question.key,
  };

  factory SerbiaProgress._fromJson(Map<String, Object?> json, DateTime now) {
    final questions = <String, SerbiaQuestionProgress>{};
    for (final entry in _object(json['questions']).entries) {
      final answer = _object(entry.value);
      if (answer['isCorrect'] is bool) {
        questions[entry.key] = SerbiaQuestionProgress._fromJson(answer);
      }
    }
    final tickets = <int, SerbiaTicketProgress>{};
    for (final entry in _object(json['tickets']).entries) {
      final number = int.tryParse(entry.key);
      final progress = _object(entry.value);
      if (number != null && progress.isNotEmpty) {
        tickets[number] = SerbiaTicketProgress(
          correctAnswers: _count(progress['correctAnswers']),
          totalAnswered: _count(progress['totalAnswered']),
        );
      }
    }
    return SerbiaProgress._(
      questions: questions,
      ticketProgress: tickets,
      favorites: _list(json['favorites']).whereType<String>().toSet(),
      exams: _list(json['exams'])
          .map(_decode)
          .map(_object)
          .map(SerbiaExamResult._fromJson)
          .whereType<SerbiaExamResult>()
          .toList(),
      games: _object(json['games']).map(
        (id, value) =>
            MapEntry(id, SerbiaGameProgress._fromJson(_object(value))),
      ),
      feedState: _string(json['feed']),
      session: SerbiaSession._fromJson(_object(json['session'])),
      settings: SerbiaSettings._fromJson(_object(json['settings'])),
      streak: SerbiaStreak._fromJson(_object(json['streak']), now),
    );
  }

  SerbiaProgress _copyWith({
    Map<String, SerbiaQuestionProgress>? questions,
    Map<int, SerbiaTicketProgress>? ticketProgress,
    Set<String>? favorites,
    List<SerbiaExamResult>? exams,
    Map<String, SerbiaGameProgress>? games,
    String? feedState,
    SerbiaSession? session,
    bool clearSession = false,
    SerbiaSettings? settings,
    SerbiaStreak? streak,
  }) => SerbiaProgress._(
    questions: questions ?? this.questions,
    ticketProgress: ticketProgress ?? this.ticketProgress,
    favorites: favorites ?? this.favorites,
    exams: exams ?? this.exams,
    games: games ?? this.games,
    feedState: feedState ?? this.feedState,
    session: clearSession ? null : session ?? this.session,
    settings: settings ?? this.settings,
    streak: streak ?? this.streak,
  );

  Map<String, Object?> _toJson() => {
    'questions': {
      for (final entry in questions.entries) entry.key: entry.value._toJson(),
    },
    'tickets': {
      for (final entry in ticketProgress.entries)
        '${entry.key}': entry.value._toJson(),
    },
    'favorites': favorites.toList(),
    'exams': [for (final exam in exams) exam._toJson()],
    'games': {for (final game in games.entries) game.key: game.value._toJson()},
    if (feedState != null) 'feed': feedState,
    'session': session?._toJson(),
    'settings': settings._toJson(),
    'streak': streak._toJson(),
  };
}

class SerbiaGameProgress {
  const SerbiaGameProgress({this.bestScore = 0, this.bestCombo = 0});

  final int bestScore;
  final int bestCombo;

  factory SerbiaGameProgress._fromJson(Map<String, Object?> json) =>
      SerbiaGameProgress(
        bestScore: _count(json['bestScore']),
        bestCombo: _count(json['bestCombo']),
      );

  Map<String, Object?> _toJson() => {
    'bestScore': bestScore,
    'bestCombo': bestCombo,
  };
}

class SerbiaQuestionProgress {
  SerbiaQuestionProgress._({
    required this.isCorrect,
    required Iterable<int> selectedAnswers,
    this.numericAnswer,
    this.answeredAt,
    required this.attemptsCount,
    required this.correctAttempts,
    required this.wrongAttempts,
  }) : selectedAnswers = List.unmodifiable(selectedAnswers);

  final bool isCorrect;
  final List<int> selectedAnswers;
  final String? numericAnswer;
  final DateTime? answeredAt;
  final int attemptsCount;
  final int correctAttempts;
  final int wrongAttempts;

  factory SerbiaQuestionProgress._fromJson(Map<String, Object?> json) {
    final correct = json['isCorrect'] == true;
    return SerbiaQuestionProgress._(
      isCorrect: correct,
      selectedAnswers: _selection(
        json['selectedAnswers'] ?? json['selectedAnswerIndex'],
      ),
      numericAnswer: _string(json['numericAnswer']),
      answeredAt: _dateTime(json['answeredAt']),
      attemptsCount: _count(json['attemptsCount'], fallback: 1),
      correctAttempts: _count(
        json['correctAttempts'],
        fallback: correct ? 1 : 0,
      ),
      wrongAttempts: _count(json['wrongAttempts'], fallback: correct ? 0 : 1),
    );
  }

  factory SerbiaQuestionProgress._record(
    SerbiaQuestionProgress? previous,
    SerbiaCompletedAnswer answer,
    DateTime at,
  ) => SerbiaQuestionProgress._(
    isCorrect: answer.correct,
    selectedAnswers: answer.selectedAnswers,
    numericAnswer: answer.numericAnswer,
    answeredAt: at,
    attemptsCount: (previous?.attemptsCount ?? 0) + 1,
    correctAttempts:
        (previous?.correctAttempts ?? 0) + (answer.correct ? 1 : 0),
    wrongAttempts: (previous?.wrongAttempts ?? 0) + (answer.correct ? 0 : 1),
  );

  Map<String, Object?> _toJson() => {
    'isCorrect': isCorrect,
    'selectedAnswers': selectedAnswers,
    'numericAnswer': numericAnswer,
    'answeredAt': answeredAt?.toIso8601String(),
    'attemptsCount': attemptsCount,
    'correctAttempts': correctAttempts,
    'wrongAttempts': wrongAttempts,
  };
}

class SerbiaCompletedAnswer {
  SerbiaCompletedAnswer({
    required this.correct,
    required Iterable<int> selectedAnswers,
    this.numericAnswer,
  }) : selectedAnswers = List.unmodifiable(
         selectedAnswers.toSet().toList()..sort(),
       );

  final bool correct;
  final List<int> selectedAnswers;
  final String? numericAnswer;
}

class SerbiaTicketProgress {
  const SerbiaTicketProgress({
    required this.correctAnswers,
    required this.totalAnswered,
  });

  final int correctAnswers;
  final int totalAnswered;

  Map<String, Object?> _toJson() => {
    'correctAnswers': correctAnswers,
    'totalAnswered': totalAnswered,
  };
}

class SerbiaExamResult {
  const SerbiaExamResult({
    required this.completedAt,
    required this.passed,
    required this.correctAnswers,
    required this.wrongAnswers,
    this.earnedPoints,
    this.maxPoints,
    this.ticketNumber = 0,
    this.sessionId,
  });

  final DateTime completedAt;
  final bool passed;
  final int correctAnswers;
  final int wrongAnswers;
  final int? earnedPoints;
  final int? maxPoints;
  final int ticketNumber;
  final String? sessionId;

  static SerbiaExamResult? _fromJson(Map<String, Object?> json) {
    final completedAt = _dateTime(json['completedAt']);
    final passed = json['passed'];
    if (completedAt == null || passed is! bool) return null;
    return SerbiaExamResult(
      completedAt: completedAt,
      passed: passed,
      correctAnswers: _count(json['correctAnswers']),
      wrongAnswers: _count(json['wrongAnswers']),
      earnedPoints: _nonnegativeInt(json['earnedPoints']),
      maxPoints: _nonnegativeInt(json['maxPoints']),
      ticketNumber: _count(json['ticketNumber']),
      sessionId: _string(json['sessionId']),
    );
  }

  Map<String, Object?> _toJson() => {
    'completedAt': completedAt.toIso8601String(),
    'passed': passed,
    'correctAnswers': correctAnswers,
    'wrongAnswers': wrongAnswers,
    'earnedPoints': earnedPoints,
    'maxPoints': maxPoints,
    'ticketNumber': ticketNumber,
    'sessionId': sessionId,
  };
}

class SerbiaSession {
  SerbiaSession({
    required List<String> questionIds,
    this.index = 0,
    this.title = '',
    this.kind = 'training',
    List<List<int>?> answers = const [],
    List<String?> numericAnswers = const [],
    this.remainingSeconds,
    this.totalSeconds,
    this.savedAt,
    this.ticketNumber,
    this.deadline,
    this.startedAt,
  }) : questionIds = List.unmodifiable(questionIds),
       answers = List.unmodifiable([
         for (final answer in answers)
           answer == null ? null : List<int>.unmodifiable(answer),
       ]),
       numericAnswers = List.unmodifiable(numericAnswers);

  final List<String> questionIds;
  final int index;
  final String title;
  final String kind;
  final List<List<int>?> answers;
  final List<String?> numericAnswers;
  final int? remainingSeconds;
  final int? totalSeconds;
  final DateTime? savedAt;
  final int? ticketNumber;
  final DateTime? deadline;
  final DateTime? startedAt;

  static SerbiaSession? _fromJson(Map<String, Object?> json) {
    final ids = _list(json['questionIds']);
    if (ids.isEmpty || ids.any((id) => id is! String || id.isEmpty)) {
      return null;
    }
    return SerbiaSession(
      questionIds: ids.cast<String>(),
      index: _count(json['index']).clamp(0, ids.length - 1),
      title: _string(json['title']) ?? '',
      kind: _string(json['kind']) ?? 'training',
      answers: [
        for (final value in _list(json['answers']).take(ids.length))
          if (value is List || _nonnegativeInt(value) != null)
            _selection(value)
          else
            null,
      ],
      numericAnswers: _list(
        json['numericAnswers'],
      ).take(ids.length).map(_string).toList(),
      remainingSeconds: _nonnegativeInt(json['remainingSeconds']),
      totalSeconds: _nonnegativeInt(json['totalSeconds']),
      savedAt: _dateTime(json['savedAt']),
      ticketNumber: _nonnegativeInt(json['ticketNumber']),
      deadline: _dateTime(json['deadline']),
      startedAt: _dateTime(json['startedAt']),
    );
  }

  Map<String, Object?> _toJson() => {
    'questionIds': questionIds,
    'index': index,
    'title': title,
    'kind': kind,
    'answers': answers,
    'numericAnswers': numericAnswers,
    'remainingSeconds': remainingSeconds,
    'totalSeconds': totalSeconds,
    'savedAt': savedAt?.toIso8601String(),
    'ticketNumber': ticketNumber,
    'deadline': deadline?.toIso8601String(),
    'startedAt': startedAt?.toIso8601String(),
  };
}

class SerbiaSettings {
  const SerbiaSettings({
    this.hapticsEnabled = true,
    this.soundEnabled = true,
    this.confirmAnswerEnabled = false,
    this.voiceEnabled = false,
    this.remindersEnabled = false,
    this.themeMode = 'system',
  });

  final bool hapticsEnabled;
  final bool soundEnabled;
  final bool confirmAnswerEnabled;
  final bool voiceEnabled;
  final bool remindersEnabled;
  final String themeMode;

  SerbiaSettings copyWith({
    bool? hapticsEnabled,
    bool? soundEnabled,
    bool? confirmAnswerEnabled,
    bool? voiceEnabled,
    bool? remindersEnabled,
    String? themeMode,
  }) => SerbiaSettings(
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    confirmAnswerEnabled: confirmAnswerEnabled ?? this.confirmAnswerEnabled,
    voiceEnabled: voiceEnabled ?? this.voiceEnabled,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    themeMode: themeMode ?? this.themeMode,
  );

  factory SerbiaSettings._fromJson(Map<String, Object?> json) {
    final theme = _string(json['themeMode']);
    return SerbiaSettings(
      hapticsEnabled: json['hapticsEnabled'] != false,
      soundEnabled: json['soundEnabled'] != false,
      confirmAnswerEnabled: json['confirmAnswerEnabled'] == true,
      voiceEnabled: json['voiceEnabled'] == true,
      remindersEnabled: json['remindersEnabled'] == true,
      themeMode: theme == 'light' || theme == 'dark' ? theme! : 'system',
    );
  }

  Map<String, Object?> _toJson() => {
    'hapticsEnabled': hapticsEnabled,
    'soundEnabled': soundEnabled,
    'confirmAnswerEnabled': confirmAnswerEnabled,
    'voiceEnabled': voiceEnabled,
    'remindersEnabled': remindersEnabled,
    'themeMode': themeMode,
  };
}

class SerbiaStreak {
  SerbiaStreak._({
    int current = 0,
    this.longest = 0,
    this.lastActiveDate,
    DateTime? startDate,
    Iterable<DateTime> activeDays = const [],
    required DateTime observedAt,
  }) : _current = current,
       _startDate = startDate,
       _observedAt = observedAt,
       activeDays = Set.unmodifiable(activeDays);

  final int _current;
  final DateTime? _startDate;
  final DateTime _observedAt;
  final int longest;
  final DateTime? lastActiveDate;
  final Set<DateTime> activeDays;

  int get current {
    final last = lastActiveDate;
    return last == null ||
            last.isBefore(_previousDay(_calendarDay(_observedAt)))
        ? 0
        : _current;
  }

  bool hasActivityOn(DateTime date) {
    final day = _calendarDay(date);
    if (activeDays.contains(day)) return true;
    final last = lastActiveDate?.toLocal();
    if (last == null || _current == 0) return false;
    final distance = DateTime.utc(
      last.year,
      last.month,
      last.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
    return distance >= 0 && distance < _current;
  }

  DateTime? get startDate => current == 0 ? null : _startDate;

  factory SerbiaStreak._fromJson(Map<String, Object?> json, DateTime now) {
    return SerbiaStreak._(
      current: _count(json['current']),
      longest: _count(json['longest']),
      lastActiveDate: _dateTime(json['lastActiveDate']),
      startDate: _dateTime(json['startDate']),
      activeDays: _list(
        json['activeDays'],
      ).map(_dateTime).whereType<DateTime>().map(_calendarDay),
      observedAt: now,
    );
  }

  SerbiaStreak _record(DateTime at, DateTime now) {
    final day = _calendarDay(at);
    final last = lastActiveDate;
    final days = {...activeDays, day}.toList()..sort();
    final canAdvance = last == null || day.isAfter(last);
    final consecutive = last == _previousDay(day);
    final next = canAdvance ? (consecutive ? _current + 1 : 1) : _current;
    return SerbiaStreak._(
      current: next,
      longest: next > longest ? next : longest,
      lastActiveDate: canAdvance ? day : last,
      startDate: canAdvance && !consecutive ? day : _startDate,
      activeDays: days.skip(days.length > 30 ? days.length - 30 : 0),
      observedAt: now,
    );
  }

  Map<String, Object?> _toJson() => {
    'current': _current,
    'longest': longest,
    'lastActiveDate': lastActiveDate?.toIso8601String(),
    'startDate': _startDate?.toIso8601String(),
    'activeDays': [for (final day in activeDays) day.toIso8601String()],
  };
}

Object? _decode(Object? value) {
  if (value is! String) return value;
  try {
    return jsonDecode(value);
  } on FormatException {
    return null;
  }
}

Map<String, Object?> _object(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Object?> _list(Object? value) => value is List<Object?> ? value : const [];

String? _string(Object? value) => value is String ? value : null;

int? _nonnegativeInt(Object? value) =>
    value is int && value >= 0 ? value : null;

int _count(Object? value, {int fallback = 0}) =>
    _nonnegativeInt(value) ?? fallback;

List<int> _selection(Object? value) {
  if (value is int && value >= 0) return [value];
  return _list(value).whereType<int>().where((index) => index >= 0).toList();
}

DateTime? _dateTime(Object? value) {
  if (value is String) return DateTime.tryParse(value);
  if (value is int && value.abs() <= 8640000000000000) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  return null;
}

DateTime _calendarDay(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

DateTime _previousDay(DateTime day) =>
    DateTime(day.year, day.month, day.day - 1);
