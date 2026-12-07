import 'package:flutter/foundation.dart';

@immutable
class RatingLeague {
  const RatingLeague({
    required this.tier,
    required this.id,
    required this.metal,
    required this.promoteTop,
    required this.demoteBottom,
    required this.safe,
  });

  final int tier;
  final String id;
  final String metal;
  final int promoteTop;
  final int demoteBottom;
  final bool safe;

  static const List<RatingLeague> all = [
    RatingLeague(
      tier: 1,
      id: 'cadet',
      metal: 'bronze',
      promoteTop: 10,
      demoteBottom: 0,
      safe: true,
    ),
    RatingLeague(
      tier: 2,
      id: 'driver',
      metal: 'silver',
      promoteTop: 8,
      demoteBottom: 0,
      safe: true,
    ),
    RatingLeague(
      tier: 3,
      id: 'confident',
      metal: 'gold',
      promoteTop: 6,
      demoteBottom: 5,
      safe: false,
    ),
    RatingLeague(
      tier: 4,
      id: 'pro',
      metal: 'platinum',
      promoteTop: 5,
      demoteBottom: 5,
      safe: false,
    ),
    RatingLeague(
      tier: 5,
      id: 'instructor',
      metal: 'emerald',
      promoteTop: 3,
      demoteBottom: 6,
      safe: false,
    ),
    RatingLeague(
      tier: 6,
      id: 'legend',
      metal: 'ruby',
      promoteTop: 0,
      demoteBottom: 7,
      safe: false,
    ),
  ];

  static RatingLeague byTier(int tier) {
    final index = tier.clamp(1, all.length) - 1;
    return all[index];
  }

  factory RatingLeague.fromJson(Object? raw) {
    if (raw is num) return byTier(raw.toInt());
    if (raw is! Map) return all.first;
    final tier = (raw['tier'] as num?)?.toInt() ?? 1;
    final base = byTier(tier);
    return RatingLeague(
      tier: base.tier,
      id: raw['id'] as String? ?? base.id,
      metal: raw['metal'] as String? ?? base.metal,
      promoteTop: (raw['promoteTop'] as num?)?.toInt() ?? base.promoteTop,
      demoteBottom: (raw['demoteBottom'] as num?)?.toInt() ?? base.demoteBottom,
      safe: raw['safe'] as bool? ?? base.safe,
    );
  }

  Map<String, dynamic> toJson() => {
    'tier': tier,
    'id': id,
    'metal': metal,
    'promoteTop': promoteTop,
    'demoteBottom': demoteBottom,
    'safe': safe,
  };
}

@immutable
class RatingMedals {
  const RatingMedals({this.gold = 0, this.silver = 0, this.bronze = 0});

  final int gold;
  final int silver;
  final int bronze;

  int get total => gold + silver + bronze;

