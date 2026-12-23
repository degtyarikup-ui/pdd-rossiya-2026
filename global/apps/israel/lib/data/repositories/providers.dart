import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/models/achievement.dart';
import 'package:pdd_israel/data/models/app_settings.dart';
import 'package:pdd_israel/data/models/feed_item.dart';
import 'package:pdd_israel/data/models/question.dart';
import 'package:pdd_israel/data/models/question_answer_source.dart';
import 'package:pdd_israel/data/models/rating_models.dart';
import 'package:pdd_israel/data/models/streak.dart';
import 'package:pdd_israel/data/services/rating_service.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/repositories/feed_repository.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/notification_service.dart';
import 'package:pdd_israel/data/services/remote_notifications_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:pdd_israel/data/services/sound_effects_service.dart';
import 'package:pdd_israel/data/services/tts_service.dart';
import 'package:pdd_israel/data/sources/questions_data_source.dart';
import 'package:pdd_israel/data/sources/progress_data_source.dart';
import 'package:pdd_israel/l10n/l10n.dart';

final questionsDataSourceProvider = Provider<QuestionsDataSource>((ref) {
  return QuestionsDataSource();
});

final progressDataSourceProvider = Provider<ProgressDataSource>((ref) {
  throw UnimplementedError('Must be overridden with actual instance');
});

final progressImportsProvider = StreamProvider<int>(
  (ref) => ref.watch(progressDataSourceProvider).imports,
);

final appDataRefreshProvider = StateProvider<int>((ref) => 0);

/// Hide bottom navigation while a screen takes the whole window.
final fullscreenProvider = StateProvider<bool>((ref) => false);

class AppSettingsController extends StateNotifier<AppSettings> {
  AppSettingsController(this._dataSource) : super(const AppSettings()) {
    _loadFuture = _load();
  }

  final ProgressDataSource _dataSource;
  late final Future<void> _loadFuture;

  /// Дождаться первой загрузки настроек из хранилища.
  Future<void> get ready => _loadFuture;

  Future<void> _load() async {
    state = await _dataSource.loadAppSettings();
    SoundEffectsService.instance.setEnabled(state.soundEffectsEnabled);
  }

