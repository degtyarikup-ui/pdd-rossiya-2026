import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/models/streak.dart';
import 'package:pdd_app/l10n/l10n.dart';

/// Локальные напоминания о серии (стрике).
///
/// Одно уведомление в 20:00 по локальному времени — **только если серия активна
/// и пользователь сегодня ещё не тренировался**. Текст — случайный из пула
/// (локализован под язык сборки: RU/BY → русский, RS → сербский).
///
/// Сервер не нужен: планируем и пересчитываем из событий приложения (старт,
/// resume, pause) через [refreshStreakReminder]. Одна запись с фиксированным id —
/// каждый пересчёт отменяет прошлую и ставит новую под актуальное состояние.
class StreakNotifier {
  StreakNotifier._();
  static final StreakNotifier instance = StreakNotifier._();

  /// Час напоминания по локальному времени.
  static const int reminderHour = 20;

  static const int _reminderId = 1001;
  static const String _channelId = 'streak_reminder';

  /// The driving game: «a new run is ready» once the stock was empty.
  static const int _gameRunId = 1003;
  static const String _gameChannelId = 'game_runs';

  /// Weekly rating border reminder: Sunday evening once per active week.
  static const int _ratingReminderId = 1004;
  static const String _ratingChannelId = 'rating_reminder';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _tzReady = false;
  bool _streakEnabled = true;
  bool _userStreakEnabled = true;
  bool _userRatingEnabled = true;

  bool get streakAllowed => _streakEnabled && _userStreakEnabled;
  bool get ratingAllowed => _streakEnabled && _userRatingEnabled;

  Future<void> setUserStreakEnabled(bool enabled) async {
    _userStreakEnabled = enabled;
    if (!enabled) await cancelStreakReminder();
  }

  Future<void> setUserRatingEnabled(bool enabled) async {
    _userRatingEnabled = enabled;
    if (!enabled) await cancelRatingReminder();
  }

  bool _gameEnabled = true;

  Future<void> applyRemotePolicy({
    required bool streakEnabled,
    required bool gameEnabled,
  }) async {
    _streakEnabled = streakEnabled;
    _gameEnabled = gameEnabled;
    if (!streakEnabled) {
      await cancelStreakReminder();
      await cancelRatingReminder();
    }
    if (!gameEnabled) await cancelGameRunReady();
  }

