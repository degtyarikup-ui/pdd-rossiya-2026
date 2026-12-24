import 'package:pdd_app/data/services/diagnostic_context.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/network_errors_stub.dart'
    if (dart.library.io) 'package:pdd_app/data/services/network_errors_io.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/core/config/store_config.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/install_reporter.dart';
import 'package:pdd_app/data/services/telemetry_queue.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

enum ErrorCategory { auth, purchase, app }

/// Bounded diagnostic outbox. Only codes and technical metadata are saved;
/// exception messages, credentials, receipts and headers are never persisted.
class ErrorReporter {
  ErrorReporter({
    this.endpoint = BackendConfig.notifierUrl,
    this.secret = BackendConfig.notifierSecret,
    this.suppressTestAuthAndProducts = const bool.fromEnvironment('GAME_DEBUG'),
    http.Client? client,
    Future<Map<String, dynamic>> Function()? metadata,
    Map<String, String> Function()? headers,
    String? Function()? userId,
  }) : _client = client ?? http.Client(),
       _metadata = metadata ?? InstallReporter.clientMetadata,
       _headers = headers ?? (() => AuthService.instance.serverHeaders),
       _userId = userId ?? (() => AuthService.instance.currentUser?.id);

  static final instance = ErrorReporter();
  static const queueKey = 'error_events_v1';
  static final _tag = RegExp(r'^[a-zA-Z0-9_.:-]{1,80}$');

  // Preserve the incident, especially for purchases, even when a legacy
  // SDK code is not a valid tag. The Worker rejects the literal "unknown".
  static String _safeTag(Object? value) =>
      value is String && value != 'unknown' && _tag.hasMatch(value)
      ? value
      : 'unclassified';

  /// Dev APKs must not turn expected OAuth/store setup failures into alerts.
  final bool suppressTestAuthAndProducts;
  final String endpoint;
  final String secret;
  final http.Client _client;
  final Future<Map<String, dynamic>> Function() _metadata;
  final Map<String, String> Function() _headers;
  final String? Function() _userId;
  final Map<String, DateTime> _last = {};
  Future<void> _tail = Future.value();

  static String codeFor(Object error) {
    if (error is TimeoutException) return 'timeout';
    if (error is http.ClientException) return 'network';
    final transport = platformNetworkCode(error);
    if (transport != null) return transport;
    if (error is FormatException || error is TypeError) {
      return 'invalid_response';
    }
    if (error is PlatformException) {
      final code = sdkCode(error.code);
      // google_sign_in сводит разные сбои в sign_in_failed. Номер ApiException
      // отличает их (10 — настройки OAuth-клиента, 12500 — сбой Google Play
      // Services). Сохраняем только цифры, текст ошибки не пишем.
      final api = RegExp(
        r'ApiException: (\d{1,5})',
      ).firstMatch(error.message ?? '');
      return code == 'sign_in_failed' && api != null
          ? '$code:${api.group(1)}'
          : code;
    }
    // Код Apple (failed, unknown, notHandled…) отличает сбой Apple ID на
    // устройстве от ответа в неожиданном формате; текст ошибки не пишем.
    if (error is SignInWithAppleAuthorizationException) {
      return 'apple_${error.code.name}';
    }
    final type = 'exception_${error.runtimeType}'.replaceAll(
      RegExp('[^a-zA-Z0-9_]'),
      '',
    );
    return type.substring(0, min(80, type.length));
  }

