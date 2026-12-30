import 'package:pdd_app/data/services/game_voice_service.dart';
import 'package:pdd_app/data/models/achievement.dart';
import 'package:pdd_app/data/services/achievement_award_service.dart';
import 'package:pdd_app/presentation/widgets/achievement_labels.dart';
import 'package:pdd_app/presentation/widgets/achievement_award_screen.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/data/sources/profile_preferences.dart';
import 'package:crypto/crypto.dart' as crypto;

import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/config/game_economy.dart';
import 'package:pdd_app/core/config/game_season.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/crossroads_priority_progress.dart';
import 'package:pdd_app/data/models/game_situation.dart';
import 'package:pdd_app/data/models/question.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/data/services/game_leaderboard_service.dart';
import 'package:pdd_app/data/services/game_question_history_service.dart';
import 'package:pdd_app/data/services/city_question_progress_service.dart';
import 'package:pdd_app/data/services/game_runs_service.dart';
import 'package:pdd_app/data/services/progress_sync_service.dart';
import 'package:pdd_app/data/services/review_prompt_service.dart';
import 'package:pdd_app/data/services/sound_effects_service.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';
import 'package:pdd_app/data/services/question_report_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/controllers/game_controller.dart';
import 'package:pdd_app/presentation/screens/game/godot_web_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdd_app/presentation/screens/game/platform/achievement_art.dart';
import 'package:pdd_app/presentation/screens/game/platform/godot_web_frame.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_fuel_widgets.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart';
import 'package:pdd_app/presentation/screens/rating/rating_screen.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_over_dialog.dart';
import 'package:pdd_app/presentation/screens/training/training_screen.dart';
import 'package:pdd_app/presentation/widgets/premium_paywall_sheet.dart';
import 'package:pdd_app/presentation/widgets/pending_payment_recovery.dart';
import 'package:pdd_app/presentation/widgets/result_share.dart';
import 'package:pdd_app/presentation/widgets/app_loading_indicator.dart';

/// «Живой город» on Godot (game_godot/): the game runs on its own native
/// screen (Android: GodotGameActivity in the process `:game`). The ride
/// starts immediately and is charged once; when the
/// player leaves, the app saves the car, books the score, grants the cars
/// earned by the correct answers and shows the result (restart, the run's
/// mistakes, the rating) — the same screens as the WebView game.
///
/// Available only in a build that contains the engine (see
/// scripts/godot_android_assets.sh); elsewhere the app reports that the game is unavailable.
class GodotGame {
  GodotGame._();

  static const _channel = MethodChannel('pdd/godot_game');

  /// Готовит картинки наград для игры (см. `prepareAchievementArt`).
  /// Тесты подменяют её: файловый ввод-вывод не идёт в замороженном времени.
  @visibleForTesting
  static Future<String> Function(Iterable<String> assetKeys) prepareArt =
      prepareAchievementArt;
  static const _bestScoreKey = 'game_best_score';
  static const _seenModelsKey = 'game_seen_models';
  // The tips and the first-drive gas hint.
  static const _tipsSeenKey = 'game_tips_seen';
  static const _firstRunSeenKey = 'game_seen';
  static const _pendingRunKey = 'game_run_pending';
  // Per-game sound preference, preserved after leaving a ride.
  static const _citySoundKey = 'godot_city_sound';
  static const _cityVoiceKey = 'godot_city_voice';
  static const _cityPerfKey = 'godot_city_perf';
  static const _runQuestions = GameState.runQuestions;
  static Future<bool>? _available;
  static Future<bool>? _webAvailable;
  static int _nextRunToken = 0;
  static int? _activeRunToken;

  @visibleForTesting
  static void resetForTest() {
    _available = null;
    _webAvailable = null;
    _activeRunToken = null;
    // This wrapper itself is test-only, and resets all city-bridge state.
    // ignore: invalid_use_of_visible_for_testing_member
    GameQuestionHistoryService.instance.resetForTest();
  }

  /// Android and iOS run the game on their native screens (see ios/Runner/PddGodotGame.mm).
  static bool get _nativeScreen =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static Future<bool> available() {
    if (kIsWeb) {
      return _webAvailable ??= GodotWebFrame.available();
    }
    if (!_nativeScreen) {
      return Future.value(false);
    }
    return _available ??= _channel
        .invokeMethod<bool>('available')
        .timeout(const Duration(seconds: 2), onTimeout: () => false)
        .then((v) => v ?? false)
        .catchError((_) => false);
  }

  /// Starts or resumes a ride immediately; the owned collection is available in pause.
  static Future<void> play(BuildContext context, WidgetRef ref) =>
      _withRun(context, (token) => _play(context, ref, token));

  static Future<void> _withRun(
    BuildContext context,
    Future<void> Function(int token) work,
  ) async {
    if (!context.mounted || _activeRunToken != null) return;
    final token = ++_nextRunToken;
    _activeRunToken = token;
    try {
      await work(token);
    } finally {
      _releaseRun(token);
    }
  }

  static void _releaseRun(int token) {
    // An interactive result can start a fresh run before the preceding dialog
    // future completes. Its older finally must never release the new run.
    if (_activeRunToken == token) _activeRunToken = null;
  }

  static Future<void> _play(
    BuildContext context,
    WidgetRef ref,
    int token,
  ) async {
    HapticFeedbackHelper.tap();
    final account = AuthService.instance.currentUser?.id;
    final progress = ref.read(progressDataSourceProvider);
    final cityProgress = CityQuestionProgressService(
      progress,
      ref.read(questionsDataSourceProvider),
    );
    final lang = Localizations.localeOf(context).languageCode;
    final options = await _prepare(
      context,
      () => _rideOptions(ref, lang: lang),
    );
    if (!context.mounted ||
        options == null ||
        account != AuthService.instance.currentUser?.id) {
      return;
    }
    if (options['can_start'] != true) {
      _releaseRun(token);
      await PremiumPaywallSheet.show(context, source: 'game_fuel_limit');
      return;
    }
    final safe = _safeArea(context);
    final sessionRunId = GameLeaderboardService.newRunId();
    String? json;
    try {
      json = await _start(context, ref, [
        '--lang=$lang',
        '--text-scale=${MediaQuery.textScalerOf(context).scale(14) / 14}',
        Theme.of(context).brightness == Brightness.dark ? '--dark' : '--light',
        ...safe,
        '--ride-options=${jsonEncode(options)}',
        if (const bool.fromEnvironment('GAME_DEBUG') &&
            options['debug_perf'] == true)
          '--perf',
        if (const bool.fromEnvironment('GAME_DEBUG')) '--debug-menu',
      ]);
    } on PlatformException {
      json = null;
    }
    if (json == null) return;
    final decoded = jsonDecode(json);
    if (decoded is! Map) return;
    // History is persistent game data, even if its launching route was closed.
    // It does not access WidgetRef, so it can complete without a mounted UI.
    final historyLoading = context.mounted
        ? AppLoadingOverlay.show(context, label: appL10n.gameReturning)
        : null;
    try {
      if (historyLoading != null) await WidgetsBinding.instance.endOfFrame;
      if (account != AuthService.instance.currentUser?.id) return;
      await GameQuestionHistoryService.instance.recordSnapshot(
        decoded['question_history'],
      );
      await cityProgress.importSummary(decoded);
      final previous = decoded['city_runs'];
      for (final visit in [
        ...(previous is List ? previous : const []),
        decoded,
      ].whereType<Map>()) {
        await GameGarageService.instance.recordMileage(
          account,
          visit['mileage_id'],
          visit['mileage_mm'],
        );
      }
    } finally {
      historyLoading?.close();
    }
    if (!context.mounted || account != AuthService.instance.currentUser?.id) {
      return;
    }
    ref.read(appDataRefreshProvider.notifier).state++;
    final summary = decoded.cast<String, dynamic>();
    final previous = summary['city_runs'];
    var freshRunIndex = 0;
    if (previous is List) {
      for (final run in previous.whereType<Map>()) {
        if (!context.mounted ||
            account != AuthService.instance.currentUser?.id) {
          return;
        }
        final map = run.cast<String, dynamic>();
        final isFresh = map['run_started'] == true && map['resumed'] != true;
        await _afterGame(
          context,
          ref,
          map,
          token,
          sessionRunId: sessionRunId,
          freshRunIndex: isFresh ? freshRunIndex++ : freshRunIndex,
        );
      }
    }
    if (!context.mounted || account != AuthService.instance.currentUser?.id) {
      return;
    }
    final summaryFresh =
        summary['run_started'] == true && summary['resumed'] != true;
    await _afterGame(
      context,
      ref,
      summary,
      token,
      sessionRunId: sessionRunId,
      freshRunIndex: summaryFresh ? freshRunIndex : 0,
    );
    if (!context.mounted || account != AuthService.instance.currentUser?.id) {
      return;
    }
    if (summary['result_action'] == 'ranking') {
      await RatingScreen.show(context);
    } else if (summary['result_action'] == 'mistakes') {
      await reviewMistakes(context, ref, [
        for (final id in summary['mistakes'] as List? ?? const [])
          _situationOf('$id'),
      ]);
    } else if (summary['result_action'] == 'premium') {
      _releaseRun(token);
      await PremiumPaywallSheet.show(context, source: 'game_result');
    }
  }