  Future<void> prepareAdminChannel() async {
    if (kIsWeb) return;
    await init();
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          AndroidNotificationChannel(
            'admin_messages',
            appL10n.notifAdminChannelName,
            importance: Importance.defaultImportance,
          ),
        );
  }

  /// Called with the JSON payload when the user taps an admin notification
  /// shown by this plugin (foreground pushes). Set by RemoteNotificationsService.
  void Function(String payload)? adminTapHandler;

  Future<void> showAdminMessage(
    String title,
    String body,
    String campaignId, {
    Uint8List? image,
    Color? accent,
    String? payload,
  }) async {
    if (kIsWeb) return;
    await prepareAdminChannel();
    final id =
        2000 +
        campaignId.codeUnits.fold<int>(0, (a, b) => ((a * 31) + b) & 0xffff);
    StyleInformation? style;
    final attachments = <DarwinNotificationAttachment>[];
    if (image != null) {
      final bitmap = ByteArrayAndroidBitmap(image);
      style = BigPictureStyleInformation(
        bitmap,
        largeIcon: bitmap,
        contentTitle: title,
        summaryText: body,
        hideExpandedLargeIcon: true,
      );
      try {
        final dir = await getTemporaryDirectory();
        final ext = image.length > 3 && image[0] == 0x89
            ? 'png'
            : image.length > 3 && image[0] == 0x47
            ? 'gif'
            : image.length > 3 && image[0] == 0x52
            ? 'webp'
            : 'jpg';
        final file = File('${dir.path}/notice_$id.$ext');
        await file.writeAsBytes(image, flush: true);
        attachments.add(DarwinNotificationAttachment(file.path));
      } catch (_) {
        /* iOS attachment is optional. */
      }
    }
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'admin_messages',
          appL10n.notifAdminChannelName,
          icon: 'ic_notification',
          color: accent,
          styleInformation: style ?? BigTextStyleInformation(body),
          largeIcon: image != null ? ByteArrayAndroidBitmap(image) : null,
        ),
        iOS: DarwinNotificationDetails(attachments: attachments),
      ),
      payload: payload,
    );
  }

  /// Payload of the admin notification that cold-started the app, if any.
  Future<String?> launchPayload() async {
    if (kIsWeb) return null;
    await init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return details?.notificationResponse?.payload;
  }

  /// Инициализация плагина и таймзон. Idempotent. No-op на web.
  Future<void> init() async {
    if (kIsWeb || _initialized) return;

    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
      _tzReady = true;
    } catch (_) {
      // Не удалось определить зону устройства — планирование остаётся рабочим,
      // но час считается от UTC (редкий фолбэк).
      _tzReady = false;
    }

    const androidInit = AndroidInitializationSettings('ic_notification');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: darwinInit),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.startsWith('{')) {
          adminTapHandler?.call(payload);
        }
      },
    );
    _initialized = true;
  }

  /// Запросить разрешение на уведомления (Android 13+ / iOS). Idempotent, no-op на web.
  Future<void> requestPermission() async {
    if (kIsWeb || !_initialized) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Системный запрос на Android 13+; true — уведомления разрешены
  /// (на Android 12 и ниже разрешение не нужно).
  Future<bool> requestAndroidPermission() async {
    if (kIsWeb || !_initialized) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    return await android.requestNotificationsPermission() ??
        await android.areNotificationsEnabled() ??
        false;
  }

  /// Пересчитать напоминание под текущее состояние серии.
  /// Правила — в [computeStreakReminderTime].
  Future<void> refreshStreakReminder(Streak streak) async {
    if (kIsWeb || !_initialized) return;

    await _plugin.cancel(_reminderId);
    if (!streakAllowed) return;
    final target = computeStreakReminderTime(streak, DateTime.now());
    if (target == null) return;

    final (title, body) = _randomMessage();
    await _schedule(target, title, body);
  }

  /// Игра: все заезды потрачены — напомнить, когда восстановится следующий.
  /// Повторный вызов переносит напоминание; no-op на web и до [init].
  Future<void> scheduleGameRunReady(DateTime at) async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_gameRunId);
    if (!_gameEnabled || !at.isAfter(DateTime.now())) return;
    final when = _tzReady
        ? tz.TZDateTime.from(at, tz.local)
        : tz.TZDateTime.from(at, tz.UTC);
    try {
      await _plugin.zonedSchedule(
        _gameRunId,
        appL10n.notifGameRunTitle,
        appL10n.notifGameRunBody,
        when,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _gameChannelId,
            appL10n.notifGameChannelName,
            channelDescription: appL10n.notifGameChannelDesc,
            importance: Importance.defaultImportance,
            icon: 'ic_notification',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('StreakNotifier: game run reminder failed: $e');
    }
  }

  /// Игра: заезд есть (или премиум) — напоминание больше не нужно.
  Future<void> cancelGameRunReady() async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_gameRunId);
  }

  /// Полностью снять напоминание (напр. при сбросе статистики). No-op на web.
  Future<void> cancelStreakReminder() async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_reminderId);
  }

  /// Запланировать максимум одно напоминание на вечер воскресенья (~19:30),
  /// если пользователь в когорте рядом с границей повышения или вылета.
  Future<void> refreshRatingReminder(RatingOverview? overview) async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_ratingReminderId);
    if (!ratingAllowed) return;
    if (overview == null) return;
    final plan = computeRatingReminderPlan(overview, DateTime.now());
    if (plan == null) return;
    final when = _tzReady
        ? tz.TZDateTime.from(plan.when, tz.local)
        : tz.TZDateTime.from(plan.when, tz.UTC);
    final body = plan.kind == RatingReminderKind.nearPromotion
        ? appL10n.ratingReminderBodyPromote
        : appL10n.ratingReminderBodyDemote(_leagueName(plan.leagueTier));
    try {
      await _plugin.zonedSchedule(
        _ratingReminderId,
        appL10n.ratingReminderTitle,
        body,
        when,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _ratingChannelId,
            appL10n.ratingTitle,
            importance: Importance.defaultImportance,
            icon: 'ic_notification',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('StreakNotifier: rating reminder failed: $e');
    }
  }

  Future<void> cancelRatingReminder() async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_ratingReminderId);
  }

  static String _leagueName(int tier) {
    final l = appL10n;
    return switch (tier) {
      1 => l.ratingLeagueCadet,
      2 => l.ratingLeagueDriver,
      3 => l.ratingLeagueConfident,
      4 => l.ratingLeaguePro,
      5 => l.ratingLeagueInstructor,
      _ => l.ratingLeagueLegend,
    };
  }

  /// ТОЛЬКО ДЛЯ ДЕБАГА: пройти всю цепочку и вернуть человекочитаемый статус —
  /// где именно ломается (инициализация / разрешение / показ). Запрашивает
  /// разрешение (покажет системный диалог, если ещё не выдано) и, если всё ок,
  /// показывает уведомление немедленно.
  Future<String> debugDiagnose() async {
    if (kIsWeb) return 'web: уведомления не поддерживаются';
    if (!_initialized) {
      try {
        await init();
      } catch (e) {
        return 'init упал: $e';
      }
      if (!_initialized) return 'init не завершился (без исключения)';
    }

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    bool? enabled;
    if (android != null) {
      final req = await android.requestNotificationsPermission();
      enabled = await android.areNotificationsEnabled();
      if (enabled == false) {
        return 'разрешение НЕ выдано (req=$req, enabled=$enabled).\n'
            'Включи вручную: Настройки → Приложения → это приложение → Уведомления.';
      }
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      await ios.requestPermissions(alert: true, badge: true, sound: true);
    }

    try {
      final (title, body) = _randomMessage();
      final androidDetails = AndroidNotificationDetails(
        _channelId,
        appL10n.notifChannelName,
        channelDescription: appL10n.notifChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_notification',
      );
      await _plugin.show(
        _reminderId + 1,
        title,
        body,
        NotificationDetails(
          android: androidDetails,
          iOS: const DarwinNotificationDetails(),
        ),
      );
      return 'OK: показано (разрешение=$enabled, tz=$_tzReady).\n'
          'Открой шторку — уведомление должно быть там.';
    } catch (e) {
      return 'show упал: $e';
    }
  }

  /// ТОЛЬКО ДЛЯ ТЕСТА: показать случайное уведомление из пула через [delay],
  /// чтобы вживую проверить текст/иконку/тап. Вызывается лишь под флагом
  /// `--dart-define=NOTIF_TEST=true` (в прод-сборку не попадает).
  Future<void> showTestReminder({
    Duration delay = const Duration(seconds: 6),
  }) async {
    if (kIsWeb || !_initialized) return;
    await Future<void>.delayed(delay);
    final (title, body) = _randomMessage();
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      appL10n.notifChannelName,
      channelDescription: appL10n.notifChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    );
    await _plugin.show(
      _reminderId + 1,
      title,
      body,
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  (String, String) _randomMessage() {
    final l = appL10n;
    final pool = <(String, String)>[
      (l.notifStreakTitle1, l.notifStreakBody1),
      (l.notifStreakTitle2, l.notifStreakBody2),
      (l.notifStreakTitle3, l.notifStreakBody3),
      (l.notifStreakTitle4, l.notifStreakBody4),
      (l.notifStreakTitle5, l.notifStreakBody5),
      (l.notifStreakTitle6, l.notifStreakBody6),
    ];
    return pool[Random().nextInt(pool.length)];
  }

  Future<void> _schedule(DateTime when, String title, String body) async {
    final tzWhen = _tzReady
        ? tz.TZDateTime.from(when, tz.local)
        : tz.TZDateTime.from(when, tz.UTC);

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      appL10n.notifChannelName,
      channelDescription: appL10n.notifChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    );
    const iosDetails = DarwinNotificationDetails();

    try {
      await _plugin.zonedSchedule(
        _reminderId,
        title,
        body,
        tzWhen,
        NotificationDetails(android: androidDetails, iOS: iosDetails),
        // Неточное планирование не требует SCHEDULE_EXACT_ALARM и щадит батарею;
        // для «напоминания в районе 20:00» точность до минуты не нужна.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('StreakNotifier: schedule failed: $e');
    }
  }
}

