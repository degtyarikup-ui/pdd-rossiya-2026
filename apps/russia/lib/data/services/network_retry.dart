import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'network_errors_stub.dart' if (dart.library.io) 'network_errors_io.dart';

bool isRetryableNetworkError(Object error) =>
    error is TimeoutException ||
    error is http.ClientException ||
    isPlatformNetworkError(error);

/// Что произошло во время [sendWithRetry]: сколько попыток сделано и на
/// каком адресе запрос удался. Нужно для отчётов о сбоях входа.
class RetryStats {
  int attempts = 0;
  String? firstHost;
  String? host;

  bool get switchedRoute => neededRecovery && host != firstHost;

  /// Запрос удался не с первой попытки или не на основном адресе.
  bool get neededRecovery => host != null && (attempts > 1);
}

typedef _RoutedResponse = ({String host, http.Response response});

/// Несколько коротких попыток вместо одной долгой. Помогает, когда связь
/// пропала на секунду или маршрут до сервера временно плохой: вторая попытка
/// (на запасном адресе, если он есть) обычно проходит быстрее, чем человек
/// успевает увидеть ошибку. Повторяются только таймаут и сетевая ошибка —
/// ответы сервера возвращаются как есть, если безопасный вызывающий код явно
/// не указал временные статусы в [retryStatusCodes].
///
/// Адреса чередуются: основной, запасной, основной… Адрес, на котором
/// запрос удался, пробуется первым в следующий раз ([preferred]).
///
/// Только для безопасных повторов: запрос не должен ничего менять на
/// сервере дважды (например, выдача сессии входа).
Future<http.Response> sendWithRetry(
  Future<http.Response> Function(String host) send, {
  required List<String> hosts,
  List<Duration> attempts = const [
    Duration(seconds: 8),
    Duration(seconds: 10),
    Duration(seconds: 10),
  ],
  Duration pause = const Duration(seconds: 1),
  bool Function()? stillWanted,
  RetryStats? stats,
  Set<int> retryStatusCodes = const {},
  // Session exchange may accept a late HTTP 200 from the same credential
  // while another route is pending. Other callers keep sequential semantics.
  bool acceptLateSuccess = false,
  // Idempotent receipt checks share a deadline across both routes. A fast
  // connection failure leaves enough time for the other server-side check.
  Duration? totalTimeout,
}) async {
  assert(hosts.isNotEmpty);
  final start = NotifierRoute.preferredIndex(hosts);
  stats?.firstHost = hosts[start];
  Object? lastError;
  var nextPause = pause;
  var finished = false;
  final lateResponse = Completer<_RoutedResponse>();
  _RoutedResponse? terminalResponse;
  Future<_RoutedResponse>? unfinished;

  bool wanted() => !finished && (stillWanted?.call() ?? true);

  bool stopsLateSuccess(http.Response response) {
    if (response.statusCode == 401 || response.statusCode == 403) return true;
    if (!retryStatusCodes.contains(response.statusCode)) return false;
    final value = response.headers['retry-after'];
    if (value == null) return false;
    final seconds = int.tryParse(value);
    return seconds == null || seconds < 0 || seconds > 2;
  }

  http.Response finish(_RoutedResponse routed) {
    if (acceptLateSuccess && !wanted()) {
      throw lastError ?? TimeoutException('request no longer wanted');
    }
    final result = terminalResponse ?? routed;
    // A gateway error is a response, but does not prove that this route
    // works. Keep the caller's HTTP result and the last successful route.
    final status = result.response.statusCode;
    if (status >= 200 && status < 300 && !retryStatusCodes.contains(status)) {
      stats?.host = result.host;
      NotifierRoute.remember(result.host);
    }
    return result.response;
  }

  Future<http.Response> run() async {
    for (var i = 0; i < attempts.length; i++) {
      if (i > 0) {
        if (!wanted()) break;
        final delay = Future<void>.delayed(nextPause);
        if (acceptLateSuccess) {
          final recovered = await Future.any<_RoutedResponse?>([
            delay.then((_) => null),
            lateResponse.future,
          ]);
          if (!wanted()) break;
          if (recovered != null) return finish(recovered);
        } else {
          await delay;
        }
        if (!wanted()) break;
      }
      final timeout = attempts[i];
      final host = hosts[(start + i) % hosts.length];
      stats?.attempts = i + 1;
      try {
        var timedOut = false;
        final pending = Future<http.Response>.sync(() => send(host));
        if (acceptLateSuccess) {
          unawaited(
            pending.then<void>((response) {
              if (!wanted()) return;
              final routed = (host: host, response: response);
              // A known credential rejection or server cooldown wins over an
              // older success, including when it arrives from a timed-out call.
              if (stopsLateSuccess(response)) {
                terminalResponse ??= routed;
                if (!lateResponse.isCompleted) lateResponse.complete(routed);
              } else if (timedOut &&
                  response.statusCode == 200 &&
                  !lateResponse.isCompleted) {
                lateResponse.complete(routed);
              }
            }, onError: (Object _, StackTrace _) {}),
          );
        }
        final request = pending.then(
          (response) => (host: host, response: response),
        );
        // The outer deadline already covers an attempt with the full budget.
        // Don't leave a second timer alive after the caller has returned.
        final current = totalTimeout != null && timeout >= totalTimeout
            ? request
            : request.timeout(
                timeout,
                onTimeout: () {
                  timedOut = true;
                  if (totalTimeout != null &&
                      acceptLateSuccess &&
                      i + 1 < attempts.length) {
                    unfinished = request;
                  }
                  throw TimeoutException('request timed out', timeout);
                },
              );
        final routed = acceptLateSuccess
            ? await Future.any([current, lateResponse.future])
            : await current;
        if (finished || (acceptLateSuccess && !wanted())) break;
        final result = terminalResponse ?? routed;
        final response = result.response;
        if (retryStatusCodes.contains(response.statusCode)) {
          // Keep login bounded. A longer or date-based Retry-After is returned
          // without retrying early or extending the original attempt budget.
          final retryAfter = response.headers['retry-after'];
          final seconds = retryAfter == null ? 0 : int.tryParse(retryAfter);
          if (i + 1 < attempts.length &&
              seconds != null &&
              seconds >= 0 &&
              seconds <= 2) {
            final requested = Duration(seconds: seconds);
            nextPause = requested > pause ? requested : pause;
            continue;
          }
          return response;
        }
        return finish(result);
      } on TimeoutException catch (error) {
        lastError = error;
        nextPause = pause;
      } on http.ClientException catch (error) {
        lastError = error;
        nextPause = pause;
      } catch (error) {
        if (!isPlatformNetworkError(error)) rethrow;
        lastError = error;
        nextPause = pause;
      }
    }
    // Future.timeout leaves the first request running. If the second route
    // fails at TLS or drops the connection, its failure must not discard an
    // in-flight verification. An actual HTTP rejection already returned above.
    final previous = unfinished;
    if (previous != null && wanted()) return finish(await previous);
    throw lastError ?? TimeoutException('request not sent');
  }

  try {
    final result = run();
    return await (totalTimeout == null ? result : result.timeout(totalTimeout));
  } finally {
    finished = true;
  }
}

