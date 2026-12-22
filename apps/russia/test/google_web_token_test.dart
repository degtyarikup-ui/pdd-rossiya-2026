@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_identity_services_web/oauth2.dart' as google;
import 'package:pdd_app/data/services/google_web_token.dart';
import 'package:pdd_app/data/services/web_oauth_state.dart';

// Exercise the real GIS JS bindings without loading the SDK or opening a window.
Future<String> request(void Function(JSObject config) onOpen) {
  JSAny? init(JSObject config) =>
      {'requestAccessToken': (() => onOpen(config)).toJS}.jsify();
  final api = {'initTokenClient': init.toJS}.jsify();
  return requestGoogleWebToken(
    clientId: 'test',
    api: api as google.GoogleAccountsOauth2,
  );
}

void respond(JSObject config, String callback, Map<String, String>? fields) {
  config
      .getProperty<JSFunction>(callback.toJS)
      .callAsFunction(null, fields.jsify());
}

Matcher failsWith(String code) => throwsA(
  isA<PlatformException>()
      .having((e) => e.code, 'code', code)
      .having((e) => e.message, 'message', isNull),
);

void main() {
  test(
    'opens synchronously and accepts only the first matching response',
    () async {
      var windows = 0;
      final credential = newWebOAuthState();
      final result = request((config) {
        windows++;
        respond(config, 'callback', {
          'state': config.getProperty<JSString>('state'.toJS).toDart,
          'access_token': credential,
        });
        respond(config, 'error_callback', {'type': 'popup_closed'});
      });
      expect(windows, 1);
      expect(await result, credential);
    },
  );

  test('distinguishes failed, closed and unknown popup callbacks', () async {
    for (final (error, code) in [
      ({'type': 'popup_failed_to_open'}, 'google_popup_failed_to_open'),
      ({'type': 'popup_closed'}, 'sign_in_cancelled'),
      ({'type': 'unknown'}, 'google_popup_unknown'),
      ({'type': 'new_gis_type'}, 'google_popup_unknown'),
      (<String, String>{}, 'google_popup_unknown'),
      (null, 'google_popup_unknown'),
    ]) {
      await expectLater(
        request((config) => respond(config, 'error_callback', error)),
        failsWith(code),
      );
    }
  });

  test('a synchronous SDK exception cannot expose its text', () async {
    await expectLater(
      request((_) => throw StateError('private-message')),
      failsWith('google_sdk_unavailable'),
    );
  });

  test(
    'rejects wrong state, handles OAuth failures and cancellation',
    () async {
      for (final (fields, code) in [
        (
          {'state': 'other', 'access_token': newWebOAuthState()},
          'google_oauth_invalid_response',
        ),
        ({'error': 'access_denied'}, 'sign_in_cancelled'),
        ({'error': 'unknown_oauth_error'}, 'google_oauth_failed'),
      ]) {
        await expectLater(
          request((config) => respond(config, 'callback', fields)),
          failsWith(code),
        );
      }
    },
  );
}