/// Когда должно сработать напоминание о серии, или `null` — если не нужно.
///
/// Чистая функция (вынесена для тестируемости):
/// - Серия не активна (`current <= 0`) → `null`.
/// - Активна, сегодня уже тренировался → следующее [hour]:00 завтра.
/// - Активна, сегодня НЕ тренировался, сейчас < [hour]:00 → сегодня [hour]:00.
/// - Активна, сегодня НЕ тренировался, сейчас ≥ [hour]:00 → завтра [hour]:00.
DateTime? computeStreakReminderTime(
  Streak streak,
  DateTime now, {
  int hour = StreakNotifier.reminderHour,
}) {
  if (streak.current <= 0) return null;

  DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  final today = dateOnly(now);
  final trainedToday =
      streak.lastActiveDate != null &&
      dateOnly(streak.lastActiveDate!) == today;

  var target = DateTime(now.year, now.month, now.day, hour);
  if (trainedToday || !now.isBefore(target)) {
    target = target.add(const Duration(days: 1));
  }
  return target;
}

enum RatingReminderKind { nearPromotion, nearDemotion }

@immutable
class RatingReminderPlan {
  const RatingReminderPlan({
    required this.when,
    required this.kind,
    required this.leagueTier,
  });

  final DateTime when;
  final RatingReminderKind kind;
  final int leagueTier;
}

