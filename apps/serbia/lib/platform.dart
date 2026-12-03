import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class SerbiaPlatform {
  static final _tts = FlutterTts();
  static int _speechRequest = 0;
  static final _notifications = FlutterLocalNotificationsPlugin();
  static const _reminderId = 1001; // Also used by the previous Play release.

  static Future<bool> speak(String text) async {
    final request = ++_speechRequest;
    try {
      final languages = (await _tts.getLanguages as List).whereType<String>();
      final sr = languages.where(
        (language) =>
            language.toLowerCase().split(RegExp('[-_]')).first == 'sr',
      );
      if (sr.isEmpty) return false;
      final locale = sr.firstWhere(
        (l) => l.replaceAll('_', '-').toLowerCase() == 'sr-rs',
        orElse: () => sr.first,
      );
      if (request != _speechRequest) return true;
      await _tts.stop();
      if (await _tts.setLanguage(locale) != 1) return false;
      await _tts.awaitSpeakCompletion(true);
      if (request != _speechRequest) return true;
      final result = await _tts.speak(text);
      return request != _speechRequest || result == 1;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> stopSpeaking() async {
    _speechRequest++;
    try {
      await _tts.stop();
    } on PlatformException {
      // The operating system may already have stopped the speech service.
    } on MissingPluginException {
      // No speech engine on this platform.
    }
  }

  static Future<bool> setDailyReminder(
    bool enabled, {
    int hour = 20,
    int minute = 0,
  }) async {
    try {
      await _notifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
      );
      if (!enabled) {
        await _notifications.cancel(_reminderId);
        return true;
      }
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null ||
          await android.requestNotificationsPermission() == false) {
        return false;
      }
      tzdata.initializeTimeZones();
      final location = tz.getLocation(await FlutterTimezone.getLocalTimezone());
      final now = tz.TZDateTime.now(location);
      var next = tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!next.isAfter(now)) {
        next = tz.TZDateTime(
          location,
          now.year,
          now.month,
          now.day + 1,
          hour,
          minute,
        );
      }
      await _notifications.zonedSchedule(
        _reminderId,
        'Auto testovi Srbija',
        'Vreme je za vežbanje.',
        next,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'streak_reminder',
            'Podsetnik za vežbanje',
            icon: 'ic_notification',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } on tz.LocationNotFoundException {
      return false;
    }
  }
}