const gatewayFailures = {502, 504, 520, 521, 522, 523, 524, 525, 526};

/// Optional read-only requests share their existing wait budget across hosts.
/// A slow first response can still satisfy the read while the next is pending.
Future<http.Response> readWithFallback(
  Future<http.Response> Function(String host) read, {
  required List<String> hosts,
  required Duration timeout,
  bool Function()? stillWanted,
}) => sendWithRetry(
  read,
  hosts: hosts,
  // A fast connection failure leaves the unused time for the final route.
  attempts: [
    for (var i = 1; i < hosts.length; i++) timeout ~/ hosts.length,
    timeout,
  ],
  pause: Duration.zero,
  retryStatusCodes: gatewayFailures,
  acceptLateSuccess: true,
  totalTimeout: timeout,
  stillWanted: stillWanted,
);

/// The notifier deduplicates install reports and usage events by their IDs.
/// Try each configured route once without changing the request body. Permanent
/// HTTP errors and server cooldowns are still handled by the caller.
Future<http.Response> sendTelemetryWithFallback(
  Future<http.Response> Function(String host) send, {
  required List<String> hosts,
}) => sendWithRetry(
  send,
  hosts: hosts,
  attempts: List.filled(hosts.length, const Duration(seconds: 10)),
  pause: Duration.zero,
  retryStatusCodes: const {500, 503, ...gatewayFailures},
);

/// Какой адрес воркера сейчас работает лучше. Запоминается на неделю: в сети,
/// где основной адрес заблокирован, каждый запуск иначе сначала ждал его
/// таймаута (8 с на вход, синхронизацию и отчёты) и только потом шёл на запасной.
class NotifierRoute {
  NotifierRoute._();

  static const _storageKey = 'notifier_route_v1';
  static const _keepFor = Duration(days: 7);
  static String? _preferred;

  /// Восстанавливает адрес, сработавший в прошлый запуск. Адрес, сработавший
  /// уже в этом запуске, важнее сохранённого.
  static Future<void> restore() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(
        _storageKey,
      );
      final data = raw == null ? null : jsonDecode(raw);
      if (_preferred != null || data is! Map) return;
      final host = data['host'], at = data['at'];
      if (host is String &&
          at is int &&
          DateTime.now().millisecondsSinceEpoch - at <
              _keepFor.inMilliseconds) {
        _preferred = host;
      }
    } catch (_) {
      // Без сохранённого адреса приложение просто начнёт с основного.
    }
  }

  static void remember(String host) {
    if (_preferred == host) return;
    _preferred = host;
    unawaited(_save(host));
  }

  static Future<void> _save(String host) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _storageKey,
        jsonEncode({'host': host, 'at': DateTime.now().millisecondsSinceEpoch}),
      );
    } catch (_) {}
  }

  static int preferredIndex(List<String> hosts) {
    final i = _preferred == null ? -1 : hosts.indexOf(_preferred!);
    return i < 0 ? 0 : i;
  }

  /// Только память текущего запуска; сохранённый адрес не трогает.
  static void reset() => _preferred = null;
}