  static String sdkCode(String? code) {
    const known = {
      'sign_in_failed',
      // Только наши фиксированные коды Google Web, без данных из ответа GIS.
      'google_popup_failed_to_open',
      'google_popup_unknown',
      'google_sdk_unavailable',
      'google_oauth_failed',
      'google_oauth_invalid_response',
      'network_error',
      'sign_in_required',
      'storekit_error',
      'purchase_error',
      'billing_unavailable',
      'service_unavailable',
      'item_unavailable',
      'developer_error',
      'storage_error',
      'timeout',
      'network',
      // Нативный вход Яндекса на iOS (AppDelegate.swift): раньше все эти
      // случаи сливались в sdk_error и не различались в отчёте.
      'sdk_unavailable',
      'no_presenter',
      'sign_in_in_progress',
      'missing_credential',
      // Общие сбои канала плагина покупок: без них в отчёте остаётся sdk_error
      // и не видно, что именно не ответило магазину.
      'channel-error',
      'null-error',
      'error',
    };
    if (known.contains(code)) return code!;
    // Коды плагинов покупок (storekit_…, storekit2_…, play_…): технические метки без
    // текста ошибки, строго по шаблону — по ним видно, что именно не прошло.
    if (code != null &&
        RegExp(r'^(?:storekit2?|play)_[a-z0-9_]{1,50}$').hasMatch(code)) {
      return code;
    }
    return 'sdk_error';
  }

  static void report(
    ErrorCategory category,
    String operation, {
    String? code,
    Object? error,
    String? provider,
    Map<String, dynamic>? context,
    StackTrace? stack,
  }) => unawaited(
    instance.record(
      category,
      operation,
      code: code ?? (error == null ? 'operation_failed' : codeFor(error)),
      provider: provider,
      context: contextFor(error: error, context: context, stack: stack),
    ),
  );

  /// Technical context of a report. An unlisted plugin code is reported as
  /// `sdk_error`; its fingerprint tells apart the plugins behind it without
  /// keeping the raw value.
  @visibleForTesting
  static Map<String, dynamic> contextFor({
    Object? error,
    Map<String, dynamic>? context,
    StackTrace? stack,
  }) => {
    if (error is PlatformException && sdkCode(error.code) == 'sdk_error')
      'sdkCodeHash': sha256
          .convert(utf8.encode(error.code))
          .toString()
          .substring(0, 16),
    ...?context,
    if (stack != null) 'frames': DiagnosticContext.frames(stack),
  };

  Future<void> record(
    ErrorCategory category,
    String operation, {
    required String code,
    String? provider,
    Map<String, dynamic>? context,
  }) {
    if (_suppressed(category.name, operation)) return flush();
    final details = DiagnosticContext.sanitize(context);
    final now = DateTime.now();
    final key =
        '${category.name}|$operation|$code|$provider|${details['phase']}|${details['stage']}|${details['sdkCodeHash']}|${(details['frames'] as List?)?.firstOrNull}';
    if (now.difference(_last[key] ?? DateTime(2000)) <
        const Duration(minutes: 10)) {
      return flush();
    }
    _last[key] = now;
    if (_last.length > 200) _last.remove(_last.keys.first);
    final random = Random.secure();
    return _serialize({
      'id': List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join(),
      'ts': now.millisecondsSinceEpoch,
      'category': category.name,
      'operation': operation,
      'code': code,
      'provider': ?provider,
      'userId': ?_userId(),
      if (details.isNotEmpty) 'context': details,
    });
  }

  bool _suppressed(Object? category, Object? operation) =>
      suppressTestAuthAndProducts &&
      (category == 'auth' ||
          operation == 'startup.auth' ||
          operation == 'iap.products');

  Future<void> flush() => _serialize(null);

  /// Адреса воркера. Запасной нужен только для боевого адреса; при другом
  /// `endpoint` (тесты, отдельная сборка) отправка идёт только на него.
  List<String> get _hosts => endpoint == BackendConfig.notifierUrl
      ? BackendConfig.notifierHosts
      : [endpoint];

