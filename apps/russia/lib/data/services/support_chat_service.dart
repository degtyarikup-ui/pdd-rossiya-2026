import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/models/support_chat_message.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/notifier_api.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/support_inbox.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Сервис взаимодействия с чатом техподдержки приложения.
///
/// Управляет постоянным ID клиента (привязка к аккаунту или устройству),
/// кэшированием истории в [SharedPreferences] и сетевыми запросами к
/// Cloudflare Worker, пересылающему сообщения в темы Telegram.
class SupportChatService {
  SupportChatService._();
  static final SupportChatService instance = SupportChatService._();

  static const String _prefSupportClientId = 'support_client_id';
  static const String _prefCachePrefix = 'support_chat_msgs_';

  static const _guestStorage = FlutterSecureStorage();
  static const _guestSecretKey = 'pdd_support_guest_secret_v2';
  String? _cachedClientId;
  String? _guestSecret;
  Future<void>? _guestLoading;
  String? _cachedAppVersion;

  Future<void> _loadGuest() async {
    String? secret;
    try {
      secret = await _guestStorage.read(key: _guestSecretKey);
    } catch (_) {
      /* A temporary in-memory guest still has a private credential. */
    }
    if (secret == null || !RegExp(r'^[a-f0-9]{64}$').hasMatch(secret)) {
      final random = Random.secure();
      secret = List.generate(
        32,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      try {
        await _guestStorage.write(key: _guestSecretKey, value: secret);
      } catch (_) {
        /* Never fall back to storing the secret in preferences. */
      }
    }
    _guestSecret = secret;
    _cachedClientId = 'guest_v2_${sha256.convert(utf8.encode(secret))}';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSupportClientId, _cachedClientId!);
  }

  Future<String> getClientId() async {
    final user = AuthService.instance.currentUser;
    if (user != null && user.id.isNotEmpty) return user.id;
    _guestLoading ??= _loadGuest().catchError((Object error) {
      _guestLoading = null;
      throw error;
    });
    await _guestLoading;
    return _cachedClientId!;
  }

  Map<String, String> get requestHeaders => {
    ...AuthService.instance.serverHeaders,
    if (AuthService.instance.currentUser == null && _guestSecret != null)
      'x-support-secret': _guestSecret!,
  };

