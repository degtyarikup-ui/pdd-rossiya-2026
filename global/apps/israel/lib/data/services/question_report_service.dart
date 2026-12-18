import 'package:pdd_israel/data/services/install_reporter.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_israel/core/config/backend_config.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/notifier_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Отправка жалобы на конкретный вопрос: «здесь опечатка», «ответ неверный»,
/// «картинка не та».
///
/// Уходит в тот же Cloudflare Worker, что и пинги об установке, а он
/// пересылает сообщение в Telegram-чат (см. `server/install-notifier/`).
///
/// Почему не письмо: mailto открывает почтовый клиент, которого у части
/// людей просто нет, а у остальных это лишний экран и повод передумать. До
/// отправки доходили бы единицы. Форма внутри приложения — два касания.
class QuestionReportService {
  QuestionReportService._();

  /// Максимальная длина сообщения. Ограничение и в поле ввода, и здесь:
  /// в Telegram у сообщения свой лимит, а длинную простыню всё равно никто
  /// не напишет с телефона.
  static const int maxMessageLength = 1000;

  /// Отправляет жалобу. Возвращает true при успехе.
  ///
  /// Идентификатор установки берём тот же, что у пинга об установке, — чтобы
  /// несколько жалоб от одного человека были видны как от одного человека
  /// (и чтобы работал антиспам на стороне воркера).
  static Future<bool> send({
    required String message,
    required String questionId,
    String? questionText,
    int? ticketNumber,
    String? category,
    String? topic,
    String? mode,
    String source = 'training',
    AuthService? auth,
  }) async {
    if (!BackendConfig.hasNotifier) return false;
    final text = message.trim();
    if (text.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, dynamic>{
        ...await InstallReporter.clientMetadata(),
        'kind': 'report',
        'source': source,
        'message': text.length > maxMessageLength
            ? text.substring(0, maxMessageLength)
            : text,
        'question_id': questionId,
        if (questionText != null && questionText.isNotEmpty)
          'question_text': questionText,
        if (ticketNumber != null && ticketNumber > 0) 'ticket': ticketNumber,
        if (category == 'ab' || category == 'cd') 'category': category,
        if (topic != null && topic.isNotEmpty) 'topic': topic,
        if (mode != null && mode.isNotEmpty) 'mode': mode,
        'country': CountryConfig.current.code,
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'version': await _appVersion(),
        // install_id уже мог быть создан InstallReporter'ом; если его нет
        // (веб, где пинг отключён) — шлём без него, воркер это переживёт.
        if (prefs.getString('install_id') != null)
          'install_id': prefs.getString('install_id'),
      };

      final resp = await http
          .post(
            NotifierApi.uri(''),
            // Сервер определяет автора по сессии, а не по имени/почте из
            // тела запроса. Для гостя serverHeaders не содержит authorization.
            headers: (auth ?? AuthService.instance).serverHeaders,
            body: json.encode(payload),
          )
          .timeout(const Duration(seconds: 15));

      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      // Оффлайн или сбой сети — пользователю покажем «не отправилось»,
      // он попробует позже.
      return false;
    }
  }

  static Future<String> _appVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return '';
    }
  }
}
