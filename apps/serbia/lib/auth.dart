import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

enum SerbiaAuthResult { success, cancelled, unavailable, failed }

class SerbiaUser {
  const SerbiaUser({required this.id, this.name, this.email});
  final String id;
  final String? name;
  final String? email;

  factory SerbiaUser._fromJson(Object? raw) {
    if (raw is! Map<String, dynamic> ||
        raw['id'] is! String ||
        (raw['id'] as String).isEmpty) {
      throw const FormatException('Missing account');
    }
    return SerbiaUser(
      id: raw['id'] as String,
      name: raw['name'] as String?,
      email: raw['email'] as String?,
    );
  }

  Map<String, Object?> _json() => {'id': id, 'name': name, 'email': email};
}

class _Session {
  const _Session(this.user, this.token, this.expiresAt);
  final SerbiaUser user;
  final String token;
  final DateTime expiresAt;

  factory _Session.read(Map<String, dynamic> data, {String? currentToken}) {
    final token = currentToken ?? data['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Missing session');
    }
    return _Session(
      SerbiaUser._fromJson(data['user']),
      token,
      DateTime.parse(data['expiresAt'] as String).toUtc(),
    );
  }

  String encode() => jsonEncode({
    'user': user._json(),
    'token': token,
    'expiresAt': expiresAt.toIso8601String(),
  });
}

abstract interface class SerbiaSessionStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class _SecureSessionStorage implements SerbiaSessionStorage {
  static const _store = FlutterSecureStorage();
  static const _key = 'rs.google.accountSession.v1';
  @override
  Future<String?> read() => _store.read(key: _key);
  @override
  Future<void> write(String value) => _store.write(key: _key, value: value);
  @override
  Future<void> clear() => _store.delete(key: _key);
}

class _RequestFailure implements Exception {
  const _RequestFailure(this.status);
  final int status;
}

