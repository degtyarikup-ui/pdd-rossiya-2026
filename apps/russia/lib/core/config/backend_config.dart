/// Единственная серверная точка приложения — Cloudflare Worker, который
/// пересылает события в Telegram (исходники: `server/install-notifier/`).
///
/// Через него идут: пинг о новой установке ([InstallReporter]) и жалобы на
/// вопросы ([QuestionReportService]). Токен бота живёт в секрете воркера и в
/// приложение не попадает.
///
/// Использование режимов отправляется пакетами через UsageReporter;
/// обучение продолжает работать офлайн.
library;

class BackendConfig {
  BackendConfig._();

  // Dedicated browser checkout. The public bundle never embeds the app key.
  static const checkoutOnly = bool.fromEnvironment('PDD_SBP_CHECKOUT');

  /// Адрес воркера. Переопределяется при сборке:
  /// `--dart-define=INSTALL_NOTIFY_URL=...`
  static const String notifierUrl = String.fromEnvironment(
    'INSTALL_NOTIFY_URL',
    defaultValue: _worker,
  );

  /// Общий секрет для защиты эндпоинта от постороннего спама. Если на воркере
  /// задан SHARED_SECRET — собирать приложение с тем же значением через
  /// `--dart-define=INSTALL_NOTIFY_SECRET=...`.
  static const String notifierSecret = String.fromEnvironment(
    'INSTALL_NOTIFY_SECRET',
    defaultValue: '',
  );

  // These build-time names are also used by older releases. Keep the
  // workers.dev identity for registered OAuth callbacks and custom builds.
  static const _worker = 'https://pdd-install-notifier.sergei-pdd.workers.dev';
  static const _gateway = 'https://api.pdd-drive.app';
  static const String notifierFallbackUrl = String.fromEnvironment(
    'INSTALL_NOTIFY_FALLBACK_URL',
    defaultValue: _gateway,
  );

  /// Production starts through the Russian gateway. The last successful
  /// route still wins. Never attach a production route to a custom backend
  /// or promote a build-specific secondary endpoint to the first position.
  static List<String> get notifierHosts {
    if (notifierUrl != _worker ||
        !notifierFallbackUrl.startsWith('https://') ||
        notifierFallbackUrl == notifierUrl) {
      return [notifierUrl];
    }
    return notifierFallbackUrl == _gateway
        ? [_gateway, notifierUrl]
        : [notifierUrl, notifierFallbackUrl];
  }

  /// Never log a custom endpoint, hostname or query string.
  static String? routeLabel(String? host) => switch (host) {
    _worker => 'worker',
    _gateway => 'gateway',
    _ => null,
  };

  /// Ролики хранятся только на VPS. Тестовые сборки используют свой API.
  static String get questionVideoUrl =>
      notifierUrl == _worker ? notifierFallbackUrl : notifierUrl;

  /// Сохраняем порядок телеметрии и у сборок с собственным вторым адресом.
  static List<String> get telemetryHosts => notifierFallbackUrl == _gateway
      ? notifierHosts
      : notifierHosts.reversed.toList();

  /// Настроен ли адрес (иначе сетевые функции просто молчат).
  static bool get hasNotifier => notifierUrl.startsWith('https://');
}