  factory RatingMedals.fromJson(Object? raw) {
    if (raw is! Map) return const RatingMedals();
    return RatingMedals(
      gold: (raw['gold'] as num?)?.toInt() ?? 0,
      silver: (raw['silver'] as num?)?.toInt() ?? 0,
      bronze: (raw['bronze'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'gold': gold,
    'silver': silver,
    'bronze': bronze,
  };
}

@immutable
class RatingDailySummary {
  const RatingDailySummary({
    this.day = '',
    this.totalPoints = 0,
    this.gamePoints = 0,
    this.gameDailyCap = 2500,
    this.gameRunsToday = 0,
    this.currentRunMultiplier = 1.0,
    this.studyPoints = 0,
    this.studyDailyCap = 2500,
    this.examsToday = 0,
    this.mistakeFixesToday = 0,
    this.mistakeDailyLimit = 10,
    this.comboDone = false,
    this.streakBonusDone = false,
  });

  final String day;
  final int totalPoints;
  final int gamePoints;
  final int gameDailyCap;
  final int gameRunsToday;
  final double currentRunMultiplier;
  final int studyPoints;
  final int studyDailyCap;
  final int examsToday;
  final int mistakeFixesToday;
  final int mistakeDailyLimit;
  final bool comboDone;
  final bool streakBonusDone;

  int get currentRunPercent => (currentRunMultiplier * 100).round();

  factory RatingDailySummary.fromJson(Object? raw) {
    if (raw is! Map) return const RatingDailySummary();
    return RatingDailySummary(
      day: raw['day'] as String? ?? '',
      totalPoints: (raw['totalPoints'] as num?)?.toInt() ?? 0,
      gamePoints: (raw['gamePoints'] as num?)?.toInt() ?? 0,
      gameDailyCap: (raw['gameDailyCap'] as num?)?.toInt() ?? 2500,
      gameRunsToday: (raw['gameRunsToday'] as num?)?.toInt() ?? 0,
      currentRunMultiplier:
          (raw['currentRunMultiplier'] as num?)?.toDouble() ?? 1.0,
      studyPoints: (raw['studyPoints'] as num?)?.toInt() ?? 0,
      studyDailyCap: (raw['studyDailyCap'] as num?)?.toInt() ?? 2500,
      examsToday: (raw['examsToday'] as num?)?.toInt() ?? 0,
      mistakeFixesToday: (raw['mistakeFixesToday'] as num?)?.toInt() ?? 0,
      mistakeDailyLimit: (raw['mistakeDailyLimit'] as num?)?.toInt() ?? 10,
      comboDone: raw['comboDone'] == true,
      streakBonusDone: raw['streakBonusDone'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'day': day,
    'totalPoints': totalPoints,
    'gamePoints': gamePoints,
    'gameDailyCap': gameDailyCap,
    'gameRunsToday': gameRunsToday,
    'currentRunMultiplier': currentRunMultiplier,
    'studyPoints': studyPoints,
    'studyDailyCap': studyDailyCap,
    'examsToday': examsToday,
    'mistakeFixesToday': mistakeFixesToday,
    'mistakeDailyLimit': mistakeDailyLimit,
    'comboDone': comboDone,
    'streakBonusDone': streakBonusDone,
  };
}

@immutable
class RatingZones {
  const RatingZones({this.promoteCount = 0, this.demoteCount = 0});

  final int promoteCount;
  final int demoteCount;

  factory RatingZones.fromJson(Object? raw) {
    if (raw is! Map) return const RatingZones();
    return RatingZones(
      promoteCount: (raw['promoteCount'] as num?)?.toInt() ?? 0,
      demoteCount: (raw['demoteCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'promoteCount': promoteCount,
    'demoteCount': demoteCount,
  };
}

@immutable
class RatingEntry {
  const RatingEntry({
    required this.rank,
    required this.name,
    required this.score,
    this.league = 1,
    this.isMe = false,
    this.isPremium = false,
    this.avatarUrl,
  });

  final int rank;
  final String name;
  final int score;
  final int league;
  final bool isMe;
  final bool isPremium;
  final String? avatarUrl;

  factory RatingEntry.fromJson(Object? raw) {
    if (raw is! Map) {
      return const RatingEntry(rank: 0, name: '—', score: 0);
    }
    final rawName = (raw['name'] as String?)?.trim() ?? '';
    return RatingEntry(
      rank: (raw['rank'] as num?)?.toInt() ?? 0,
      name: rawName.isNotEmpty ? rawName : '—',
      score: (raw['score'] as num?)?.toInt() ?? 0,
      league: ((raw['league'] as num?)?.toInt() ?? 1).clamp(1, 6),
      isMe: raw['isMe'] == true,
      isPremium: raw['isPremium'] == true,
      avatarUrl: raw['avatarUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'rank': rank,
    'name': name,
    'score': score,
    'league': league,
    'isMe': isMe,
    'isPremium': isPremium,
    'avatarUrl': avatarUrl,
  };
}

@immutable
class RatingCohort {
  const RatingCohort({
    this.week = '',
    this.league = 1,
    this.endsAt,
    this.total = 0,
    this.finalized = false,
    this.zones = const RatingZones(),
    this.top = const [],
    this.me,
  });

  final String week;
  final int league;
  final DateTime? endsAt;
  final int total;
  final bool finalized;
  final RatingZones zones;
  final List<RatingEntry> top;
  final RatingEntry? me;

  bool get isEmpty => top.isEmpty && me == null && total == 0;

  factory RatingCohort.fromJson(Object? raw) {
    if (raw is! Map) return const RatingCohort();
    final top = (raw['top'] as List<dynamic>? ?? [])
        .map((e) => RatingEntry.fromJson(e))
        .toList(growable: false);
    final me = raw['me'] is Map ? RatingEntry.fromJson(raw['me']) : null;
    return RatingCohort(
      week: raw['week'] as String? ?? '',
      league: ((raw['league'] as num?)?.toInt() ?? 1).clamp(1, 6),
      endsAt: DateTime.tryParse(raw['endsAt'] as String? ?? ''),
      total: (raw['total'] as num?)?.toInt() ?? top.length,
      finalized: raw['finalized'] == true,
      zones: RatingZones.fromJson(raw['zones']),
      top: top,
      me: me,
    );
  }

  Map<String, dynamic> toJson() => {
    'week': week,
    'league': league,
    'endsAt': endsAt?.toUtc().toIso8601String(),
    'total': total,
    'finalized': finalized,
    'zones': zones.toJson(),
    'top': [for (final row in top) row.toJson()],
    'me': me?.toJson(),
  };
}

@immutable
class RatingSeasonHistoryItem {
  const RatingSeasonHistoryItem({
    required this.season,
    required this.rank,
    required this.total,
    required this.score,
    this.badge,
  });

  final String season;
  final int rank;
  final int total;
  final int score;
  final String? badge;

  factory RatingSeasonHistoryItem.fromJson(Object? raw) {
    if (raw is! Map) {
      return const RatingSeasonHistoryItem(
        season: '',
        rank: 0,
        total: 0,
        score: 0,
      );
    }
    return RatingSeasonHistoryItem(
      season: raw['season'] as String? ?? '',
      rank: (raw['rank'] as num?)?.toInt() ?? 0,
      total: (raw['total'] as num?)?.toInt() ?? 0,
      score: (raw['score'] as num?)?.toInt() ?? 0,
      badge: raw['badge'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'season': season,
    'rank': rank,
    'total': total,
    'score': score,
    'badge': badge,
  };
}

@immutable
class RatingPendingResult {
  const RatingPendingResult({
    required this.id,
    required this.kind,
    this.week,
    this.season,
    required this.oldLeague,
    required this.newLeague,
    this.outcome,
    this.rank,
    this.total = 0,
    this.score = 0,
    this.medal,
    this.badge,
    this.fuelBoostHours = 0,
    this.premiumDays = 0,
    this.unlockedPaints = const [],
    this.newPaints,
  });

  final String id;
  final String kind;
  final String? week;
  final String? season;
  final int oldLeague;
  final int newLeague;
  final String? outcome;
  final int? rank;
  final int total;
  final int score;
  final String? medal;
  final String? badge;
  final int fuelBoostHours;
  final int premiumDays;
  final List<String> unlockedPaints;
  final List<String>? newPaints;

  bool get isSeason => kind == 'season';

  factory RatingPendingResult.fromJson(Object? raw) {
    if (raw is! Map) {
      return const RatingPendingResult(
        id: '',
        kind: 'week',
        oldLeague: 1,
        newLeague: 1,
      );
    }
    return RatingPendingResult(
      id: raw['id'] as String? ?? '',
      kind: raw['kind'] as String? ?? 'week',
      week: raw['week'] as String?,
      season: raw['season'] as String?,
      oldLeague: ((raw['oldLeague'] as num?)?.toInt() ?? 1).clamp(1, 6),
      newLeague: ((raw['newLeague'] as num?)?.toInt() ?? 1).clamp(1, 6),
      outcome: raw['outcome'] as String?,
      rank: (raw['rank'] as num?)?.toInt(),
      total: (raw['total'] as num?)?.toInt() ?? 0,
      score: (raw['score'] as num?)?.toInt() ?? 0,
      medal: raw['medal'] as String?,
      badge: raw['badge'] as String?,
      fuelBoostHours: (raw['fuelBoostHours'] as num?)?.toInt() ?? 0,
      premiumDays: (raw['premiumDays'] as num?)?.toInt() ?? 0,
      unlockedPaints: [
        for (final p in raw['unlockedPaints'] as List<dynamic>? ?? const [])
          if (p is String) p,
      ],
      newPaints: raw['newPaints'] is List
          ? [
              for (final p in raw['newPaints'] as List<dynamic>)
                if (p is String) p,
            ]
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'week': week,
    'season': season,
    'oldLeague': oldLeague,
    'newLeague': newLeague,
    'outcome': outcome,
    'rank': rank,
    'total': total,
    'score': score,
    'medal': medal,
    'badge': badge,
    'fuelBoostHours': fuelBoostHours,
    'premiumDays': premiumDays,
    'unlockedPaints': unlockedPaints,
    if (newPaints != null) 'newPaints': newPaints,
  };
}

@immutable
class RatingOverview {
  const RatingOverview({
    required this.week,
    this.weekEndsAt,
    required this.season,
    this.seasonEndsAt,
    required this.league,
    required this.peakLeague,
    this.bestSeasonRank,
    this.weekScore = 0,
    this.seasonScore = 0,
    this.medals = const RatingMedals(),
    this.unlockedPaints = const [],
    this.fuelBoostUntil,
    this.daily = const RatingDailySummary(),
    this.cohort = const RatingCohort(),
    this.schoolGroupId,
    this.seasonHistory = const [],
    this.pendingResults = const [],
    this.fetchedAt,
    this.stale = false,
  });

  final String week;
  final DateTime? weekEndsAt;
  final String season;
  final DateTime? seasonEndsAt;
  final RatingLeague league;
  final int peakLeague;
  final int? bestSeasonRank;
  final int weekScore;
  final int seasonScore;
  final RatingMedals medals;
  final List<String> unlockedPaints;
  final DateTime? fuelBoostUntil;
  final RatingDailySummary daily;
  final RatingCohort cohort;
  final String? schoolGroupId;
  final List<RatingSeasonHistoryItem> seasonHistory;
  final List<RatingPendingResult> pendingResults;
  final DateTime? fetchedAt;
  final bool stale;

  bool isCurrentAt(DateTime now) =>
      weekEndsAt == null || weekEndsAt!.isAfter(now);

  RatingOverview copyWith({
    int? weekScore,
    int? seasonScore,
    List<String>? unlockedPaints,
    RatingCohort? cohort,
    String? schoolGroupId,
    bool clearSchoolGroup = false,
    List<RatingPendingResult>? pendingResults,
    DateTime? fetchedAt,
    bool? stale,
  }) => RatingOverview(
    week: week,
    weekEndsAt: weekEndsAt,
    season: season,
    seasonEndsAt: seasonEndsAt,
    league: league,
    peakLeague: peakLeague,
    bestSeasonRank: bestSeasonRank,
    weekScore: weekScore ?? this.weekScore,
    seasonScore: seasonScore ?? this.seasonScore,
    medals: medals,
    unlockedPaints: unlockedPaints ?? this.unlockedPaints,
    fuelBoostUntil: fuelBoostUntil,
    daily: daily,
    cohort: cohort ?? this.cohort,
    schoolGroupId: clearSchoolGroup
        ? null
        : (schoolGroupId ?? this.schoolGroupId),
    seasonHistory: seasonHistory,
    pendingResults: pendingResults ?? this.pendingResults,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    stale: stale ?? this.stale,
  );

  /// When fast endpoints omit [cohort] or [schoolGroup], preserve the
  /// previously fetched same-week cohort and school group binding instead of
  /// flashing an empty placeholder.
  RatingOverview preserveCohortIfEmpty(RatingOverview? previous) {
    if (previous == null) return this;
    final preserveCohort =
        cohort.isEmpty &&
        !previous.cohort.isEmpty &&
        previous.cohort.week == week &&
        previous.cohort.league == league.tier;
    final preserveSchool =
        schoolGroupId == null && previous.schoolGroupId != null;
    if (!preserveCohort && !preserveSchool) return this;
    return copyWith(
      cohort: preserveCohort ? previous.cohort : null,
      schoolGroupId: preserveSchool ? previous.schoolGroupId : null,
    );
  }

  factory RatingOverview.fromJson(
    Map<String, dynamic> raw, {
    DateTime? fetchedAt,
    bool stale = false,
  }) {
    final league = RatingLeague.fromJson(raw['league']);
    final school = raw['schoolGroup'];
    final schoolId = school is Map ? school['id'] as String? : null;
    return RatingOverview(
      week: raw['week'] as String? ?? '',
      weekEndsAt: DateTime.tryParse(raw['weekEndsAt'] as String? ?? ''),
      season: raw['season'] as String? ?? '',
      seasonEndsAt: DateTime.tryParse(raw['seasonEndsAt'] as String? ?? ''),
      league: league,
      peakLeague: ((raw['peakLeague'] as num?)?.toInt() ?? league.tier).clamp(
        1,
        6,
      ),
      bestSeasonRank: (raw['bestSeasonRank'] as num?)?.toInt(),
      weekScore: (raw['weekScore'] as num?)?.toInt() ?? 0,
      seasonScore: (raw['seasonScore'] as num?)?.toInt() ?? 0,
      medals: RatingMedals.fromJson(raw['medals']),
      unlockedPaints: [
        for (final p in raw['unlockedPaints'] as List<dynamic>? ?? const [])
          if (p is String) p,
      ],
      fuelBoostUntil: DateTime.tryParse(raw['fuelBoostUntil'] as String? ?? ''),
      daily: RatingDailySummary.fromJson(raw['daily']),
      cohort: RatingCohort.fromJson(raw['cohort']),
      schoolGroupId: schoolId,
      seasonHistory: [
        for (final item in raw['seasonHistory'] as List<dynamic>? ?? const [])
          RatingSeasonHistoryItem.fromJson(item),
      ],
      pendingResults: [
        for (final item in raw['pendingResults'] as List<dynamic>? ?? const [])
          if (item is Map && (item['id'] as String? ?? '').isNotEmpty)
            RatingPendingResult.fromJson(item),
      ],
      fetchedAt: fetchedAt,
      stale: stale,
    );
  }

  Map<String, dynamic> toJson() => {
    'week': week,
    'weekEndsAt': weekEndsAt?.toUtc().toIso8601String(),
    'season': season,
    'seasonEndsAt': seasonEndsAt?.toUtc().toIso8601String(),
    'league': league.toJson(),
    'peakLeague': peakLeague,
    'bestSeasonRank': bestSeasonRank,
    'weekScore': weekScore,
    'seasonScore': seasonScore,
    'medals': medals.toJson(),
    'unlockedPaints': unlockedPaints,
    'fuelBoostUntil': fuelBoostUntil?.toUtc().toIso8601String(),
    'daily': daily.toJson(),
    'cohort': cohort.toJson(),
    'schoolGroup': schoolGroupId == null ? null : {'id': schoolGroupId},
    'seasonHistory': [for (final item in seasonHistory) item.toJson()],
    'pendingResults': [for (final item in pendingResults) item.toJson()],
  };
}

@immutable
class RatingHallOfFameEntry {
  const RatingHallOfFameEntry({
    required this.season,
    required this.total,
    this.podium = const [],
  });

  final String season;
  final int total;
  final List<RatingEntry> podium;

  factory RatingHallOfFameEntry.fromJson(Object? raw) {
    if (raw is! Map) {
      return const RatingHallOfFameEntry(season: '', total: 0);
    }
    return RatingHallOfFameEntry(
      season: raw['season'] as String? ?? '',
      total: (raw['total'] as num?)?.toInt() ?? 0,
      podium: [
        for (final row in raw['podium'] as List<dynamic>? ?? const [])
          RatingEntry.fromJson(row),
      ],
    );
  }
}

@immutable
class RatingSeasonBoard {
  const RatingSeasonBoard({
    required this.season,
    this.endsAt,
    this.total = 0,
    this.finalized = false,
    this.top = const [],
    this.me,
    this.hallOfFame = const [],
    this.fetchedAt,
    this.stale = false,
  });

  final String season;
  final DateTime? endsAt;
  final int total;
  final bool finalized;
  final List<RatingEntry> top;
  final RatingEntry? me;
  final List<RatingHallOfFameEntry> hallOfFame;
  final DateTime? fetchedAt;
  final bool stale;

  factory RatingSeasonBoard.fromJson(
    Map<String, dynamic> raw, {
    DateTime? fetchedAt,
    bool stale = false,
  }) {
    final top = [
      for (final row in raw['top'] as List<dynamic>? ?? const [])
        RatingEntry.fromJson(row),
    ];
    final me = raw['me'] is Map ? RatingEntry.fromJson(raw['me']) : null;
    return RatingSeasonBoard(
      season: raw['season'] as String? ?? '',
      endsAt: DateTime.tryParse(raw['endsAt'] as String? ?? ''),
      total: (raw['total'] as num?)?.toInt() ?? top.length,
      finalized: raw['finalized'] == true,
      top: top,
      me: me,
      hallOfFame: [
        for (final h in raw['hallOfFame'] as List<dynamic>? ?? const [])
          RatingHallOfFameEntry.fromJson(h),
      ],
      fetchedAt: fetchedAt,
      stale: stale,
    );
  }
}

@immutable
class RatingSchoolGroupMeta {
  const RatingSchoolGroupMeta({
    required this.id,
    this.name = '',
    this.school = '',
    this.instructor = '',
  });

  final String id;
  final String name;
  final String school;
  final String instructor;

  factory RatingSchoolGroupMeta.fromJson(Object? raw) {
    if (raw is! Map) return const RatingSchoolGroupMeta(id: '');
    return RatingSchoolGroupMeta(
      id: raw['id'] as String? ?? '',
      name: raw['name'] as String? ?? '',
      school: raw['school'] as String? ?? '',
      instructor: raw['instructor'] as String? ?? '',
    );
  }
}

@immutable
class RatingSchoolBoard {
  const RatingSchoolBoard({
    required this.inGroup,
    this.group,
    this.mode = 'week',
    this.week,
    this.season,
    this.total = 0,
    this.top = const [],
    this.me,
    this.fetchedAt,
    this.stale = false,
  });

  final bool inGroup;
  final RatingSchoolGroupMeta? group;
  final String mode;
  final String? week;
  final String? season;
  final int total;
  final List<RatingEntry> top;
  final RatingEntry? me;
  final DateTime? fetchedAt;
  final bool stale;

  factory RatingSchoolBoard.fromJson(
    Map<String, dynamic> raw, {
    DateTime? fetchedAt,
    bool stale = false,
  }) {
    final top = [
      for (final row in raw['top'] as List<dynamic>? ?? const [])
        RatingEntry.fromJson(row),
    ];
    final me = raw['me'] is Map ? RatingEntry.fromJson(raw['me']) : null;
    final group = raw['group'] is Map
        ? RatingSchoolGroupMeta.fromJson(raw['group'])
        : null;
    return RatingSchoolBoard(
      inGroup: raw['inGroup'] == true && group != null && group.id.isNotEmpty,
      group: group,
      mode: raw['mode'] as String? ?? 'week',
      week: raw['week'] as String?,
      season: raw['season'] as String?,
      total: (raw['total'] as num?)?.toInt() ?? top.length,
      top: top,
      me: me,
      fetchedAt: fetchedAt,
      stale: stale,
    );
  }
}
