/// The native clients and their background jobs use the same Israel-only API.
/// There is deliberately no cross-country failover or inherited build URL.
class BackendConfig {
  BackendConfig._();
  static const appHost = String.fromEnvironment('IL_APP_HOST');
  static const appId = 'online.pdddrive.israel';
  static const notifierUrl = 'https://pdd-israel-api.sergei-pdd.workers.dev';
  static const notifierHosts = [notifierUrl];
  static const telemetryHosts = notifierHosts;
  static const hasNotifier = true;
}
