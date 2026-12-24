import 'package:pdd_app/core/config/school_pilot.dart';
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
              'schools.pdd-drive.app',
              'join.pdd-drive.app',
            }.contains(uri.host))) {
      return null;
    }
    if (uri.path == '/student/') return 'my';
    try {
      final parts = uri.pathSegments.where((v) => v.isNotEmpty).toList();
      return parts.length == 2 && parts.first == 'join'
          ? parse(parts.last)
          : null;
    } on FormatException {
      // A percent-encoded segment may contain invalid UTF-8.
      return null;
    }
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
    // The loading screen has no named routes. Keep any pending invitation
    // across unrelated callbacks, even if the next link is unsupported.
    if (invite != null) _invite = invite;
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
