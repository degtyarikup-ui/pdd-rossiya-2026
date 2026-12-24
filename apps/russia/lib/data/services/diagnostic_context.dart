/// Diagnostic fields contain codes, counts and application source locations.
/// Raw messages, SDK details, URLs and arbitrary stack lines are never retained.
class DiagnosticContext {
  /// Flutter image failures often have no application frames. Preserve their
  /// subsystem without retaining the URL or framework diagnostic text.
  static String frameworkStage(String? library) =>
      library == 'image resource service' ? 'framework_image' : 'framework';

  static const productIds = {
    'u.pdd.pddApp.premium.week',
    'ru.pdd.pddApp.sub.1month',
    'ru.pdd.pddApp.sub.3months',
    'ru.pdd.pddApp.sub.6months',
    'ru.pdd.pddApp.sub.3months.v2',
    'ru.pdd.pddApp.sub.3months.trial3d',
    'ru.pdd.pddApp.sub.3months.trial3d.legacy',
    'ru.pdd.pddapp.sub.week',
    'ru.pdd.pddapp.sub.1month',
    'ru.pdd.pddapp.sub.3months',
    'ru.pdd.pddapp.sub.6months',
    'ru.pdd.pddapp.sub.3months.v2',
    'ru.pdd.pddapp.sub.3months.trial3d',
    'ru.pdd.pddapp.sub.3months.trial3d.legacy',
  };

  static Map<String, dynamic> sanitize(Map<String, dynamic>? value) {
    final input = value ?? const <String, dynamic>{};
    final result = <String, dynamic>{};
    for (final entry in {
      'phase': {'background', 'paywall', 'purchase', 'store_action'},
      'stage': {
        'availability',
        'query',
        'framework',
        'framework_image',
        'unhandled',
        'telegram_request',
        'telegram_check',
        'provider',
        'session',
      },
      'firstRoute': {'gateway', 'worker'},
      'successfulRoute': {'gateway', 'worker'},
      'sdkSource': {'app_store', 'google_play'},
    }.entries) {
      if (entry.value.contains(input[entry.key])) {
        result[entry.key] = input[entry.key];
      }
    }
    for (final key in [
      'attempt',
      'requestedCount',
      'returnedCount',
      'missingCount',
    ]) {
      final v = input[key];
      if (v is int && v >= 0 && v <= 100) result[key] = v;
    }
    final status = input['httpStatus'];
    if (status is int && status >= 400 && status <= 599) {
      result['httpStatus'] = status;
    }
    final hash = input['sdkCodeHash'];
    if (hash is String && RegExp(r'^[a-f0-9]{16}$').hasMatch(hash)) {
      result['sdkCodeHash'] = hash;
    }
    if (input['missingIds'] is List) {
      result['missingIds'] = (input['missingIds'] as List)
          .whereType<String>()
          .where((v) => v.length <= 160)
          .where(productIds.contains)
          .toSet()
          .take(5)
          .toList();
    }
    if (input['frames'] is List) {
      result['frames'] = (input['frames'] as List)
          .whereType<String>()
          .where((v) => v.length <= 160)
          .where(_allowedFramePattern.hasMatch)
          .take(6)
          .toList();
    }
    return result;
  }

  static final _appFramePattern = RegExp(
    r'package:pdd_app/(?:[a-zA-Z0-9_]+/)*[a-zA-Z0-9_]+\.dart(?::\d{1,6}(?::\d{1,5})?)?',
  );
  static final _flutterFramePattern = RegExp(
    r'package:flutter/(?:[a-zA-Z0-9_]+/)*[a-zA-Z0-9_]+\.dart(?::\d{1,6}(?::\d{1,5})?)?',
  );
  static final _allowedFramePattern = RegExp(
    r'^package:(?:pdd_app|flutter)/(?:[a-zA-Z0-9_]+/)*[a-zA-Z0-9_]+\.dart(?::\d{1,6}(?::\d{1,5})?)?$',
  );

  static List<String> _matchFrames(RegExp pattern, String text) => pattern
      .allMatches(text)
      .map((m) => m.group(0)!)
      .where((v) => v.length <= 160)
      .toSet()
      .take(6)
      .toList();

  static List<String> frames(StackTrace? stack) {
    if (stack == null) return [];
    final text = stack.toString();
    final appFrames = _matchFrames(_appFramePattern, text);
    if (appFrames.isNotEmpty) return appFrames;
    return _matchFrames(_flutterFramePattern, text);
  }
}