  Future<void> setSoundEffectsEnabled(bool value) async {
    state = state.copyWith(soundEffectsEnabled: value);
    SoundEffectsService.instance.setEnabled(value);
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setVoiceEnabled(bool value) async {
    state = state.copyWith(voiceEnabled: value);
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setVoiceSpeed(double value) async {
    state = state.copyWith(voiceSpeed: value);
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    state = state.copyWith(notificationsEnabled: value);
    await StreakNotifier.instance.setUserStreakEnabled(value);
    if (value) {
      await StreakNotifier.instance.requestPermission();
      final streak = await _dataSource.loadStreak();
      await StreakNotifier.instance.refreshStreakReminder(streak);
      await StreakNotifier.instance.refreshRatingReminder(
        RatingService.instance.overview,
      );
    } else {
      await StreakNotifier.instance.cancelStreakReminder();
      await StreakNotifier.instance.cancelRatingReminder();
    }
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setRatingRemindersEnabled(bool value) async {
    state = state.copyWith(ratingRemindersEnabled: value);
    await StreakNotifier.instance.setUserRatingEnabled(value);
    if (value && state.notificationsEnabled) {
      await StreakNotifier.instance.requestPermission();
      await StreakNotifier.instance.refreshRatingReminder(
        RatingService.instance.overview,
      );
    } else {
      await StreakNotifier.instance.cancelRatingReminder();
    }
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setPushMessagesEnabled(bool value) async {
    state = state.copyWith(pushMessagesEnabled: value);
    await _dataSource.saveAppSettings(state);
    await RemoteNotificationsService.instance.setPushConsent(value);
  }

  Future<void> setTicketCategory(TicketCategory value) async {
    state = state.copyWith(ticketCategory: value);
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setThemeMode(ThemeMode value) async {
    state = state.copyWith(themeMode: value);
    await _dataSource.saveAppSettings(state);
  }

  Future<void> setLanguageCode(String value) async {
    state = state.copyWith(languageCode: value);
    updateAppLocale(Locale(state.effectiveLanguageCode));
    await _dataSource.saveAppSettings(state);
    // Replace already scheduled messages in the newly selected language.
    await StreakNotifier.instance.refreshStreakReminder(
      await _dataSource.loadStreak(),
    );
    await StreakNotifier.instance.refreshRatingReminder(
      RatingService.instance.overview,
    );
  }

  // Методы онбординга категории удалены вместе с модальным окном «На чём
  // планируешь ездить?»: категория теперь по умолчанию B и меняется в
  // настройках. Само поле vehicleOnboardingCompleted в AppSettings оставлено —
  // оно уже записано в SharedPreferences у существующих пользователей, и
  // выкидывать его из схемы значило бы ломать разбор их настроек.
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsController, AppSettings>((ref) {
      return AppSettingsController(ref.watch(progressDataSourceProvider));
    });

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService.instance;
  ref.listen<AppSettings>(appSettingsProvider, (_, settings) {
    service.updateLanguage(settings.effectiveLanguageCode);
    service.configure(
      enabled: settings.voiceEnabled,
      speed: settings.voiceSpeed,
    );
  }, fireImmediately: true);
  // The singleton also serves the feed; disposing a screen/provider must not
  // destroy its audio player for the rest of the application.
  ref.onDispose(service.stop);
  return service;
});

/// Незаконченная тренировка для карточки «Продолжить» на главной.
///
/// Возвращает null, если сессии нет, она из другой категории или её вопросы
/// уже не находятся в базе (контент пересобрали). Восстанавливаем именно те
/// вопросы и в том же порядке, что были у человека.
final unfinishedSessionProvider = FutureProvider<Map<String, dynamic>?>((
  ref,
) async {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final lang = ref.watch(
    appSettingsProvider.select((s) => s.effectiveLanguageCode),
  );
  final progress = ref.watch(progressDataSourceProvider);
  final saved = progress.loadUnfinishedSession(category);
  if (saved == null) return null;

  final rawIds = saved['questionIds'] as List?;
  if (rawIds == null || rawIds.isEmpty) return null;
  final ids = rawIds.map((e) => e.toString()).toList();
  final all = await ref
      .watch(questionsDataSourceProvider)
      .loadTickets(category, lang);
  final byId = {for (final q in all) q.id: q};

  final questions = <Map<String, dynamic>>[];
  for (final id in ids) {
    final q = byId[id];
    if (q != null) questions.add(q.toMap());
  }
  // Половина вопросов потерялась — набор уже не тот, что был; лучше не
  // предлагать возврат, чем вернуть человека в поломанную сессию.
  if (questions.isEmpty || questions.length < ids.length / 2) return null;

  final index = ((saved['index'] as num?)?.toInt() ?? 0).clamp(
    0,
    questions.length - 1,
  );

  // Прерванный экзамен возвращается со всем своим состоянием: ответами,
  // остатком времени и доп. фазой. Если хоть один вопрос выпал из базы,
  // ответы перестают соответствовать позициям — тогда возвращать нельзя.
  if (saved['kind'] == 'exam') {
    if (questions.length != ids.length) return null;
    final answers =
        (saved['answers'] as List?)
            ?.map((e) => (e as num?)?.toInt())
            .toList() ??
        List<int?>.filled(questions.length, null);
    if (answers.length != questions.length) return null;
    return {
      'kind': 'exam',
      'questions': questions,
      'allQuestions': all.map((q) => q.toMap()).toList(),
      if (saved['examGroups'] is List) 'examGroups': saved['examGroups'],
      'index': index,
      'total': questions.length,
      'answers': answers,
      'remainingSeconds': (saved['remainingSeconds'] as num?)?.toInt() ?? 0,
      'totalSeconds': (saved['totalSeconds'] as num?)?.toInt() ?? 0,
      'additionalPhase': saved['additionalPhase'] as bool? ?? false,
      'additionalQuestionsCount':
          (saved['additionalQuestionsCount'] as num?)?.toInt() ?? 0,
      'initialWrongCount': (saved['initialWrongCount'] as num?)?.toInt() ?? 0,
    };
  }

  final strings = lookupAppLocalizations(Locale(lang));
  final title = switch (saved['usageFeature']) {
    'tickets' => strings.ticketNumber(
      questions.first['ticketNumber'] as int? ?? 1,
    ),
    'mistakes' =>
      questions.length == 1 ? strings.mistakeReview : strings.mistakesTitle,
    'favorites' =>
      questions.length == 1 ? strings.favoriteQuestion : strings.favorites,
    _ => saved['title'] as String? ?? '',
  };
  var localizedTitle = title;
  if (saved['usageFeature'] == 'topics') {
    final topics = await ref
        .read(questionsDataSourceProvider)
        .loadTopics(category, lang);
    final savedIds = ids.toSet();
    localizedTitle = strings.topics;
    for (final topic in topics) {
      final topicQuestions = (topic['questions'] as List?) ?? const [];
      final topicIds = topicQuestions
          .whereType<Question>()
          .map((q) => q.id)
          .toSet();
      if (topicIds.length == savedIds.length &&
          topicIds.containsAll(savedIds)) {
        localizedTitle = topic['name'] as String? ?? strings.topics;
        break;
      }
    }
  }

  return {
    'kind': 'training',
    'usageFeature': saved['usageFeature'],
    'title': localizedTitle,
    'questions': questions,
    'index': index,
    'total': questions.length,
  };
});

final ticketsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final lang = ref.watch(
    appSettingsProvider.select((s) => s.effectiveLanguageCode),
  );
  final dataSource = ref.watch(questionsDataSourceProvider);
  final allQuestions = await dataSource.loadTickets(category, lang);

  // Количество билетов определяется данными, а не константой:
  // у разных стран разный объём базы.
  final ticketNumbers = allQuestions.map((q) => q.ticketNumber).toSet().toList()
    ..sort();
  final List<Map<String, dynamic>> tickets = [];
  for (final n in ticketNumbers) {
    final ticketQuestions = allQuestions
        .where((q) => q.ticketNumber == n)
        .toList();
    tickets.add({'number': n, 'questions': ticketQuestions});
  }
  return tickets;
});

final topicsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final lang = ref.watch(
    appSettingsProvider.select((s) => s.effectiveLanguageCode),
  );
  final dataSource = ref.watch(questionsDataSourceProvider);
  return await dataSource.loadTopics(category, lang);
});

final signsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final lang = ref.watch(
    appSettingsProvider.select((s) => s.effectiveLanguageCode),
  );
  final dataSource = ref.watch(questionsDataSourceProvider);
  return await dataSource.loadSigns(lang);
});

final markupProvider = FutureProvider<Map<String, List<Map<String, String>>>>((
  ref,
) async {
  final lang = ref.watch(
    appSettingsProvider.select((s) => s.effectiveLanguageCode),
  );
  final dataSource = ref.watch(questionsDataSourceProvider);
  return await dataSource.loadMarkup(lang);
});

/// Resolve shared progress against the actual bank, including variant IDs.
/// Old sign/feed/removed-question records may still arrive from another device.
final trackedQuestionProgressProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final dataSource = ref.watch(progressDataSourceProvider);
  final progress = await dataSource.getAllQuestionProgress(category);
  final tickets = await ref.watch(ticketsProvider.future);
  final ids = {
    for (final ticket in tickets)
      for (final question in ticket['questions'] as List) question.id as String,
  };
  return {
    for (final entry in progress.entries)
      if (ids.contains(entry.key) && isTrackedQuestionAnswer(entry.value))
        entry.key: entry.value,
  };
});

final dailyAnswerCountsProvider = Provider.autoDispose<Map<DateTime, int>>((
  ref,
) {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final category = ref.watch(
    appSettingsProvider.select((settings) => settings.ticketCategory),
  );
  return ref.watch(progressDataSourceProvider).dailyAnswerCounts(category);
});

