import 'dart:async';

import 'package:flutter/services.dart';
import 'package:google_identity_services_web/oauth2.dart' as google;
import 'package:pdd_app/data/services/web_oauth_state.dart';

/// Keep the browser's original tap gesture. AuthService owns the window timeout.
Future<String> requestGoogleWebToken({
  required String clientId,
  google.GoogleAccountsOauth2? api,
}) {
  final result = Completer<String>();
  final state = newWebOAuthState();
  void fail(String code) {
    if (!result.isCompleted) {
      result.completeError(PlatformException(code: code));
    }
  }

  final config = google.TokenClientConfig(
    client_id: clientId,
    scope: ['openid', 'email', 'profile'],
    include_granted_scopes: false,
    prompt: 'select_account',
    state: state,
    callback: (response) {
      if (result.isCompleted) return;
      try {
        final token = response.access_token;
        if (response.error != null) {
          fail(
            response.error == 'access_denied'
                ? 'sign_in_cancelled'
                : 'google_oauth_failed',
          );
        } else if (response.state != state || token == null || token.isEmpty) {
          fail('google_oauth_invalid_response');
        } else {
          result.complete(token);
        }
      } catch (_) {
        fail('google_oauth_invalid_response');
      }
    },
    error_callback: (error) {
      if (result.isCompleted) return;
      try {
        fail(switch (error?.type) {
          google.GoogleIdentityServicesErrorType.popup_closed =>
            'sign_in_cancelled',
          google.GoogleIdentityServicesErrorType.popup_failed_to_open =>
            'google_popup_failed_to_open',
          _ => 'google_popup_unknown',
        });
      } catch (_) {
        // GIS uses Enum.byName, which throws for a new or missing type.
        fail('google_popup_unknown');
      }
    },
  );
  try {
    (api ?? google.oauth2).initTokenClient(config).requestAccessToken();
  } catch (_) {
    fail('google_sdk_unavailable');
  }
  return result.future;
}