  /// Plays the 3D Regulator mini-game on Godot.
  static Future<void> playRegulator(BuildContext context, WidgetRef ref) =>
      _withRun(context, (_) => _playRegulator(context, ref));

  static Future<void> _playRegulator(
    BuildContext context,
    WidgetRef ref,
  ) async {
    HapticFeedbackHelper.tap();
    final lang = Localizations.localeOf(context).languageCode;
    final account = AuthService.instance.currentUser?.id;
    final premium = ref.read(isPremiumProvider);
    final car = await _prepare(
      context,
      () => GameGarageService.instance.selection(premium: premium),
    );
    if (!context.mounted ||
        car == null ||
        account != AuthService.instance.currentUser?.id) {
      return;
    }
    final paintHex = _hex(gamePaintColors[car.paint]!);
    final safe = _safeArea(context);
    String? json;
    try {
      json = await _start(context, ref, [
        '--regulator',
        '--text-scale=${MediaQuery.textScalerOf(context).scale(14) / 14}',
        '--best-score=${ref.read(trafficControllerProgressProvider).bestScore}',
        '--session-id=${GameLeaderboardService.newRunId()}',
        '--economy=${jsonEncode({'seconds': GameEconomy.miniGameSeconds, 'lives': GameEconomy.miniGameLives, 'maxScore': GameEconomy.maxRunScore, 'base': GameEconomy.regulator(1), 'step': GameEconomy.regulator(2) - GameEconomy.regulator(1), 'bonusCap': 4})}',
        if (!HapticFeedbackHelper.enabled) '--no-haptics',
        '--lang=$lang',
        Theme.of(context).brightness == Brightness.dark ? '--dark' : '--light',
        ...safe,
        '--vehicle=${car.id}',
        '--paint=$paintHex',
        if (car.paint == GameGarageService.leopard) '--leopard',
        if (!SoundEffectsService.instance.isEnabled) '--mute',
      ]);
    } on PlatformException {
      json = null;
    }
    if (json == null) return;
    final decoded = jsonDecode(json);
    if (decoded is! Map) return;
    final map = decoded.cast<String, dynamic>();
    await _recordMiniGameMileage(account, map);
    if (!context.mounted || account != AuthService.instance.currentUser?.id) {
      return;
    }
    // A single native screen can contain several restarted rounds. Book each
    // round separately, including an unfinished round left with system Back.
    final loading = AppLoadingOverlay.show(
      context,
      label: appL10n.gameReturning,
    );
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || account != AuthService.instance.currentUser?.id) {
        return;
      }
      final progress = ref.read(trafficControllerProgressProvider.notifier);
      final runs = map['runs'] is List ? map['runs'] as List : [map];
      final seen = <String>{};
      final rankingSubmissions = <Future<int?>>[];
      var changed = false;
      for (final run in runs.whereType<Map>()) {
        final id =
            run['id'] as String? ?? GameLeaderboardService.localEventId();
        if (!seen.add(id)) continue;
        final solved = ((run['solved'] as num?)?.toInt() ?? 0).clamp(0, 10000);
        final wrong = ((run['wrong'] as num?)?.toInt() ?? 0).clamp(0, 10000);
        if (solved + wrong == 0) continue;
        if (map['usage_tracking'] != 1) {
          UsageReporter.track(UsageFeature.trafficController);
        }
        final score = GameEconomy.rankedScore(
          (run['score'] as num?)?.toInt() ?? 0,
          correct: solved,
          wrong: wrong,
        );
        final combo = ((run['combo'] as num?)?.toInt() ?? 0).clamp(0, solved);
        final submission = GameLeaderboardService.instance.submitRun(
          score,
          runId: id,
          mode: 'regulator',
        );
        if (map['result_action'] == 'ranking') {
          rankingSubmissions.add(submission);
        } else {
          unawaited(submission);
        }
        await progress.recordGameResult(
          score: score,
          combo: combo,
          solved: solved,
        );
        changed = true;
      }
      if (rankingSubmissions.isNotEmpty) await Future.wait(rankingSubmissions);
      if (changed) unawaited(ProgressSyncService.instance.syncWithServer());
    } finally {
      loading.close();
    }
    if (context.mounted && map['result_action'] == 'ranking') {
      await RatingScreen.show(context);
    }
  }

  /// Plays the 3D Crossroads Priority mini-game on Godot.
  static Future<void> playCrossroads(BuildContext context, WidgetRef ref) =>
      _withRun(
        context,
        (_) => _playCrossroads(
          context,
          ref,
          flag: '--crossroads',
          progressProvider: crossroadsPriorityProgressProvider,
          feature: UsageFeature.crossroads,
          economy: {
            'seconds': GameEconomy.miniGameSeconds,
            'lives': GameEconomy.miniGameLives,
            'maxScore': GameEconomy.maxRunScore,
            'base': GameEconomy.crossroads(1),
            'step': GameEconomy.crossroads(2) - GameEconomy.crossroads(1),
            'bonusCap': 5,
          },
        ),
      );

  /// Plays the 3D «Парковка» mini-game on Godot (same flow as the crossroads).
  static Future<void> playParking(BuildContext context, WidgetRef ref) {
    final data = ref.read(progressDataSourceProvider);
    return _withRun(
      context,
      (_) => _playCrossroads(
        context,
        ref,
        flag: '--parking',
        progressProvider: parkingProgressProvider,
        feature: UsageFeature.parking,
        economy: {'maxScore': GameEconomy.maxRunScore},
        // Звёзды уровней: игра показывает их в списке уровней и возвращает
        // обновлённый список в итоге сеанса.
        extraArgs: ['--stars=${data.getParkingStars().join(',')}'],
        onSummary: (summary) async {
          final stars = summary['stars'];
          if (stars is! List) return;
          await data.saveParkingStars([
            for (final value in stars) value is num ? value.toInt() : 0,
          ]);
        },
      ),
    );
  }

  /// Plays the 3D «Драйв» arcade road game on Godot.
  static Future<void> playDrive(BuildContext context, WidgetRef ref) =>
      _withRun(
        context,
        (_) => _playCrossroads(
          context,
          ref,
          flag: '--drive',
          progressProvider: driveProgressProvider,
          feature: UsageFeature.drive,
          economy: {'maxScore': GameEconomy.maxRunScore},
          extraArgs: [
            if (const bool.fromEnvironment('GAME_DEBUG')) '--drive-debug',
          ],
        ),
      );

  static Future<void> _playCrossroads(
    BuildContext context,
    WidgetRef ref, {
    required String flag,
    required StateNotifierProvider<
      CrossroadsPriorityProgressController,
      CrossroadsPriorityProgress
    >
    progressProvider,
    required UsageFeature feature,
    required Map<String, Object> economy,
    List<String> extraArgs = const [],
    Future<void> Function(Map<String, dynamic> summary)? onSummary,
  }) async {
    HapticFeedbackHelper.tap();
    final lang = Localizations.localeOf(context).languageCode;
    final account = AuthService.instance.currentUser?.id;
    final premium = ref.read(isPremiumProvider);
    final car = await _prepare(
      context,
      () => GameGarageService.instance.selection(premium: premium),
    );
    if (!context.mounted ||
        car == null ||
        account != AuthService.instance.currentUser?.id) {
      return;
    }
    final paintHex = _hex(gamePaintColors[car.paint]!);
    final safe = _safeArea(context);
    String? json;
    try {
      json = await _start(context, ref, [
        flag,
        '--text-scale=${MediaQuery.textScalerOf(context).scale(14) / 14}',
        '--best-score=${ref.read(progressProvider).bestScore}',
        '--session-id=${GameLeaderboardService.newRunId()}',
        '--economy=${jsonEncode(economy)}',
        ...extraArgs,
        if (!HapticFeedbackHelper.enabled) '--no-haptics',
        '--lang=$lang',
        Theme.of(context).brightness == Brightness.dark ? '--dark' : '--light',
        ...safe,
        '--vehicle=${car.id}',
        '--paint=$paintHex',
        if (car.paint == GameGarageService.leopard) '--leopard',
        if (!SoundEffectsService.instance.isEnabled) '--mute',
      ]);
    } on PlatformException {
      json = null;
    }
    if (json == null) return;
    final decoded = jsonDecode(json);
    if (decoded is! Map) return;
    final map = decoded.cast<String, dynamic>();
    await _recordMiniGameMileage(account, map);
    await onSummary?.call(map);
    if (!context.mounted || account != AuthService.instance.currentUser?.id) {
      return;
    }
    final loading = AppLoadingOverlay.show(
      context,
      label: appL10n.gameReturning,
    );
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || account != AuthService.instance.currentUser?.id) {
        return;
      }
      final progress = ref.read(progressProvider.notifier);
      final runs = map['runs'] is List ? map['runs'] as List : [map];
      final seen = <String>{};
      final rankingSubmissions = <Future<int?>>[];
      var changed = false;
      for (final run in runs.whereType<Map>()) {
        final id =
            run['id'] as String? ?? GameLeaderboardService.localEventId();
        if (!seen.add(id)) continue;
        final solved = ((run['solved'] as num?)?.toInt() ?? 0).clamp(0, 10000);
        final wrong = ((run['wrong'] as num?)?.toInt() ?? 0).clamp(0, 10000);
        if (solved + wrong == 0) continue;
        if (map['usage_tracking'] != 1) UsageReporter.track(feature);
        final score = GameEconomy.rankedScore(
          (run['score'] as num?)?.toInt() ?? 0,
          correct: solved,
          wrong: wrong,
        );
        final combo = ((run['combo'] as num?)?.toInt() ?? 0).clamp(0, solved);
        final submission = GameLeaderboardService.instance.submitRun(
          score,
          runId: id,
          mode: switch (flag) {
            '--parking' => 'parking',
            '--drive' => 'drive',
            _ => 'crossroads',
          },
        );
        if (map['result_action'] == 'ranking') {
          rankingSubmissions.add(submission);
        } else {
          unawaited(submission);
        }
        await progress.recordGameResult(
          score: score,
          combo: combo,
          solved: solved,
        );
        changed = true;
      }
      if (rankingSubmissions.isNotEmpty) await Future.wait(rankingSubmissions);
      if (changed) unawaited(ProgressSyncService.instance.syncWithServer());
    } finally {
      loading.close();
    }
    if (context.mounted && map['result_action'] == 'ranking') {
      await RatingScreen.show(context);
    }
  }

  static Future<void> _recordMiniGameMileage(
    String? account,
    Map<String, dynamic> summary,
  ) async {
    final runs = summary['runs'];
    if (runs is! List) return;
    for (final run in runs.whereType<Map>()) {
      await GameGarageService.instance.recordMileage(
        account,
        run['id'],
        run['mileage_mm'],
      );
    }
  }

  /// Plays the 3D Violator mini-game on Godot.
  static Future<void> playViolator(BuildContext context, WidgetRef ref) =>
      _withRun(context, (_) => _playViolator(context, ref));

  static Future<void> _playViolator(BuildContext context, WidgetRef ref) async {
    HapticFeedbackHelper.tap();
    final lang = Localizations.localeOf(context).languageCode;
    final account = AuthService.instance.currentUser?.id;
    final premium = ref.read(isPremiumProvider);
    final car = await _prepare(
      context,
      () => GameGarageService.instance.selection(premium: premium),
    );
    if (!context.mounted ||
        car == null ||
        account != AuthService.instance.currentUser?.id) {
      return;
    }
    final paintHex = _hex(gamePaintColors[car.paint]!);
    final safe = _safeArea(context);
    String? json;
    try {
      json = await _start(context, ref, [
        '--violator',
        '--text-scale=${MediaQuery.textScalerOf(context).scale(14) / 14}',
        '--best-score=${ref.read(violatorProgressProvider).bestScore}',
        '--session-id=${GameLeaderboardService.newRunId()}',
        '--economy=${jsonEncode({'seconds': GameEconomy.violatorSeconds, 'lives': GameEconomy.miniGameLives, 'maxScore': GameEconomy.maxRunScore, 'base': 50, 'step': 5, 'bonusCap': 5})}',
        if (!HapticFeedbackHelper.enabled) '--no-haptics',
        '--lang=$lang',
        Theme.of(context).brightness == Brightness.dark ? '--dark' : '--light',
        ...safe,
        '--vehicle=${car.id}',
        '--paint=$paintHex',
        if (car.paint == GameGarageService.leopard) '--leopard',
        if (!SoundEffectsService.instance.isEnabled) '--mute',
      ]);
    } on PlatformException {
      json = null;
    }
    if (json == null) return;
    final decoded = jsonDecode(json);
    if (decoded is! Map || !context.mounted) return;
    final map = decoded.cast<String, dynamic>();
    final loading = AppLoadingOverlay.show(
      context,
      label: appL10n.gameReturning,
    );
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || account != AuthService.instance.currentUser?.id) {
        return;
      }
      final progress = ref.read(violatorProgressProvider.notifier);
      // The first usage-capable Godot packs did not track Violator yet.
      // Their generic usage_tracking flag cannot describe this mode.
      final trackedFeatures = map['usage_tracking_features'];
      final tracksViolator =
          trackedFeatures is List &&
          trackedFeatures.contains(UsageFeature.violator.key);
      final runs = map['runs'] is List ? map['runs'] as List : [map];
      final seen = <String>{};
      final rankingSubmissions = <Future<int?>>[];
      var changed = false;
      for (final run in runs.whereType<Map>()) {
        final id =
            run['id'] as String? ?? GameLeaderboardService.localEventId();
        if (!seen.add(id)) continue;
        final solved = ((run['solved'] as num?)?.toInt() ?? 0).clamp(0, 10000);
        final wrong = ((run['wrong'] as num?)?.toInt() ?? 0).clamp(0, 10000);
        if (solved + wrong == 0) continue;
        if (!tracksViolator) UsageReporter.track(UsageFeature.violator);
        // The local record is the actual game score. Only the weekly award
        // uses the common per-run ceiling.
        final rawScore = ((run['score'] as num?)?.toInt() ?? 0).clamp(
          0,
          1000000,
        );
        final score = GameEconomy.rankedScore(
          rawScore,
          correct: solved,
          wrong: wrong,
        );
        final combo = ((run['combo'] as num?)?.toInt() ?? 0).clamp(0, solved);
        final submission = GameLeaderboardService.instance.submitRun(
          score,
          runId: id,
          mode: 'violator',
        );
        if (map['result_action'] == 'ranking') {
          rankingSubmissions.add(submission);
        } else {
          unawaited(submission);
        }
        await progress.recordGameResult(
          score: solved > 0 ? rawScore : 0,
          combo: combo,
          solved: solved,
        );
        changed = true;
      }
      if (rankingSubmissions.isNotEmpty) await Future.wait(rankingSubmissions);
      if (changed) unawaited(ProgressSyncService.instance.syncWithServer());
    } finally {
      loading.close();
    }
    if (context.mounted && map['result_action'] == 'ranking') {
      await RatingScreen.show(context);
    }
  }

  /// Opens the game and waits for its summary (JSON), null if it did not end
  /// with one. Android and iOS: the native screen; web: the game's route.
  /// The layout the app measures, in dp: the status and navigation bars (the engine does not report the
  /// status bar on Android, so the game would draw its top bar under it) and the screen width, which
  /// sets the game's dp scale (Ui.dp) so its sizes are the app's sizes.
  static List<String> _safeArea(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final width = MediaQuery.sizeOf(context).width;
    return [
      '--safe-top=${padding.top.toStringAsFixed(1)}',
      '--safe-bottom=${padding.bottom.toStringAsFixed(1)}',
      '--screen-dp=${width.toStringAsFixed(1)}',
    ];
  }

  static Future<T?> _prepare<T>(
    BuildContext context,
    Future<T> Function() work, {
    String? label,
  }) async {
    if (!context.mounted) return null;
    final loading = AppLoadingOverlay.show(
      context,
      label: label ?? appL10n.gameLoading,
    );
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return null;
      return await work();
    } finally {
      loading.close();
    }
  }

  static Future<String?> _start(
    BuildContext context,
    WidgetRef ref,
    List<String> args,
  ) async {
    final overlay = AppLoadingOverlay.show(context, label: appL10n.gameLoading);
    final auth = AuthService.instance;
    final account = auth.currentUser?.id;
    final revision = auth.accountRevision;
    bool current() =>
        auth.currentUser?.id == account && auth.accountRevision == revision;
    final started = DateTime.now();
    final voice = GameVoiceService();
    try {
      final awards = ref.read(achievementAwardServiceProvider);
      await awards.prepare();
      if (!context.mounted || !current()) {
        overlay.close();
        return null;
      }
      List<AchievementProgress> snapshots = const [];
      Map<String, int> receipts = const {};
      try {
        snapshots = await awards.load();
        receipts = await awards.receipts();
      } catch (_) {}
      if (!context.mounted || !current()) {
        overlay.close();
        return null;
      }
      final awardGame = args.contains('--regulator')
          ? 'trafficController'
          : args.any(
              (a) => [
                '--crossroads',
                '--parking',
                '--violator',
                '--drive',
              ].contains(a),
            )
          ? ''
          : 'game';
      var art = '';
      try {
        art = await prepareArt(nativeAwardArt(snapshots, receipts, awardGame));
      } catch (_) {}
      if (!context.mounted || !current()) {
        overlay.close();
        return null;
      }
      final gamePrefs = await _prefs();
      final player = account == null ? 'guest' : 'user:$account';
      final slot = gamePrefs?.nativeGameSuffix(account) ?? '';
      final profileId = crypto.sha256.convert(utf8.encode('$player$slot'));
      final awardData = {
        'streak': await awards.nativeStreak(started),
        'sound': SoundEffectsService.instance.isEnabled,
        'session': GameLeaderboardService.localEventId(),
        'game': awardGame,
        // Папка (или адрес) с картинками `<id>_<level>.webp` для наград.
        'art': art,
        'shown': receipts,
        'items': [
          for (final a in snapshots)
            {
              'id': a.id.name,
              'value': a.value,
              'levels': a.levels,
              'title': achievementTitle(a.id),
              'description': achievementDescription(a.id),
              'labels': [
                for (var level = 1; level <= a.levels.length; level++)
                  appL10n.achievementLevelFormat(level, a.levels.length),
              ],
            },
        ],
      };
      if (!context.mounted || !current()) {
        overlay.close();
        return null;
      }
      args = GameSeason.launchArguments(args, DateTime.now());
      args = [
        ...args,
        '--shared-question-voice',
        '--usage-session=${GameLeaderboardService.localEventId()}',
        '--profile-id=$profileId',
        '--achievement-awards=${jsonEncode(awardData)}',
        '--loading-label=${appL10n.gameLoading}',
        '--returning-label=${appL10n.gameReturning}',
        if (MediaQuery.disableAnimationsOf(context)) '--reduce-motion',
        if (const bool.fromEnvironment('GAME_DEBUG')) '--loader-profile',
      ];
      if (!kIsWeb) {
        _channel.setMethodCallHandler((call) async {
          if (!current()) return null;
          if (call.method == 'gameVoiceActive' && call.arguments is bool) {
            await voice.setHostActive(call.arguments as bool);
            return null;
          }
          if (call.method == 'gameEvent' && call.arguments is String) {
            try {
              final event = jsonDecode(call.arguments as String);
              if (event is Map) {
                await UsageReporter.instance.recordGameEvent(event);
              }
            } catch (_) {}
            return null;
          }
          if (call.method == 'reportQuestion' && call.arguments is String) {
            try {
              final report = jsonDecode(call.arguments as String);
              if (report is Map<String, dynamic>) {
                if (report['request_kind'] == 'voice_audio') {
                  return jsonEncode(await voice.apply(report));
                }
                if (report['request_kind'] == 'voice_premium' ||
                    report['request_kind'] == 'garage_premium') {
                  overlay.setVisible(false);
                  return jsonEncode(
                    await _requestPausePremium(context, ref, report),
                  );
                }
                return await QuestionReportService.sendGameReport(report);
              }
            } catch (_) {}
            return false;
          }
          if (call.method != 'loading' || call.arguments is! Map) return null;
          final data = call.arguments as Map;
          overlay.setVisible(
            data['visible'] == true,
            label: data['phase'] == 'returning'
                ? appL10n.gameReturning
                : appL10n.gameLoading,
          );
          // UIKit can reveal/hide its window only after this Flutter frame.
          await WidgetsBinding.instance.endOfFrame;
          return null;
        });
      }
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || !current()) return null;
      final String? result;
      if (kIsWeb) {
        // The web route owns its own loading surface above the iframe.
        overlay.close();
        result = await Navigator.of(context).push<String>(
          GodotWebScreen.route(
            args: args,
            onPremium: (request) => _requestPausePremium(context, ref, request),
          ),
        );
      } else {
        result = await _channel.invokeMethod<String>('start', {'args': args});
      }
      if (context.mounted) {
        overlay.setVisible(true, label: appL10n.gameReturning);
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!current()) return null;
      if (result != null) {
        try {
          final summary = jsonDecode(result);
          if (summary is Map && summary.isNotEmpty) {
            await UsageReporter.instance.recordGameSummary(summary);
            await awards.recordNativeActivity(summary, started);
          }
          final shown = summary is Map ? summary['achievement_awards'] : null;
          if (shown is Map) {
            for (final id in AchievementId.values) {
              final level = shown[id.name];
              if (level is num) {
                await awards.acknowledge(id, level.toInt().clamp(0, 4));
              }
            }
          }
        } catch (_) {}
      }
      return current() ? result : null;
    } finally {
      await voice.dispose();
      if (!kIsWeb) {
        _channel.setMethodCallHandler(null);
      }
      overlay.close();
    }
  }

  /// The native engine remains paused while Flutter presents its normal paywall.
  /// Recheck the authoritative entitlement after closing, including external SBP.
  static Future<Map<String, dynamic>> _requestPausePremium(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> request,
  ) async {
    if (!context.mounted) return {};
    final garageRequest = request['request_kind'] == 'garage_premium';
    final model = request['model'];
    if (garageRequest &&
        (model is! String || !GameGarageService.vehicleIds.contains(model))) {
      return {};
    }
    final account = AuthService.instance.currentUser?.id;
    bool sameAccount() =>
        context.mounted && AuthService.instance.currentUser?.id == account;
    if (!ref.read(isPremiumProvider)) {
      final result = garageRequest
          ? await showGaragePaywall(context, model as String)
          : await PremiumPaywallSheet.show(
              context,
              lockedFeature: appL10n.voicePremiumRequired,
              source: 'game_voice',
            );
      if (result == false && !kIsWeb) {
        await PendingPaymentRecovery.waitForForeground();
        if (!context.mounted ||
            AuthService.instance.currentUser?.id != account) {
          return {};
        }
        await PendingPaymentRecovery.instance.recover(context);
      }
    }
    if (!sameAccount()) return {};
    final premium = ref.read(isPremiumProvider);
    final settings = ref.read(appSettingsProvider);
    if (premium && !garageRequest) {
      await (await _prefs())?.setBool(_cityVoiceKey, true);
    }
    final garage = GameGarageService.instance;
    final selection = premium
        ? await garage.loadSelection(premium: true)
        : null;
    final seen = premium ? await _seenModels() : null;
    if (!sameAccount()) return {};
    final active = ref.read(isPremiumProvider);
    return {
      'voice_premium': active,
      if (!garageRequest) ...{
        'voice': active,
        'voice_available': [
          'ru',
          'en',
          'kk',
        ].contains(settings.effectiveLanguageCode),
        'voice_speed': settings.voiceSpeed,
      },
      'voice_expires_at':
          (ref.read(premiumServiceProvider).expiresAt?.millisecondsSinceEpoch ??
              0) /
          1000.0,
      if (selection != null && active) ...{
        'garage_premium': true,
        ..._garageCatalog(
          selection,
          garage.availablePaints(premium: active),
          seen,
        ),
      },
    };
  }

  static Map<String, dynamic> _garageCatalog(
    GameGarageSelection selection,
    List<String> unlockedPaints,
    Set<String>? seen,
  ) {
    final unlockedRating = [
      for (final paint in GameGarageService.ratingPaints)
        if (unlockedPaints.contains(paint)) paint,
    ];
    return {
      'garage_palette': [
        for (final paint in [...GameGarageService.allPaints, ...unlockedRating])
          {
            'paint': paint,
            'name': gamePaintName(paint),
            'hex': _hex(gamePaintColors[paint]!),
            'locked': !unlockedPaints.contains(paint),
          },
      ],
      'cars': [
        for (final id in GameGarageService.catalogModels)
          {
            'id': id,
            'name': gameCarName(id),
            'locked': !selection.modelPaints.containsKey(id),
            'premium_only': GameGarageService.premiumModels.contains(id),
            'selected_paint':
                selection.savedModelPaints[id] ??
                GameGarageService.starter.paint,
            'new':
                selection.modelPaints.containsKey(id) &&
                seen != null &&
                !seen.contains(id),
          },
      ],
    };
  }

  /// The complete catalogue and current access for immediate start and pause.
  static Future<Map<String, dynamic>> _rideOptions(
    WidgetRef ref, {
    required String lang,
  }) async {
    final premium = ref.read(isPremiumProvider);
    final settings = await ref
        .read(progressDataSourceProvider)
        .loadAppSettings();
    final garage = GameGarageService.instance;
    await garage.load();
    await GameRunsService.instance.load();
    final runs = GameRunsService.instance.refresh();
    final unlimited = premium || GameRunsService.instance.hasFuelBoost();
    final seen = await _seenModels();
    final prefs = await _prefs();
    final selection = await garage.loadSelection(
      premium: premium,
      repair: true,
    );
    final pending = await _pendingRun();
    final nextReward = garage.nextReward;
    final target =
        nextReward?.threshold ?? GameGarageService.rewards.last.threshold;
    final voiceAvailable = ['ru', 'en', 'kk'].contains(lang);
    final voice = prefs?.getBool(_cityVoiceKey) ?? settings.voiceEnabled;
    return {
      ..._garageCatalog(
        selection,
        garage.availablePaints(premium: premium),
        seen,
      ),
      'selected': selection.car.toJson(),
      'mileage_visit': GameGarageService.newVisitId(),
      'garage_correct': garage.correctTotal,
      'garage_premium': premium,
      'achievement': {
        'title': appL10n.gameAchievementsTitle,
        'hint': appL10n.gameAchievementsHint,
        'count': appL10n.gameAchievementCount(garage.correctTotal, target),
        'progress': appL10n.gameAchievementProgress(
          garage.correctTotal,
          target,
        ),
        'next': nextReward == null
            ? appL10n.gameAchievementsComplete
            : gameRewardName(nextReward),
        'complete': nextReward == null,
        'fraction': gameAchievementFraction(garage),
      },
      'reward_list': [
        for (final reward in GameGarageService.rewards)
          {
            'title': gameRewardName(reward),
            'progress': appL10n.gameAchievementProgress(
              garage.correctTotal.clamp(0, reward.threshold),
              reward.threshold,
            ),
            'unlocked': garage.hasReward(reward),
            'threshold': reward.threshold,
            if (reward.model != null) 'model': reward.model,
            if (reward.paint != null) 'paint': reward.paint,
          },
      ],
      'reward_models': [
        for (final id in GameGarageService.models)
          {'id': id, 'name': gameCarName(id), 'new': true},
      ],
      'reward_paints': [
        for (final paint in GameGarageService.paints)
          {
            'paint': paint,
            'name': gamePaintName(paint),
            'hex': _hex(gamePaintColors[paint]!),
          },
      ],
      'record': prefs?.getInt(_bestScoreKey) ?? 0,
      'tips': !(prefs?.containsKey(_tipsSeenKey) ?? false),
      // The app's own switches: sound effects and the vibration.
      'sound':
          prefs?.getBool(_citySoundKey) ??
          SoundEffectsService.instance.isEnabled,
      'haptics': HapticFeedbackHelper.enabled,
      'voice': premium && voiceAvailable && voice,
      'voice_available': voiceAvailable,
      'voice_premium': premium,
      'voice_speed': settings.voiceSpeed,
      'voice_expires_at':
          (ref.read(premiumServiceProvider).expiresAt?.millisecondsSinceEpoch ??
              0) /
          1000.0,
      if (const bool.fromEnvironment('GAME_DEBUG'))
        'debug_perf': prefs?.getBool(_cityPerfKey) ?? false,
      'unlimited': unlimited,
      'available_runs': runs,
      'can_start': GameRunsService.canRide(premium: unlimited, runs: runs),
      if (prefs != null && prefs.prefix.isNotEmpty)
        'history_slot': crypto.sha256
            .convert(
              utf8.encode(
                prefs.prefix +
                    prefs.nativeGameSuffix(
                      AuthService.instance.currentUser?.id,
                    ),
              ),
            )
            .toString(),
      'question_history': await GameQuestionHistoryService.instance.load(),
      if (pending != null) 'resume': pending.toJson(),
      'texts': {
        'start': appL10n.gameLobbyStart,
        'new': appL10n.gameLobbyNewCar,
        'colour': appL10n.gameLobbyColour,
        'record': appL10n.gameBestScoreLabel,
        'runs': unlimited
            ? appL10n.gameRunsUnlimitedPill
            : appL10n.gameRunsPill(runs, GameRunsService.maxRuns),
        if (pending != null) 'resume': appL10n.gameLobbyContinue,
        if (pending != null)
          'resume_text': appL10n.gameLobbyProgress(
            pending.answered,
            _runQuestions,
          ),
        'no_runs': appL10n.gameRunsNextIn(
          gameFuelCountdown(GameRunsService.instance.nextRefillAt),
        ),
      },
      'lang': lang,
    };
  }

  static String _hex(Color c) {
    String channel(double v) =>
        (v * 255).round().toRadixString(16).padLeft(2, '0');
    return '#${channel(c.r)}${channel(c.g)}${channel(c.b)}'.toUpperCase();
  }

  static Future<ProfilePreferences?> _prefs() async {
    try {
      return await ProfilePreferences.current();
    } catch (_) {
      return null;
    }
  }

  /// Models already driven; null: never recorded, so no «НОВАЯ» badge.
  static Future<Set<String>?> _seenModels() async {
    final list = (await _prefs())?.getStringList(_seenModelsKey);
    return list?.toSet();
  }

  /// The result of one visit to the game: the car is kept; a run that began is
  /// charged once (a resumed one is not); the progress is booked as it goes; a run
  /// left in the middle is kept for «Продолжить заезд», a finished one shows its result.
  static Future<void> _afterGame(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> summary,
    int token, {
    String? sessionRunId,
    int freshRunIndex = 0,
  }) async {
    final owner = ProfilePreferences.owner;
    final loading = AppLoadingOverlay.show(
      context,
      label: appL10n.gameReturning,
    );
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || owner != ProfilePreferences.owner) return;
      final premium = ref.read(isPremiumProvider);
      final debugPerf = summary['debug_perf'];
      if (const bool.fromEnvironment('GAME_DEBUG') && debugPerf is bool) {
        await (await _prefs())?.setBool(_cityPerfKey, debugPerf);
      }
      final sound = summary['sound'];
      if (sound is bool) {
        await (await _prefs())?.setBool(_citySoundKey, sound);
      }
      final voice = summary['voice'];
      if (premium && voice is bool && summary['voice_available'] == true) {
        await (await _prefs())?.setBool(_cityVoiceKey, voice);
      }
      final voiceSpeed = summary['voice_speed'];
      if (premium && voiceSpeed is num && context.mounted) {
        await ref
            .read(appSettingsProvider.notifier)
            .setVoiceSpeed(voiceSpeed.toDouble());
      }
      final car = GameCar.fromJson(summary['car']);
      final rawPaints = summary['paint_changes'];
      final paintChanges = rawPaints is Map
          ? {
              for (final entry in rawPaints.entries)
                if (entry.key is String && entry.value is String)
                  entry.key as String: entry.value as String,
            }
          : null;
      if (owner != ProfilePreferences.owner) return;
      if (summary['tips_seen'] == true) {
        await _rememberTips();
      }
      if (summary['run_started'] != true) {
        if (car != null) {
          await _saveVehicle(car, premium: premium, paintChanges: paintChanges);
        }
        return;
      }

      final resumed = summary['resumed'] == true;
      final finished = summary['finished'] == true;
      final pending = await _pendingRun();
      if (owner != ProfilePreferences.owner) return;
      if (!resumed) {
        // The run is charged now: it began. Free players pay one run; premium or fuel boost is unlimited.
        if (!premium && !GameRunsService.instance.hasFuelBoost()) {
          await GameRunsService.instance.consume();
        }
        if (summary['usage_tracking'] != 1) {
          UsageReporter.track(UsageFeature.game);
        }
      }
      if (owner != ProfilePreferences.owner) return;
      if (car != null) await _markDriven(car.id);

      final correct = (summary['correct'] as num?)?.toInt() ?? 0;
      final score = (summary['score'] as num?)?.toInt() ?? 0;
      // Only what this visit added: the earlier visits of a resumed run were booked then.
      final previous = resumed ? pending : null;
      final bookedCorrect = previous?.correct ?? 0;
      final ranking = cityRankingWindow(
        previousId: previous?.runId,
        previousScore: previous?.score ?? 0,
        previousBase: previous?.rankingBase ?? 0,
        sessionId: sessionRunId ?? GameLeaderboardService.localEventId(),
        freshRunIndex: freshRunIndex,
        now: DateTime.now(),
      );
      final runId = ranking.runId;
      final bookedBefore = ranking.renewed
          ? ranking.base
          : previous?.bookedScore ?? 0;
      final best = await _bestScore();
      if (owner != ProfilePreferences.owner) return;
      final record = score > 0 && score > best;
      final booked = await _book(
        runId: runId,
        score: score,
        rankingBase: ranking.base,
        delta: score - bookedBefore,
        newRun: !resumed || ranking.renewed,
        record: record,
      );

      if (owner != ProfilePreferences.owner) return;
      final deltaCorrect = (correct - bookedCorrect).clamp(0, 10000);
      final unlocked = await GameGarageService.instance.recordCorrectAnswers(
        deltaCorrect,
      );
      if (owner != ProfilePreferences.owner) return;
      if (car != null) {
        await _saveVehicle(car, premium: premium, paintChanges: paintChanges);
      }
      if (owner != ProfilePreferences.owner) return;
      if (deltaCorrect > 0) {
        ProgressSyncService.instance.scheduleSync();
      }
      // Keep the booked answer count before any dialog can interrupt this visit.
      if (finished) {
        await _clearPendingRun();
      } else {
        await _keepPendingRun(
          summary,
          runId: runId,
          score: score,
          bookedScore: booked ? score : bookedBefore,
          rankingBase: ranking.base,
          correct: correct,
        );
      }
      if (!context.mounted) return;
      loading.close();
      if (!premium) {
        // Only fully presented in-game banners are acknowledged. A reward still
        // waiting in the queue when the ride closes keeps the reveal fallback.
        final notifiedRewards = summary['notified_rewards'] is List
            ? (summary['notified_rewards'] as List).whereType<String>().toSet()
            : const <String>{};
        for (final reward in unlocked) {
          final id = reward.isModel
              ? 'model:${reward.model}'
              : 'paint:${reward.paint}';
          if (notifiedRewards.contains(id)) continue;
          await _showReveal(context, reward);
          if (!context.mounted) return;
        }
      }

      // Left before the last question: the run waits for «Продолжить».
      if (!finished) return;
      if (!context.mounted) return;
      if (summary['native_result'] != true) {
        await showCompletionAchievementAwards(
          context,
          ref.read(achievementAwardServiceProvider),
        );
        if (!context.mounted) return;
      }
      // Progress, rewards and pending-run cleanup are already durable. Keep the
      // launch guard until the optional request finishes, so a second game
      // cannot start while we are preparing this ride's results.
      final review = ref.read(reviewPromptServiceProvider);
      await WidgetsBinding.instance.endOfFrame;
      await review.onCompleted(
        readyToRequest: () async =>
            context.mounted &&
            (ModalRoute.of(context)?.isCurrent ?? false) &&
            (WidgetsBinding.instance.lifecycleState == null ||
                WidgetsBinding.instance.lifecycleState ==
                    AppLifecycleState.resumed),
      );
      if (!context.mounted) return;
      if (summary['native_result'] != true) {
        _releaseRun(token);
        await _showResult(context, ref, summary, best: best, record: record);
      }
    } finally {
      loading.close();
    }
  }

  /// The hub may offer resume even when all free runs have been spent.
  /// Reuse the same validated saved-run parser as the launch path.
  static Future<bool> hasPendingRun() async => await _pendingRun() != null;

  static Future<_PendingRun?> _pendingRun() async {
    try {
      final prefs = await ProfilePreferences.current();
      final raw = prefs.getString(_pendingRunKey);
      if (raw == null) return null;
      return _PendingRun.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _keepPendingRun(
    Map<String, dynamic> summary, {
    required String runId,
    required int score,
    required int bookedScore,
    required int rankingBase,
    required int correct,
  }) async {
    try {
      final prefs = await ProfilePreferences.current();
      final pending = _PendingRun(
        runId: runId,
        answered: (summary['answered'] as num?)?.toInt() ?? 0,
        correct: correct,
        score: score,
        bookedScore: bookedScore,
        rankingBase: rankingBase,
        streak: (summary['streak'] as num?)?.toInt() ?? 0,
        violations: (summary['violations'] as num?)?.toInt() ?? 0,
        distanceM: (summary['distance_m'] as num?)?.toInt() ?? 0,
        mistakes: [
          for (final m in (summary['mistakes'] as List? ?? const [])) '$m',
        ],
        answerLog: (summary['answer_log'] as List? ?? const [])
            .whereType<Map>()
            .map((entry) => Map<String, dynamic>.from(entry))
            .toList(),
      );
      await prefs.setString(_pendingRunKey, jsonEncode(pending.toJson()));
    } catch (_) {
      /* Without it the run starts again next time: no money is lost, only the progress. */
    }
  }

  static Future<void> _clearPendingRun() async {
    try {
      final prefs = await ProfilePreferences.current();
      await prefs.remove(_pendingRunKey);
    } catch (_) {
      /* Nothing to clear. */
    }
  }

  static Future<int> _bestScore() async {
    try {
      final prefs = await ProfilePreferences.current();
      return prefs.getInt(_bestScoreKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> _saveVehicle(
    GameCar car, {
    required bool premium,
    Map<String, String>? paintChanges,
  }) async {
    try {
      if (await GameGarageService.instance.select(
        car,
        premium: premium,
        paintChanges: paintChanges,
      )) {
        ProgressSyncService.instance.scheduleSync();
      }
    } catch (_) {
      // Selection storage must not interrupt returning from the game.
    }
  }

  static Future<void> _rememberTips() async {
    try {
      final prefs = await ProfilePreferences.current();
      await prefs.setBool(_tipsSeenKey, true);
      await prefs.setBool(_firstRunSeenKey, true);
    } catch (_) {
      /* The tips come back next time: harmless. */
    }
  }

  static Future<void> _markDriven(String id) async {
    try {
      final prefs = await ProfilePreferences.current();
      final list = prefs.getStringList(_seenModelsKey);
      if (list != null && !list.contains(id)) {
        await prefs.setStringList(_seenModelsKey, [...list, id]);
      }
    } catch (_) {
      /* Only the «НОВАЯ» badge depends on it. */
    }
  }

  static Future<bool> _book({
    required String runId,
    required int score,
    required int rankingBase,
    required int delta,
    required bool newRun,
    required bool record,
  }) async {
    final owner = ProfilePreferences.owner;
    var booked = true;
    if (delta != 0 || newRun) {
      booked = await GameLeaderboardService.instance.reportProgress(
        runId: runId,
        delta: delta,
        runScore: (score - rankingBase).clamp(0, GameEconomy.maxRunScore),
        newRun: newRun,
        mode: 'city',
      );
    }
    if (owner != ProfilePreferences.owner) return false;
    if (record) {
      try {
        final prefs = await ProfilePreferences.current();
        await prefs.setInt(_bestScoreKey, score);
      } catch (_) {
        /* The rating has the score; the local best is a convenience. */
      }
    }
    unawaited(ProgressSyncService.instance.syncWithServer());
    return booked;
  }

  /// Milestones reveal either a model or one colour for the whole garage.
  static Future<void> _showReveal(
    BuildContext context,
    GameGarageReward reward,
  ) async {
    final soundEnabled =
        (await _prefs())?.getBool(_citySoundKey) ??
        SoundEffectsService.instance.isEnabled;
    if (!context.mounted) return;
    if (soundEnabled) SoundEffectsService.instance.playStreak();
    final colors = AppColors.of(context);
    final choose = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.cardBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          reward.isModel
              ? appL10n.gameRevealTitle
              : appL10n.gameRevealPaintTitle,
        ),
        content: reward.isModel
            ? Text(gameCarName(reward.model!))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: gamePaintColors[reward.paint],
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.divider),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    appL10n.gameRevealPaintBody(gamePaintName(reward.paint!)),
                  ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(appL10n.gameRevealClose),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(appL10n.gameRevealChoose),
          ),
        ],
      ),
    );
    if (choose != true) return;
    final garage = GameGarageService.instance;
    final selection = await garage.loadSelection(premium: false);
    final id = reward.model ?? selection.car.id;
    await _saveVehicle(
      GameCar(
        id,
        reward.paint ??
            selection.modelPaints[id] ??
            GameGarageService.starter.paint,
      ),
      premium: false,
    );
  }

  static Future<void> _showResult(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> summary, {
    required int best,
    required bool record,
  }) async {
    final mistakes = <GameSituation>[
      for (final id in (summary['mistakes'] as List? ?? const []))
        _situationOf('$id'),
    ];
    final state = GameState(
      score: (summary['score'] as num?)?.toInt() ?? 0,
      totalAnswered: (summary['answered'] as num?)?.toInt() ?? 0,
      totalCorrect: (summary['correct'] as num?)?.toInt() ?? 0,
      totalMistakes: mistakes.length,
      violationCount: (summary['violations'] as num?)?.toInt() ?? 0,
      distanceM: (summary['distance_m'] as num?)?.toInt() ?? 0,
      mistakes: mistakes,
      phase: GamePhase.gameOver,
    );
    final car = GameCar.fromJson(summary['car']) ?? GameGarageService.starter;
    if (!context.mounted) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x80000000),
      pageBuilder: (ctx, _, _) => SafeArea(
        child: Center(
          child: GameOverDialog(
            state: state,
            vehicleId: car.id,
            vehiclePaint: car.paint,
            thumbnailCache: const {},
            onRestart: () {
              Navigator.of(ctx).pop();
              if (context.mounted) unawaited(play(context, ref));
            },
            onExit: () => Navigator.of(ctx).pop(),
            onLeaderboard: () => RatingScreen.show(context),
            onReviewMistakes: (list) => reviewMistakes(context, ref, list),
            onShare: () async {
              final config = CountryConfig.current;
              final km = (state.distanceM / 1000.0).toStringAsFixed(1);
              final details = appL10n.gameShareDetailsCity(
                '$km ${appL10n.gameKilometers}',
                state.totalCorrect,
                state.totalAnswered,
              );
              final resultLine = appL10n.gameShareScore(
                appL10n.gameCityTitle,
                state.score,
              );
              final text = appL10n.gameShareText(
                resultLine,
                details,
                appL10n.appName,
                config.shareUrl,
              );
              try {
                final result = await SharePlus.instance.share(
                  ShareParams(
                    text: text,
                    sharePositionOrigin: sharePositionOrigin(ctx),
                  ),
                );
                if (result.status != ShareResultStatus.unavailable) return;
              } catch (_) {}
              await Clipboard.setData(ClipboardData(text: text));
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(content: Text(appL10n.copiedToClipboard)),
              );
            },
            fuelRefillAt: GameRunsService.instance.firstUnitAt,
            onBuyPremium: () =>
                PremiumPaywallSheet.show(context, source: 'game_result'),
            bestScore: record ? null : best,
            isNewRecord: record,
          ),
        ),
      ),
    );
  }

  /// The Godot situation id («ticket_10_13») as the app's ticket reference: the
  /// review finds the question by its ticket and number.
  static GameSituation _situationOf(String sceneId) {
    final ticket = sceneId.replaceFirst('ticket_', '').replaceAll('_', '·');
    return GameSituation(
      id: sceneId,
      ticket: ticket,
      title: '',
      explanation: '',
      pddRule: '',
      options: const [],
      correctAnswerIndex: 0,
      legend: const [],
      type: '',
    );
  }

  static final Map<String, List<Question>> _abQuestions = {};

  /// The run's mistakes as ticket questions to work through (the same screen
  /// as the WebView game's «Разобрать ошибки»).
  static Future<void> reviewMistakes(
    BuildContext context,
    WidgetRef ref,
    List<GameSituation> mistakes,
  ) async {
    HapticFeedbackHelper.tap();
    final questions = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final m in mistakes) {
      if (m.country != null && m.country != CountryConfig.current.code) {
        continue;
      }
      try {
        final q = await _questionFor(ref, m);
        if (q != null && seen.add(q.id)) questions.add(q.toMap());
      } catch (e) {
        debugPrint('Game mistake not found: $e');
      }
    }
    if (!context.mounted || questions.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TrainingScreen(
          questions: questions,
          usageFeature: UsageFeature.mistakes,
          title: questions.length == 1
              ? appL10n.mistakeReview
              : appL10n.mistakesTitle,
        ),
      ),
    );
  }

  static Future<Question?> _questionFor(
    WidgetRef ref,
    GameSituation situation,
  ) async {
    final lang = ref.read(appSettingsProvider).effectiveLanguageCode;
    final questions = _abQuestions[lang] ??= await ref
        .read(questionsDataSourceProvider)
        .loadTickets(TicketCategory.ab, lang);
    final id = situation.sourceQuestionId;
    if (id != null && id.isNotEmpty) {
      for (final q in questions) {
        if (q.id == id) return q;
      }
    }
    final m = RegExp(r'(\d+)\D+(\d+)').firstMatch(situation.ticket);
    if (m == null) return null;
    final ticket = int.parse(m.group(1)!), number = int.parse(m.group(2)!);
    final inTicket = questions.where((q) => q.ticketNumber == ticket).toList();
    if (number < 1 || number > inTicket.length) return null;
    return inTicket[number - 1];
  }
}