final statsProvider = FutureProvider<Map<String, int>>((ref) async {
  final progress = await ref.watch(trackedQuestionProgressProvider.future);
  final tickets = await ref.watch(ticketsProvider.future);
  // Несколько официальных вопросов повторяются в двух билетах с одним id.
  // Прогресс хранится по id, а счётчики считаются по местам в билетах:
  // ответ на такой вопрос засчитывается в обоих билетах, и итог сходится
  // с общим числом вопросов.
  int correct = 0;
  int answeredSlots = 0;
  for (final ticket in tickets) {
    for (final q in ticket['questions'] as List) {
      final snapshot = progress[q.id as String];
      if (snapshot == null) continue;
      answeredSlots++;
      if (snapshot['isCorrect'] == true) correct++;
    }
  }

  int passedTickets = 0;
  int perfectTickets = 0;
  for (final ticket in tickets) {
    final questions = ticket['questions'] as List;
    int answeredCount = 0;
    int correctCount = 0;

    for (final q in questions) {
      final snapshot = progress[q.id as String];
      if (snapshot is Map<String, dynamic>) {
        answeredCount++;
        if (snapshot['isCorrect'] == true) {
          correctCount++;
        }
      }
    }

    if (answeredCount == questions.length &&
        correctCount >=
            CountryConfig.current.examRules.passThreshold(questions.length)) {
      passedTickets++;
    }
    if (answeredCount == questions.length && correctCount == answeredCount) {
      perfectTickets++;
    }
  }

  final totalQuestions = tickets.fold<int>(
    0,
    (sum, t) => sum + (t['questions'] as List).length,
  );

  return {
    'correctAnswers': correct,
    'answeredQuestions': answeredSlots,
    'wrongQuestions': progress.values
        .where((value) => value['isCorrect'] == false)
        .length,
    'passedTickets': passedTickets,
    'perfectTickets': perfectTickets,
    'totalQuestions': totalQuestions,
    'totalTickets': tickets.length,
  };
});

final ticketProgressProvider = FutureProvider<Map<int, int>>((ref) async {
  final progress = await ref.watch(trackedQuestionProgressProvider.future);
  final tickets = await ref.watch(ticketsProvider.future);
  final result = <int, int>{};

  for (final ticket in tickets) {
    final ticketNumber = ticket['number'] as int;
    final questions = ticket['questions'] as List;
    int correctCount = 0;

    for (final q in questions) {
      final snapshot = progress[q.id as String];
      if (snapshot is Map<String, dynamic> && snapshot['isCorrect'] == true) {
        correctCount++;
      }
    }

    result[ticketNumber] = correctCount;
  }

  return result;
});

final favoriteQuestionProvider = FutureProvider.family<bool, String>((
  ref,
  questionId,
) async {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final dataSource = ref.watch(progressDataSourceProvider);
  return await dataSource.isFavorite(questionId, category);
});

final favoriteQuestionsProvider = FutureProvider<List<String>>((ref) async {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final dataSource = ref.watch(progressDataSourceProvider);
  return await dataSource.getFavoriteQuestionIds(category);
});

final streakProvider = FutureProvider<Streak>((ref) async {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final dataSource = ref.watch(progressDataSourceProvider);
  return await dataSource.loadStreak();
});

final achievementsProvider =
    FutureProvider.autoDispose<List<AchievementProgress>>((ref) async {
      ref.watch(progressOwnerProvider);
      ref.watch(appDataRefreshProvider);
      ref.watch(progressImportsProvider);
      final category = ref.watch(
        appSettingsProvider.select((s) => s.ticketCategory),
      );
      final streak = await ref.watch(streakProvider.future);
      final stats = await ref.watch(statsProvider.future);
      final dataSource = ref.watch(progressDataSourceProvider);
      final questionProgress = await ref.watch(
        trackedQuestionProgressProvider.future,
      );
      final examResults = await dataSource.getExamResults(category);
      final user = ref.watch(currentUserProvider);
      final peakLeague = user == null
          ? 1
          : (ref.watch(ratingOverviewProvider)?.peakLeague ?? 1);

      return computeAchievements(
        longestStreak: streak.longest,
        stats: stats,
        questionProgress: questionProgress,
        examResults: examResults,
        peakLeague: peakLeague,
        extra: dataSource.getAchievementStats(),
      );
    });