/// Планирует 1 мягкое напоминание в воскресенье (~19:30), только если игрок
/// набрал очки в текущей когорте и находится на грани повышения или вылета.
RatingReminderPlan? computeRatingReminderPlan(
  RatingOverview overview,
  DateTime now,
) {
  final cohort = overview.cohort;
  final me = cohort.me;
  if (overview.weekScore <= 0 ||
      cohort.isEmpty ||
      cohort.finalized ||
      me == null ||
      me.rank <= 0) {
    return null;
  }
  final weekEnd = cohort.endsAt ?? overview.weekEndsAt;
  if (weekEnd == null || !weekEnd.isAfter(now)) return null;

  final promote = cohort.zones.promoteCount;
  final demote = cohort.zones.demoteCount;
  final total = cohort.total;

  RatingReminderKind? kind;
  if (promote > 0 && me.rank > promote && me.rank <= promote + 2) {
    kind = RatingReminderKind.nearPromotion;
  } else if (demote > 0 && total > demote) {
    final demoteCutoff = total - demote + 1;
    if (me.rank >= demoteCutoff - 2) {
      kind = RatingReminderKind.nearDemotion;
    }
  }
  if (kind == null) return null;

  final daysUntilSunday = DateTime.sunday - now.weekday;
  var target = DateTime(now.year, now.month, now.day + daysUntilSunday, 19, 30);
  final latestAllowed = weekEnd.toLocal().subtract(const Duration(minutes: 30));
  if (target.isAfter(latestAllowed)) {
    target = weekEnd.toLocal().subtract(const Duration(hours: 3));
  }
  if (!target.isAfter(now)) return null;
  return RatingReminderPlan(
    when: target,
    kind: kind,
    leagueTier: overview.league.tier,
  );
}