  static Future<bool> _acknowledged(http.StreamedResponse response) async {
    // A real receipt is a few JSON bytes. Stop consuming large portal pages.
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > 4096) return false;
      bytes.addAll(chunk);
    }
    try {
      final body = jsonDecode(utf8.decode(bytes));
      return body is Map && body['ok'] == true;
    } on FormatException {
      return false;
    }
  }

  /// Both routes use the same incident queue, which deduplicates event IDs.
  /// Never treat a proxy's HTTP 200 page as a receipt for this batch.
  Future<bool> _deliver(List<int> payload) async {
    final hosts = _hosts;
    final start = NotifierRoute.preferredIndex(hosts);
    final headers = {
      ..._headers(),
      'content-type': 'application/json',
      'x-install-secret': secret,
    };
    for (var i = 0; i < hosts.length; i++) {
      final host = hosts[(start + i) % hosts.length];
      final request =
          http.Request(
              'POST',
              Uri.parse(host).replace(path: '/api/diagnostics', query: ''),
            )
            ..followRedirects = false
            ..headers.addAll(headers)
            ..bodyBytes = payload;
      var retry = true;
      try {
        final accepted = await _client
            .send(request)
            .then((response) async {
              // Respect a refusal even if reading the body fails or times out.
              retry =
                  !response.headers.keys.any(
                    (name) => name.toLowerCase() == 'retry-after',
                  ) &&
                  (response.statusCode == 200 ||
                      gatewayFailures.contains(response.statusCode));
              if (response.statusCode != 200) {
                await response.stream.listen(null).cancel();
                return false;
              }
              return _acknowledged(response);
            })
            .timeout(const Duration(seconds: 10));
        if (accepted) {
          NotifierRoute.remember(host);
          return true;
        }
      } catch (error) {
        if (!isRetryableNetworkError(error)) rethrow;
      }
      if (!retry) return false;
    }
    return false;
  }

  Future<void> _serialize(Map<String, dynamic>? event) {
    _tail = _tail.then((_) async {
      if (!endpoint.startsWith('https://') || secret.isEmpty) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        final now = DateTime.now().millisecondsSinceEpoch;
        final events = await TelemetryQueue.restore(
          prefs,
          queueKey,
          now: now,
          retention: const Duration(days: 7),
          valid: (row) => ErrorCategory.values.any(
            (category) => category.name == row['category'],
          ),
        );
        events.removeWhere((e) => _suppressed(e['category'], e['operation']));
        if (event != null) {
          // Persist first: metadata plugins or the network may be unavailable.
          events.add(event);
        }
        if (events.length > 50) events.removeRange(0, events.length - 50);
        for (final row in events) {
          row['operation'] = _safeTag(row['operation']);
          row['code'] = _safeTag(row['code']);
        }
        await prefs.setString(queueKey, jsonEncode(events));
        if (events.isEmpty) return;
        Map<String, dynamic> metadata = {};
        try {
          metadata = await _metadata().timeout(const Duration(seconds: 3));
        } catch (_) {}
        for (final e in events) {
          for (final pair in {
            'appVersion': 'version',
            'device': 'device',
            'os': 'os',
          }.entries) {
            if (!e.containsKey(pair.key) && metadata[pair.value] is String) {
              e[pair.key] = (metadata[pair.value] as String).substring(
                0,
                min(
                  pair.key == 'appVersion' ? 32 : 100,
                  (metadata[pair.value] as String).length,
                ),
              );
            }
          }
        }
        await prefs.setString(queueKey, jsonEncode(events));
        final installId = await InstallReporter.installationId();
        while (events.isNotEmpty) {
          final ready = events
              .where((e) => TelemetryQueue.ready(e, now))
              .take(10)
              .toList();
          if (ready.isEmpty) return;
          final batch = ready
              .map(
                (e) => {
                  ...e,
                  'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
                  // Сборка RuStore и Google Play подписаны разными ключами и
                  // проходят вход Google по-разному: различаем их в отчёте.
                  if (!kIsWeb &&
                      defaultTargetPlatform == TargetPlatform.android)
                    'store': StoreConfig.current.name,
                  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
                    'store': 'appStore',
                },
              )
              .toList();
          // Rich contexts must still fit the server's 16 KiB request limit.
          List<int> encodeBatch() => utf8.encode(
            jsonEncode({'installId': installId, 'events': batch}),
          );
          var payload = encodeBatch();
          while (batch.length > 1 && payload.length > 14000) {
            batch.removeLast();
            payload = encodeBatch();
          }
          if (!await _deliver(payload)) return;
          events.removeWhere(ready.take(batch.length).contains);
          await prefs.setString(queueKey, jsonEncode(events));
        }
      } catch (_) {
        // Do not report the reporter's own failures.
      }
    });
    return _tail;
  }
}