final wrongQuestionIdsProvider = FutureProvider<List<String>>((ref) async {
  final progress = await ref.watch(trackedQuestionProgressProvider.future);

  return progress.entries
      .where(
        (entry) =>
            entry.value is Map<String, dynamic> &&
            entry.value['isCorrect'] == false,
      )
      .map((entry) => entry.key)
      .toList();
});

final ratingServiceProvider = Provider<RatingService>((ref) {
  final service = RatingService.instance;
  service.addListener(ref.notifyListeners);
  ref.onDispose(() => service.removeListener(ref.notifyListeners));
  return service;
});

final ratingOverviewProvider = Provider<RatingOverview?>((ref) {
  return ref.watch(ratingServiceProvider).overview;
});

final premiumServiceProvider = Provider<PremiumService>((ref) {
  final service = PremiumService.instance;
  // The singleton outlives ProviderScope. Forward changes synchronously so a
  // paywall caller can read the unlocked feature as soon as the purchase ends.
  service.addListener(ref.notifyListeners);
  ref.onDispose(() => service.removeListener(ref.notifyListeners));
  return service;
});

// Practice access must never be synced as a paid subscription.
final practiceAccessProvider = Provider<bool>((ref) {
  return !CountryConfig.storeSales || ref.watch(isPremiumProvider);
});

final isPremiumProvider = Provider<bool>((ref) {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  final service = ref.watch(premiumServiceProvider);
  final premium = service.isPremium;
  final expiresAt = service.expiresAt;
  if (premium && expiresAt != null) {
    final remaining = expiresAt.difference(DateTime.now());
    // Entitlement expiry need not produce a network/account event. Refresh the
    // controls at the deadline so they lock as soon as playback loses access.
    final expiryTimer = Timer(
      remaining.isNegative
          ? Duration.zero
          : remaining + const Duration(milliseconds: 1),
      ref.invalidateSelf,
    );
    ref.onDispose(expiryTimer.cancel);
  }
  return premium;
});

final dailyCardsRemainingProvider = Provider<int>((ref) {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  return ref.watch(premiumServiceProvider).remainingFreeCards;
});

final dailyFreeLimitProvider = Provider<int>((ref) {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  return ref.watch(premiumServiceProvider).dailyFreeLimit;
});

final aiMessagesRemainingProvider = Provider<int>((ref) {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  return ref.watch(premiumServiceProvider).remainingAiMessages;
});

final aiMessagesLimitProvider = Provider<int>((ref) {
  ref.watch(progressOwnerProvider);
  ref.watch(appDataRefreshProvider);
  ref.watch(progressImportsProvider);
  return ref.watch(premiumServiceProvider).aiDailyLimit;
});

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  final dataSource = ref.watch(questionsDataSourceProvider);
  ref.watch(progressOwnerProvider);
  final progressSource = ref.watch(progressDataSourceProvider);
  return FeedRepository(dataSource, progressSource);
});

final feedItemsProvider = FutureProvider<List<FeedItem>>((ref) async {
  final category = ref.watch(
    appSettingsProvider.select((s) => s.ticketCategory),
  );
  final lang = ref.watch(
    appSettingsProvider.select((s) => s.effectiveLanguageCode),
  );
  final repo = ref.watch(feedRepositoryProvider);
  return repo.generateFeedItems(category: category, count: 60, lang: lang);
});

// AuthService lives across app roots, just like RatingService and PremiumService.
// A new locale or app root must not inherit a disposed notifier.
final authServiceProvider = Provider<AuthService>((ref) {
  final service = AuthService.instance;
  service.addListener(ref.notifyListeners);
  ref.onDispose(() => service.removeListener(ref.notifyListeners));
  return service;
});

final progressOwnerProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider.select((user) => user?.id)),
);

final currentUserProvider = Provider<UserProfile?>((ref) {
  final auth = ref.watch(authServiceProvider);
  return auth.currentUser;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  final auth = ref.watch(authServiceProvider);
  return auth.isAuthenticated;
});
