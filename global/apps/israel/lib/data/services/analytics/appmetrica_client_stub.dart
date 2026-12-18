import 'package:pdd_israel/data/services/analytics/appmetrica_client.dart';

/// Web and non-IO targets use a no-op backend (web landing/app rely on
/// server counters and Yandex Metrica).
AppMetricaClient createPlatformAppMetricaClient() =>
    const NoopAppMetricaClient();
