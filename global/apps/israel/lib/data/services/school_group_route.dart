import 'package:pdd_israel/core/config/backend_config.dart';
import 'package:pdd_israel/core/config/school_pilot.dart';
import 'package:flutter/widgets.dart';

/// Only an invitation or the student's own group may be restored after OAuth.
class SchoolGroupRoute {
  static final _token = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}:[A-Za-z0-9_-]{43}$',
  );
  static final _code = RegExp(r'^[23456789A-HJ-NP-Z]{10}$');

  static String? parse(Object? value) {
    if (!schoolPilotEnabled) return null;
    if (value is! String) return null;
    if (value == 'my' || _token.hasMatch(value)) return value;
    final code = value.replaceAll(RegExp(r'[- ]'), '').toUpperCase();
    return _code.hasMatch(code) ? code : null;
  }

  static String? fromLink(Uri uri) {
    if (!schoolPilotEnabled) return null;
    if ((uri.hasScheme || uri.hasAuthority) &&
        (uri.scheme != 'https' ||
            !const {
              BackendConfig.appHost,
            }.contains(uri.host))) {
      return null;
    }
    if (uri.path == '/student/') return 'my';
    final parts = uri.pathSegments.where((v) => v.isNotEmpty).toList();
    return parts.length == 2 && parts.first == 'join'
        ? parse(parts.last)
        : null;
  }
}

/// iOS delivers the link after the first frame, which can belong to the
/// loading screen. Acknowledge it there and hand it to the real navigator.
class StartupSchoolInvite with WidgetsBindingObserver {
  StartupSchoolInvite() {
    WidgetsBinding.instance.addObserver(this);
  }

  String? _invite;

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final invite = SchoolGroupRoute.fromLink(routeInformation.uri);
    if (invite == null) return false;
    _invite = invite;
    return true;
  }

  String? take() {
    WidgetsBinding.instance.removeObserver(this);
    return _invite ??
        SchoolGroupRoute.fromLink(
          Uri.tryParse(
                WidgetsBinding.instance.platformDispatcher.defaultRouteName,
              ) ??
              Uri(),
        );
  }
}