/// A run left in the middle: its progress, the score and correct answers already
/// booked. «Продолжить заезд» continues it without a new charge.
class _PendingRun {
  final String runId;
  final int answered;
  final int correct;
  final int score;
  final int bookedScore;
  final int rankingBase;
  final int streak;
  final int violations;
  final int distanceM;
  final List<String> mistakes;
  final List<Map<String, dynamic>> answerLog;

  const _PendingRun({
    required this.runId,
    required this.answered,
    required this.correct,
    required this.score,
    required this.bookedScore,
    required this.rankingBase,
    required this.streak,
    required this.violations,
    required this.distanceM,
    required this.mistakes,
    this.answerLog = const [],
  });

  factory _PendingRun.fromJson(Map<String, dynamic> json) {
    final score = (json['score'] as num?)?.toInt() ?? 0;
    return _PendingRun(
      runId: json['run_id'] as String? ?? '',
      answered: (json['answered'] as num?)?.toInt() ?? 0,
      correct: (json['correct'] as num?)?.toInt() ?? 0,
      score: score,
      bookedScore: (json['booked_score'] as num?)?.toInt() ?? score,
      rankingBase: (json['ranking_base'] as num?)?.toInt() ?? 0,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      violations: (json['violations'] as num?)?.toInt() ?? 0,
      distanceM: (json['distance_m'] as num?)?.toInt() ?? 0,
      mistakes: [for (final m in (json['mistakes'] as List? ?? const [])) '$m'],
      answerLog: (json['answer_log'] as List? ?? const [])
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList(),
    );
  }