class SerbiaAuth extends ChangeNotifier {
  SerbiaAuth({
    http.Client? client,
    SerbiaSessionStorage? storage,
    Future<String?> Function()? googleCredential,
    Future<void> Function()? forgetGoogleAccount,
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _storage = storage ?? _SecureSessionStorage(),
       _now = now ?? DateTime.now {
    final google = GoogleSignIn(
      scopes: ['email', 'profile'],
      serverClientId:
          '445302381532-7b34sppjqiv9smal3onipmt1svd4bt5u.apps.googleusercontent.com',
    );
    _credential =
        googleCredential ??
        () async {
          final account = await google.signIn();
          if (account == null) return null;
          final credential = (await account.authentication).idToken;
          if (credential == null || credential.isEmpty) {
            throw const FormatException('Missing Google credential');
          }
          return credential;
        };
    _forgetGoogleAccount =
        forgetGoogleAccount ??
        () async {
          await google.signOut();
        };
  }

  final http.Client _client;
  final SerbiaSessionStorage _storage;
  final DateTime Function() _now;
  late final Future<String?> Function() _credential;
  late final Future<void> Function() _forgetGoogleAccount;
  _Session? _session;
  bool _busy = false;
  bool _disposed = false;
  Timer? _expiryTimer;

  SerbiaUser? get user {
    final session = _session;
    return session != null && session.expiresAt.isAfter(_now())
        ? session.user
        : null;
  }

  bool get busy => _busy;
  Future<void> Function(String id)? onAccountDeleted;
  Future<void> Function(String id)? beforeSignOut;

  Future<Map<String, dynamic>> exchangeProgress(
    String id,
    Map<String, dynamic> input,
  ) async {
    final session = _session;
    if (session == null || user?.id != id) throw StateError('Account changed.');
    try {
      return await _request(
        'POST',
        'progress',
        token: session.token,
        body: input,
      );
    } on _RequestFailure catch (error) {
      if (error.status == 401 && _session?.token == session.token) {
        await restore();
      }
      rethrow;
    }
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _setSession(_Session? session) {
    _expiryTimer?.cancel();
    _session = session;
    if (session != null && !_disposed) {
      final remaining = session.expiresAt.difference(_now());
      _expiryTimer = Timer(remaining, _emit);
    }
    _emit();
  }

  Future<Map<String, dynamic>> _request(
    String verb,
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.https(
      'pdd-install-notifier.sergei-pdd.workers.dev',
      '/api/serbia/auth/$path',
    );
    final req = http.Request(verb, uri)..followRedirects = false;
    req.headers['Accept'] = 'application/json';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    final response = await _client
        .send(req)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw _RequestFailure(response.statusCode);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<SerbiaAuthResult> _run(Future<SerbiaAuthResult> Function() op) async {
    if (_disposed || _busy) return SerbiaAuthResult.cancelled;
    _busy = true;
    _emit();
    try {
      return await op();
    } on _RequestFailure catch (e) {
      return e.status == 429 || e.status >= 500
          ? SerbiaAuthResult.unavailable
          : SerbiaAuthResult.failed;
    } on PlatformException catch (e) {
      if (e.code == GoogleSignIn.kSignInCanceledError) {
        return SerbiaAuthResult.cancelled;
      }
      return SerbiaAuthResult.unavailable;
    } on TimeoutException {
      return SerbiaAuthResult.unavailable;
    } on http.ClientException {
      return SerbiaAuthResult.unavailable;
    } catch (_) {
      return SerbiaAuthResult.failed;
    } finally {
      _busy = false;
      _emit();
    }
  }

  /// The app can show a previously verified profile offline until the session
  /// expires. A revoked session is removed on the next successful contact.
  Future<SerbiaAuthResult> restore() => _run(() async {
    var session = _session;
    if (session == null) {
      final raw = await _storage.read().timeout(const Duration(seconds: 8));
      if (raw == null) return SerbiaAuthResult.success;
      try {
        session = _Session.read(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        await _storage.clear();
        return SerbiaAuthResult.failed;
      }
    }
    if (!session.expiresAt.isAfter(_now())) {
      _setSession(null);
      await _storage.clear();
      return SerbiaAuthResult.success;
    }
    _setSession(session);
    try {
      final data = await _request('GET', 'me', token: session.token);
      final verified = _Session.read(data, currentToken: session.token);
      if (verified.user.id != session.user.id ||
          !verified.expiresAt.isAfter(_now())) {
        _setSession(null);
        await _storage.clear();
        return SerbiaAuthResult.failed;
      }
      await _storage.write(verified.encode());
      _setSession(verified);
    } on _RequestFailure catch (e) {
      if (e.status != 401) rethrow;
      _setSession(null);
      await _storage.clear();
    }
    return SerbiaAuthResult.success;
  });

  Future<SerbiaAuthResult> signIn() => _run(() async {
    if (user != null) return SerbiaAuthResult.success;
    final credential = await _credential().timeout(const Duration(minutes: 5));
    if (credential == null) return SerbiaAuthResult.cancelled;
    final data = await _request(
      'POST',
      'google',
      body: {'credential': credential},
    );
    final verified = _Session.read(data);
    if (!verified.expiresAt.isAfter(_now())) return SerbiaAuthResult.failed;
    await _storage.write(verified.encode());
    _setSession(verified);
    return SerbiaAuthResult.success;
  });

  Future<void> _forget() async {
    await _storage.clear();
    _setSession(null);
    try {
      await _forgetGoogleAccount().timeout(const Duration(seconds: 5));
    } catch (_) {
      // The app session is already cleared even if Play Services is offline.
    }
  }

  Future<SerbiaAuthResult> signOut() => _run(() async {
    final session = _session;
    if (session != null) {
      try {
        await beforeSignOut
            ?.call(session.user.id)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        // Offline progress remains queued for the next sign-in on this phone.
      }
    }
    await _forget();
    if (session != null) {
      try {
        await _request('POST', 'logout', token: session.token);
      } catch (_) {
        // Device logout is available offline. The server token expires separately.
      }
    }
    return SerbiaAuthResult.success;
  });

  Future<SerbiaAuthResult> deleteAccount() => _run(() async {
    final session = _session;
    if (session == null) return SerbiaAuthResult.failed;
    try {
      await _request('DELETE', 'account', token: session.token);
    } on _RequestFailure catch (e) {
      if (e.status == 401) await _forget();
      rethrow;
    }
    try {
      await onAccountDeleted?.call(session.user.id);
    } finally {
      await _forget();
    }
    return SerbiaAuthResult.success;
  });

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    _client.close();
    super.dispose();
  }
}