  String? authenticatedImageUrl(String raw) {
    final url = Uri.tryParse(raw);
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.path != '/api/support/file' ||
        !BackendConfig.notifierHosts.any((host) {
          final allowed = Uri.tryParse(host);
          return allowed != null &&
              allowed.scheme == url.scheme &&
              allowed.host == url.host &&
              allowed.port == url.port;
        })) {
      return null;
    }
    final id = AuthService.instance.currentUser?.id ?? _cachedClientId;
    if (id == null) return null;
    try {
      return url
          .replace(queryParameters: {...url.queryParameters, 'clientId': id})
          .toString();
    } on FormatException {
      // A malformed encoded query in a cached image must not break the chat.
      return null;
    }
  }

  static Future<void> clearAccountCache(String? userId) async {
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    for (final prefix in [
      'support_chat_msgs_',
      'support_inbox_seen_',
      'support_inbox_active_',
      'support_inbox_closed_',
    ]) {
      await prefs.remove('$prefix$userId');
    }
  }

  /// Получить имя текущего пользователя (или null)
  String? getUserDisplayName() {
    final user = AuthService.instance.currentUser;
    if (user != null && user.name.isNotEmpty) {
      return user.name;
    }
    return null;
  }

  /// Загрузить локально закэшированные сообщения
  Future<List<SupportChatMessage>> loadCachedMessages() async {
    try {
      final clientId = await getClientId();
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefCachePrefix$clientId');
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>?;
      if (list == null) return [];
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => SupportChatMessage.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Сохранить сообщения в локальный кэш
  Future<void> saveCachedMessages(List<SupportChatMessage> messages) async {
    try {
      final revision = AuthService.instance.accountRevision;
      final clientId = await getClientId();
      final prefs = await SharedPreferences.getInstance();
      if (revision != AuthService.instance.accountRevision) return;
      final encoded = jsonEncode(messages.map((m) => m.toJson()).toList());
      await prefs.setString('$_prefCachePrefix$clientId', encoded);
    } catch (_) {}
  }

  /// Получить версию приложения
  Future<String> _getAppVersion() async {
    if (_cachedAppVersion != null) return _cachedAppVersion!;
    try {
      final info = await PackageInfo.fromPlatform();
      _cachedAppVersion = '${info.version}+${info.buildNumber}';
      return _cachedAppVersion!;
    } catch (_) {
      return '1.0.0';
    }
  }

  /// Загрузить актуальные сообщения с сервера
  Future<List<SupportChatMessage>> fetchMessages({int? since}) async =>
      await tryFetchMessages(since: since) ?? const [];

  /// Как [fetchMessages], но сбой сети или сервера — null, а не пустой список:
  /// иначе сбой неотличим от «новых сообщений нет».
  Future<List<SupportChatMessage>?> tryFetchMessages({int? since}) async {
    if (!BackendConfig.hasNotifier) return null;
    final clientId = await getClientId();

    try {
      final response = await sendWithRetry(
        (host) => http.get(
          Uri.parse('$host/api/support/messages').replace(
            queryParameters: {
              'clientId': clientId,
              if (since != null && since > 0) 'since': since.toString(),
            },
          ),
          headers: requestHeaders,
        ),
        hosts: BackendConfig.notifierHosts,
        attempts: const [Duration(seconds: 4), Duration(seconds: 6)],
        retryStatusCodes: gatewayFailures,
      );

      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Map<String, dynamic>?;
      if (body == null || body['ok'] != true) return null;

      final list = body['messages'] as List<dynamic>?;
      if (list == null) return null;

      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => SupportChatMessage.fromJson(item))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Сбой отправки уходит в отчёты с операцией support.send (без текста сообщения).
  void _reportSendFailure(String code) {
    ErrorReporter.report(ErrorCategory.app, 'support.send', code: code);
  }

  /// Только известные ответы воркера. Текст чата и ошибки прокси в отчёт
  /// не попадают. При сбое сохранения Telegram уже мог принять сообщение.
  @visibleForTesting
  static String sendFailureCode(http.Response response) {
    final status = 'http_${response.statusCode}';
    if (response.statusCode != 503 || response.bodyBytes.length > 256) {
      return status;
    }
    try {
      return switch (jsonDecode(utf8.decode(response.bodyBytes))) {
        {'error': 'support delivery unavailable'} => 'http_503:delivery',
        {'error': 'support storage unavailable'} => 'http_503:storage',
        _ => status,
      };
    } on FormatException {
      return status;
    }
  }

  /// Отправить сообщение в поддержку (с опциональным изображением)
  Future<SupportChatMessage?> sendMessage(
    String text, {
    List<int>? imageBytes,
    String? imageMimeType,
    String? localImagePath,
  }) async {
    if (!BackendConfig.hasNotifier) return null;
    final trimmed = text.trim();
    if (trimmed.isEmpty && (imageBytes == null || imageBytes.isEmpty)) {
      return null;
    }

    final revision = AuthService.instance.accountRevision;
    final clientId = await getClientId();
    final userName = getUserDisplayName();
    final appVersion = await _getAppVersion();
    if (revision != AuthService.instance.accountRevision) return null;
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    final isPremium = PremiumService.instance.isPremium;

    final payload = <String, dynamic>{
      'clientId': clientId,
      'platform': platform,
      'appVersion': appVersion,
      'isPremium': isPremium,
      'text': trimmed,
      'language': appL10n.localeName,
      // Ответ оператора можно прислать пушем: сервер проверит по сессии, что
      // переписка принадлежит этому аккаунту.
      'replyPush': SupportInbox.instance.pushActive(),
    };
    if (userName != null) {
      payload['userName'] = userName;
    }
    if (imageBytes != null && imageBytes.isNotEmpty) {
      payload['imageBase64'] = base64Encode(imageBytes);
      payload['imageMimeType'] = imageMimeType ?? 'image/jpeg';
    }

    try {
      // Sending is not idempotent: after a lost response Telegram may already
      // have the message. Replaying on another host silently sent duplicates.
      // The existing server can spend 30 seconds on topic + intro + text, or
      // 50 with a photo and its long caption. Leave room for storage and transit.
      final response = await NotifierApi.postOnce(
        '/api/support/send',
        headers: requestHeaders,
        body: jsonEncode(payload),
        timeout: Duration(seconds: imageBytes?.isNotEmpty == true ? 60 : 40),
      );

      if (response.statusCode != 200) {
        _reportSendFailure(sendFailureCode(response));
        return null;
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>?;
      if (body == null || body['ok'] != true) {
        _reportSendFailure('bad_response');
        return null;
      }

      final msgJson = body['message'] as Map<String, dynamic>?;
      if (msgJson == null) {
        // Сервер ответил ok, но без сообщения: так отвечает старый воркер без этого маршрута.
        _reportSendFailure('no_message');
        return null;
      }

      final parsed = SupportChatMessage.fromJson(msgJson);
      if (revision != AuthService.instance.accountRevision) return null;
      unawaited(SupportInbox.instance.noteSent());
      if (localImagePath != null && parsed.localImagePath == null) {
        return parsed.copyWith(localImagePath: localImagePath);
      }
      return parsed;
    } catch (error) {
      _reportSendFailure(ErrorReporter.codeFor(error));
      return null;
    }
  }
}