  /// The counters the game restores (run.gd restore) and the run's id.
  Map<String, dynamic> toJson() => {
    'run_id': runId,
    'answered': answered,
    'correct': correct,
    'score': score,
    'booked_score': bookedScore,
    'ranking_base': rankingBase,
    'streak': streak,
    'violations': violations,
    'distance_m': distanceM,
    'mistakes': mistakes,
    'answer_log': answerLog,
  };
}

/// After a day the server retires the original online registration. Reserve
/// suffix zero for the resumed segment, and never send the old score again.
/// An earlier response may have been lost even if the server credited it.
({String runId, int base, bool renewed}) cityRankingWindow({
  required String? previousId,
  required int previousScore,
  required int previousBase,
  required String sessionId,
  required int freshRunIndex,
  required DateTime now,
}) {
  if (previousId == null) {
    return (
      runId: freshRunIndex == 0 ? sessionId : '$sessionId-$freshRunIndex',
      base: 0,
      renewed: false,
    );
  }
  final started = int.tryParse(previousId.split('-').first);
  if (started == null ||
      now.microsecondsSinceEpoch - started >=
          const Duration(days: 1).inMicroseconds) {
    return (runId: '$sessionId-0', base: previousScore, renewed: true);
  }
  return (runId: previousId, base: previousBase, renewed: false);
}
