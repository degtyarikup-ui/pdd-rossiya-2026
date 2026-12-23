import 'package:pdd_israel/data/services/support_chat_service.dart';

import 'dart:async';
import 'dart:convert';

import 'package:pdd_israel/data/services/auth_session_store.dart';
import 'package:pdd_israel/data/services/error_reporter.dart';
import 'package:pdd_israel/data/services/install_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_israel/data/services/network_retry.dart';
import 'package:pdd_israel/data/services/notifier_api.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_israel/core/config/backend_config.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:pdd_israel/data/services/progress_sync_service.dart';
import 'package:pdd_israel/presentation/widgets/telegram_auth_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:pdd_israel/data/services/web_oauth_state.dart';
import 'package:pdd_israel/data/services/web_oauth_redirect_stub.dart'
    if (dart.library.js_interop) 'package:pdd_israel/data/services/web_oauth_redirect.dart';

enum AuthFailure {
  cancelled,
  provider,
  appleProvider,

  /// Android without working Google Play services: Google sign-in cannot run.
  googleServices,
  network,
  timeout,
  appKey,
  credential,
  server,
  response,
}

/// A system sign-in window stayed open past its limit: left unfinished, not failed.
class _SignInAbandoned implements Exception {
  const _SignInAbandoned();
}

/// An account already confirmed by Google or Apple whose exchange with
/// our server failed only because of the connection.
class _PendingCredential {
  _PendingCredential({
    required this.provider,
    required this.credential,
    required this.expectedUserId,
    required this.name,
    required this.authorizationCode,
    DateTime? until,
  }) : until = until ?? DateTime.now().add(AuthService.retryWindow);
  final String provider, credential;
  final String? expectedUserId, name, authorizationCode;
  final DateTime until;
}

class _SignInAttempt {
  _SignInAttempt(this.id, this.provider, this.revision, this.previousSession)
    : client = http.Client();
  final int id;
  final String provider;
  final int revision;
  final Map<String, dynamic>? previousSession;
  final http.Client client;
  final RetryStats stats = RetryStats();
  final Completer<void> cancelled = Completer<void>();
  bool providerPending = false;
  bool persistenceQueued = false;
  bool rollbackQueued = false;
  bool committed = false;
  int? committedRevision;
}

class AuthService extends ChangeNotifier {
  static final AuthService instance = AuthService._internal();
  AuthService._internal()
    : _writeSession = AuthSessionStore.write,
      _clearSession = AuthSessionStore.clear,
      _errorReporter = null;
  @visibleForTesting
  AuthService.forTesting({
    required Future<void> Function(Map<String, dynamic>) writeSession,
    Future<void> Function()? clearSession,
    ErrorReporter? errorReporter,
  }) : _writeSession = writeSession,
       _clearSession = clearSession ?? AuthSessionStore.clear,
       _errorReporter = errorReporter;
  final Future<void> Function(Map<String, dynamic>) _writeSession;
  final Future<void> Function() _clearSession;
  final ErrorReporter? _errorReporter;
  AuthFailure? lastFailure;
  String? lastDiagnosticId;
  bool sessionIsTemporary = false;
  Uri? appleManualRevocationUrl;
  bool appleRevocationPending = false;

  /// How long a confirmed account may be retried against our server. Shorter
  /// than the lifetime of any provider's confirmation; kept in memory only.
  static const retryWindow = Duration(minutes: 4);
  _PendingCredential? _pendingCredential;

  /// The last sign-in stopped at the connection to our server after the
  /// account was already chosen: [retrySignIn] repeats only that last step.
  bool get canRetrySignIn {
    final pending = _pendingCredential;
    return pending != null &&
        DateTime.now().isBefore(pending.until) &&
        !isSigningIn;
  }

  /// Repeats the exchange with our server for the account chosen a moment
  /// ago, so a dropped connection does not send the person through Google
  /// or Apple again.
  Future<bool> retrySignIn() {
    final pending = _pendingCredential;
    if (pending == null || !canRetrySignIn) return Future.value(false);
    return _runSignIn(
      pending.provider,
      (attempt) => _completeCredential(
        attempt,
        pending.credential,
        expectedUserId: pending.expectedUserId,
        name: pending.name,
        authorizationCode: pending.authorizationCode,
        retryUntil: pending.until,
      ),
    );
  }

  /// The sign-in screen closed: a kept confirmation must not outlive it.
  void discardSignInRetry() => _pendingCredential = null;

  _SignInAttempt? _activeSignIn;
  _SignInAttempt? _providerHold;
  Timer? _providerHoldTimer;
  int _nextSignInId = 0;
  bool _signingOut = false;
  bool _deletingAccount = false;
  Future<void> _sessionWrites = Future<void>.value();
  final ValueNotifier<bool> _signInBusy = ValueNotifier(false);
  ValueListenable<bool> get signInBusy => _signInBusy;
  bool get isSigningIn =>
      _activeSignIn != null ||
      _providerHold != null ||
      _signingOut ||
      _deletingAccount;
  int? get activeSignInId => _activeSignIn?.id;

  bool _wanted(_SignInAttempt attempt) =>
      identical(_activeSignIn, attempt) &&
      !attempt.cancelled.isCompleted &&
      attempt.revision == _accountRevision;

  void _updateSignInBusy() => _signInBusy.value = isSigningIn;

  void _reportAuth(
    _SignInAttempt attempt,
    String operation, {
    Object? error,
    String? code,
  }) {
    final reporter = _errorReporter;
    final context = {
      'stage': operation == 'auth.provider' ? 'provider' : 'session',
      if (attempt.stats.attempts > 0) 'attempt': attempt.stats.attempts,
    };
    if (reporter == null) {
      ErrorReporter.report(
        ErrorCategory.auth,
        operation,
        error: error,
        code: code,
        provider: attempt.provider,
        context: context,
      );
    } else {
      unawaited(
        reporter.record(
          ErrorCategory.auth,
          operation,
          code:
              code ??
              (error == null
                  ? 'operation_failed'
                  : ErrorReporter.codeFor(error)),
          provider: attempt.provider,
          context: context,
        ),
      );
    }
  }

  Future<void> _queueSessionOperation(Future<void> Function() operation) {
    final result = _sessionWrites.then((_) => operation());
    // Keep the actual write pending even when its caller's UI timeout expires.
    _sessionWrites = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace stack) {},
    );
    return result;
  }

  void _rollbackCancelledWrite(_SignInAttempt attempt) {
    if (!attempt.persistenceQueued ||
        attempt.rollbackQueued ||
        attempt.committed) {
      return;
    }
    attempt.rollbackQueued = true;
    unawaited(
      _queueSessionOperation(() async {
        if (_accountRevision != attempt.revision) return;
        final previous = attempt.previousSession;
        if (previous == null) {
          await _clearSession();
        } else {
          await _writeSession(previous);
        }
      }).catchError((Object _) {}),
    );
  }

  /// Closing a sheet cancels its own result, never another sheet's attempt.
  /// SDKs without a cancel API get a bounded grace period before another SSO.
  void cancelSignIn([int? attemptId]) {
    final attempt = _activeSignIn;
    if (attempt == null ||
        (attemptId != null && attempt.id != attemptId) ||
        attempt.committed) {
      return;
    }
    if (!attempt.cancelled.isCompleted) attempt.cancelled.complete();
    attempt.client.close();
    _rollbackCancelledWrite(attempt);
    lastFailure = AuthFailure.cancelled;
    if (attempt.providerPending) {
      _providerHold = attempt;
      _providerHoldTimer?.cancel();
      _providerHoldTimer = Timer(
        const Duration(seconds: 15),
        () => _releaseProviderHold(attempt),
      );
    }
  }

  void _releaseProviderHold(_SignInAttempt attempt) {
    if (!identical(_providerHold, attempt)) return;
    _providerHold = null;
    _providerHoldTimer?.cancel();
    _providerHoldTimer = null;
    _updateSignInBusy();
  }

  /// How long a system sign-in window (Google, Apple) may stay open. Adding an
  /// account to the phone with a password and a confirmation code easily takes
  /// several minutes; the old two-minute limit dropped such sign-ins when the
  /// person finally finished. The limit only guards against a window that
  /// never reports back.
  @visibleForTesting
  static Duration interactiveWindowLimit = const Duration(minutes: 10);

  /// A browser does not always report a closed sign-in window, so the web
  /// limit stays short: it is the only thing that ends such an attempt.
  @visibleForTesting
  static Duration browserWindowLimit = const Duration(minutes: 2);

  /// [timeout] null: the Telegram sheet always resolves when
  /// closed, and typing a password or an SMS code may take longer than any
  /// limit — a timeout there would drop a login that is still in progress.
  ///
  /// [interactive]: the request is a window the person is working in. When it
  /// outlives [timeout], nothing failed — the sign-in was left unfinished, so
  /// it ends like a closed window: no error report, an invitation to try again.
  Future<T> _providerRequest<T>(
    _SignInAttempt attempt,
    Future<T> Function() request, {
    Duration? timeout = const Duration(minutes: 2),
    bool interactive = false,
  }) async {
    attempt.providerPending = true;
    try {
      // The request still starts synchronously from the browser button gesture.
      final pending = request();
      if (timeout == null) return await pending;
      return await pending.timeout(
        timeout,
        onTimeout: interactive ? () => throw const _SignInAbandoned() : null,
      );
    } finally {
      attempt.providerPending = false;
      _releaseProviderHold(attempt);
    }
  }

  Future<bool> _runSignIn(
    String provider,
    Future<bool> Function(_SignInAttempt) action,
  ) async {
    if (isSigningIn) return false;
    if (!BackendConfig.hasNotifier) {
      lastFailure = AuthFailure.server;
      return false;
    }
    final attempt = _SignInAttempt(
      ++_nextSignInId,
      provider,
      _accountRevision,
      hasServerSession && _currentUser != null
          ? {
              'userId': _currentUser!.id,
              'token': _sessionToken,
              'expiresAt': _sessionExpiresAt!.toIso8601String(),
            }
          : null,
    );
    _activeSignIn = attempt;
    // Every new attempt starts clean; only a connection failure of this
    // attempt may leave something to retry.
    _pendingCredential = null;
    lastFailure = AuthFailure.cancelled;
    lastDiagnosticId = null;
    _updateSignInBusy();
    final operation = () async {
      try {
        return await action(attempt);
      } catch (error) {
        if (_wanted(attempt)) _recordSignInError(error, attempt);
        return false;
      }
    }();
    try {
      return await Future.any([
        operation,
        attempt.cancelled.future.then((_) => false),
      ]);
    } finally {
      if (identical(_activeSignIn, attempt)) _activeSignIn = null;
      attempt.client.close();
      _updateSignInBusy();
    }
  }

  void _recordSignInError(Object error, _SignInAttempt attempt) {
    if (error is _SignInAbandoned ||
        (error is SignInWithAppleAuthorizationException &&
            error.code == AuthorizationErrorCode.canceled) ||
        (error is PlatformException &&
            [
              'sign_in_canceled',
              'sign_in_cancelled',
              'canceled',
              'cancelled',
            ].contains(error.code))) {
      lastFailure = AuthFailure.cancelled;
      return;
    }
    final tries = attempt.stats.attempts;
    final errorCode = ErrorReporter.codeFor(error);
    final providerNetwork =
        errorCode == 'network_error' || errorCode == 'sign_in_failed:7';
    lastFailure =
        error is SignInWithAppleAuthorizationException ||
            (attempt.provider == 'apple' && errorCode.startsWith('apple_'))
        ? AuthFailure.appleProvider
        : error is TimeoutException
        ? AuthFailure.timeout
        : isRetryableNetworkError(error) || providerNetwork
        ? AuthFailure.network
        : error is FormatException || error is TypeError
        ? AuthFailure.response
        : AuthFailure.provider;
    // Keep transport codes such as network:tls for the last failed attempt.
    // The attempt count also travels in the existing bounded context field.
    final networkLike = isRetryableNetworkError(error);
    final networkCode = errorCode.startsWith('network:')
        ? errorCode
        : '${error is TimeoutException ? 'timeout' : 'network'}:${tries}x';
    _reportAuth(
      attempt,
      tries > 0 ? 'auth.session' : 'auth.provider',
      error: error,
      code: networkLike && tries > 0 ? networkCode : null,
    );
  }

  @visibleForTesting
  Future<bool> completeSignInForTesting(
    UserProfile profile,
    String credential,
  ) => _runSignIn(
    profile.provider.name,
    (attempt) => _completeSignIn(attempt, profile, credential),
  );

  @visibleForTesting
  void setSessionForTesting({
    UserProfile? user,
    String? token,
    DateTime? expiresAt,
  }) {
    _currentUser = user;
    _sessionToken = token;
    _sessionExpiresAt = expiresAt;
    notifyListeners();
  }

  static const String _prefKeyUser = 'auth_user_profile';

  UserProfile? _currentUser;
  bool _isInitialized = false;
  String? _sessionToken;
  DateTime? _sessionExpiresAt;
  int _accountRevision = 0;
  int get accountRevision => _accountRevision;
  bool get hasServerSession =>
      _sessionToken != null &&
      _sessionExpiresAt != null &&
      DateTime.now().isBefore(_sessionExpiresAt!);
  Map<String, String> get serverHeaders => {
    'content-type': 'application/json',
    'x-pdd-app': BackendConfig.appId,
    if (hasServerSession) 'authorization': 'Bearer $_sessionToken',
  };

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  bool get isDevSession =>
      debugSignInAvailable &&
      _currentUser != null &&
      (_currentUser!.id.startsWith('dev_') ||
          _currentUser!.id.startsWith('debug_') ||
          (_sessionToken?.startsWith('dev_token_') ?? false));

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final info = await PackageInfo.fromPlatform().timeout(
        const Duration(seconds: 2),
      );
      _devPackage = info.packageName.endsWith('.dev');
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_prefKeyUser);
      UserProfile? user;
      if (userJson != null && userJson.isNotEmpty) {
        try {
          user = UserProfile.fromJson(userJson);
        } on FormatException {
          // A retired provider cannot be restored as another account.
          await prefs.remove(_prefKeyUser);
          try {
            await _clearSession();
          } catch (_) {}
        }
      }
      if (user != null) {
        // Миграция/очистка от старых заглушек
        if (user.email == 'apple.user@icloud.com') {
          final rawId = user.id.replaceFirst('apple_', '');
          final cachedEmail = prefs.getString('apple_email_$rawId') ?? '';
          final cachedName = prefs.getString('apple_name_$rawId');
          user = UserProfile(
            id: user.id,
            name:
                cachedName ??
                (cachedEmail.isNotEmpty
                    ? cachedEmail.split('@').first
                    : user.name),
            email: cachedEmail,
            avatarUrl: user.avatarUrl,
            provider: user.provider,
            createdAt: user.createdAt,
          );
          await prefs.setString(_prefKeyUser, user.toJson());
        }
        final isDevId =
            user.id == 'debug_tester' ||
            user.id.startsWith('dev_') ||
            user.id.startsWith('debug_');
        if (!debugSignInAvailable && isDevId) {
          await prefs.remove(_prefKeyUser);
          try {
            await _clearSession();
          } catch (_) {}
        } else if (debugSignInAvailable && isDevId) {
          Map<String, dynamic>? session;
          try {
            session = await AuthSessionStore.read();
          } catch (_) {}
          final expiry = DateTime.tryParse(
            session?['expiresAt'] as String? ?? '',
          );
          if (session?['userId'] == user.id &&
              session?['token'] is String &&
              expiry != null &&
              expiry.isAfter(DateTime.now())) {
            _sessionToken = session!['token'] as String;
            _sessionExpiresAt = expiry;
          } else {
            final expires = DateTime.now().add(const Duration(days: 30));
            _sessionToken = 'dev_token_${user.id}';
            _sessionExpiresAt = expires;
            try {
              await _writeSession({
                'userId': user.id,
                'token': _sessionToken,
                'expiresAt': expires.toIso8601String(),
              });
            } catch (_) {}
          }
          _currentUser = user;
        } else {
          Map<String, dynamic>? session;
          try {
            session = await AuthSessionStore.read();
          } catch (_) {}
          final expiry = DateTime.tryParse(
            session?['expiresAt'] as String? ?? '',
          );
          if (session?['userId'] == user.id &&
              session?['token'] is String &&
              expiry != null &&
              expiry.isAfter(DateTime.now())) {
            _sessionToken = session!['token'] as String;
            _sessionExpiresAt = expiry;
            _currentUser = user;
          } else {
            // Legacy cached profiles are not proof of identity. Re-login is
            // required once after this update; local progress is preserved.
            await prefs.remove(_prefKeyUser);
          }
        }
      }
      _isInitialized = true;
      notifyListeners();
      await PremiumService.instance.onAuthChanged(
        _currentUser,
        waitForSync: false,
      );
    } catch (e) {
      debugPrint('AuthService: init error: $e');
    }
  }

  static const String googleClientId = String.fromEnvironment(
    'IL_GOOGLE_IOS_CLIENT_ID',
  );

  // A browser must use a Web application OAuth client, never the iOS client.
  static const String googleWebClientId = String.fromEnvironment(
    'IL_GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static bool? _debugSignInOverride;
  @visibleForTesting
  static void setDebugSignInAvailableForTesting(bool? value) {
    _debugSignInOverride = value;
  }

  @visibleForTesting
  static void setDevPackageForTesting(bool value) {
    _devPackage = value;
  }

  /// Debug builds only (`--dart-define=GAME_DEBUG=true` or dev package): a local
  /// account without an OAuth provider, so a dev-signed APK (its package and SHA-1
  /// are not registered with Google) can still exercise the
  /// signed-in features. Never available in store builds.
  /// Also the side-by-side test install (`-Pdev`, package `*.dev`), which is
  /// a release build: the store package never ends in `.dev`.
  static bool get debugSignInAvailable =>
      _debugSignInOverride ??
      (_devPackage ||
          (const bool.fromEnvironment('GAME_DEBUG') &&
              (kDebugMode || const bool.fromEnvironment('GAME_DEBUG_DEVICE'))));
  static bool _devPackage = false;

  Future<bool> signInDebug({String? accountId, String? name}) async {
    if (!debugSignInAvailable) return false;
    cancelSignIn();
    _accountRevision++;
    final id = accountId ?? 'dev_tester_1';
    final userName =
        name ??
        (id == 'dev_tester_2'
            ? 'Тестировщик 2'
            : (id == 'debug_tester' ? 'Тестировщик' : 'Тестировщик 1'));
    final user = UserProfile(
      id: id,
      name: userName,
      email: '$id@example.com',
      avatarUrl: null,
      provider: AuthProviderType.google,
      createdAt: DateTime.now(),
    );
    _currentUser = user;
    final expires = DateTime.now().add(const Duration(days: 30));
    _sessionToken = 'dev_token_$id';
    _sessionExpiresAt = expires;

    await _queueSessionOperation(() async {
      try {
        await _writeSession({
          'userId': id,
          'token': _sessionToken,
          'expiresAt': expires.toIso8601String(),
        });
      } catch (_) {}
      await _saveUser();
    });

    notifyListeners();
    await PremiumService.instance.onAuthChanged(_currentUser);
    return true;
  }

  /// ConnectionResult of Google Play services on Android (0 — available).
  /// null when the check itself is unavailable: then sign-in is attempted.
  @visibleForTesting
  static Future<int?> Function() googleServicesStatus = () async {
    try {
      return await const MethodChannel(
        'pdd/google_services',
      ).invokeMethod<int>('status').timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  };

  Future<bool> signInForReview(String code) => _runSignIn(
    'review',
    (attempt) => _completeCredential(
      attempt,
      code.trim(),
      expectedUserId: 'review_play_il',
    ),
  );

  Future<bool> signInWithGoogle() => _runSignIn('google', (attempt) async {
    if (kIsWeb) {
      throw StateError('Web sign-in must use the Google Identity button');
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Without the services the Google screen returns no result at all
      // (sign_in_failed on Huawei and phones without Google).
      final status = await googleServicesStatus();
      if (!_wanted(attempt)) return false;
      if (status != null && status != 0) {
        lastFailure = AuthFailure.googleServices;
        _reportAuth(attempt, 'auth.provider', code: 'gms_unavailable:$status');
        return false;
      }
    }
    final googleSignIn = GoogleSignIn(
      scopes: ['email', 'profile'],
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? googleClientId
          : null,
      serverClientId: googleWebClientId.isEmpty ? null : googleWebClientId,
    );
    final account = await _providerRequest(
      attempt,
      googleSignIn.signIn,
      timeout: interactiveWindowLimit,
      interactive: true,
    );
    return account == null || !_wanted(attempt)
        ? false
        : await _completeGoogleAccount(attempt, account);
  });

  /// Receives an account from Google's official web Identity button.
  Future<bool> signInWithGoogleWebAccount(GoogleSignInAccount account) =>
      _runSignIn(
        'google',
        (attempt) => _completeGoogleAccount(attempt, account),
      );

  Future<bool> signInWithGoogleWeb(Future<String> Function() request) =>
      _runSignIn('google', (attempt) async {
        // request opens Google's window synchronously from the button gesture.
        // A browser does not always report a closed window: the limit ends
        // such an attempt quietly instead of showing a failure.
        final credential = await _providerRequest(
          attempt,
          request,
          timeout: browserWindowLimit,
          interactive: true,
        );
        return _wanted(attempt)
            ? await _completeCredential(attempt, credential)
            : false;
      });

  /// The server resolves the account from Google's verified OAuth token.
  Future<bool> signInWithGoogleWebToken(String credential) => _runSignIn(
    'google',
    (attempt) => _completeCredential(attempt, credential),
  );

  Future<bool> _completeGoogleAccount(
    _SignInAttempt attempt,
    GoogleSignInAccount account,
  ) async {
    if (!_wanted(attempt)) return false;
    final authentication = await _providerRequest(
      attempt,
      () => account.authentication,
    );
    if (!_wanted(attempt)) return false;
    final profile = UserProfile(
      id: 'google_${account.id}',
      name: account.displayName?.isNotEmpty == true
          ? account.displayName!
          : account.email.split('@').first,
      email: account.email,
      avatarUrl: account.photoUrl,
      provider: AuthProviderType.google,
      createdAt: DateTime.now(),
    );
    final credential = authentication.idToken;
    return _completeSignIn(attempt, profile, credential);
  }

  /// Извлечение email из identityToken (JWT) от Apple
  static String? _extractEmailFromJwt(String? identityToken) =>
      jwtClaim(identityToken, 'email');

  /// A string claim of an identity token (payload only: the server verifies
  /// the signature). Null when the token or the claim is missing.
  @visibleForTesting
  static String? jwtClaim(String? identityToken, String claim) {
    if (identityToken == null || identityToken.isEmpty) return null;
    try {
      final parts = identityToken.split('.');
      if (parts.length < 2) return null;
      var payload = parts[1];
      // Normalize base64 padding
      while (payload.length % 4 != 0) {
        payload += '=';
      }
      final decoded = utf8.decode(base64Url.decode(payload));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      final value = map[claim] as String?;
      if (value != null && value.isNotEmpty) {
        return value;
      }
    } catch (e) {
      debugPrint('AuthService: error decoding Apple identityToken: $e');
    }
    return null;
  }

  static Future<AuthorizationCredentialAppleID> _iosAppleCredential() async {
    const channel = MethodChannel('il/apple_sign_in');
    final fields = await channel.invokeMapMethod<String, String>('signIn');
    if (fields == null ||
        (fields['userIdentifier'] ?? '').isEmpty ||
        (fields['identityToken'] ?? '').isEmpty) {
      throw PlatformException(code: 'apple_invalidResponse');
    }
    return AuthorizationCredentialAppleID(
      userIdentifier: fields['userIdentifier'],
      identityToken: fields['identityToken'],
      authorizationCode: fields['authorizationCode'] ?? '',
      givenName: fields['givenName'],
      familyName: fields['familyName'],
      email: fields['email'],
      state: null,
    );
  }

  Future<bool> signInWithApple() => _runSignIn('apple', (attempt) async {
    if (kIsWeb) {
      final state = webOAuthReturnState(newWebOAuthState());
      await startWebOAuth(
        'apple',
        Uri.https('appleid.apple.com', '/auth/authorize', {
          'client_id': 'online.pdddrive.israel.auth',
          'redirect_uri': '${BackendConfig.notifierUrl}/auth/apple/callback',
          'response_type': 'code id_token',
          'response_mode': 'form_post',
          'scope': 'name email',
          'state': state,
          'nonce': newWebOAuthState(),
        }),
      );
    }
    final AuthorizationCredentialAppleID credential;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // Only present Apple authorization from an active app, once per tap.
      // At startup the first lifecycle notification may not have arrived yet.
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        final resumed = Completer<void>();
        final listener = AppLifecycleListener(
          onResume: () {
            if (!resumed.isCompleted) resumed.complete();
          },
        );
        try {
          await Future.any([
            resumed.future,
            attempt.cancelled.future,
          ]).timeout(const Duration(seconds: 3), onTimeout: () {});
        } finally {
          listener.dispose();
        }
        if (!_wanted(attempt)) return false;
        if (WidgetsBinding.instance.lifecycleState !=
            AppLifecycleState.resumed) {
          throw const _SignInAbandoned();
        }
      }
      credential = await _providerRequest(
        attempt,
        _iosAppleCredential,
        timeout: interactiveWindowLimit,
        interactive: true,
      );
    } else {
      credential = await _providerRequest(
        attempt,
        () => SignInWithApple.getAppleIDCredential(
          scopes: [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
          webAuthenticationOptions: WebAuthenticationOptions(
            clientId: 'online.pdddrive.israel.auth',
            redirectUri: Uri.parse(
              '${BackendConfig.notifierUrl}/auth/apple/callback',
            ),
          ),
        ),
        timeout: browserWindowLimit,
        interactive: true,
      );
    }

    return _wanted(attempt)
        ? await _completeAppleSignIn(attempt, credential)
        : false;
  });

  Future<bool> _completeAppleSignIn(
    _SignInAttempt attempt,
    AuthorizationCredentialAppleID credential,
  ) async {
    if (!_wanted(attempt)) return false;
    // The web flow returns no userIdentifier: the token's `sub` is the
    // same Apple user id (the server verifies it and keys the account by it).
    final userIdentifier =
        credential.userIdentifier ??
        jwtClaim(credential.identityToken, 'sub') ??
        '';
    if (userIdentifier.isEmpty || credential.identityToken == null) {
      lastFailure = AuthFailure.provider;
      _reportAuth(attempt, 'auth.provider', code: 'missing_credential');
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    if (!_wanted(attempt)) return false;

    // 1. Имя пользователя (Apple возвращает fullName только при первом входе)
    String? rawName = [
      credential.givenName,
      credential.familyName,
    ].where((s) => s != null && s.trim().isNotEmpty).join(' ').trim();
    if (rawName.isNotEmpty && userIdentifier.isNotEmpty) {
      await prefs.setString('apple_name_$userIdentifier', rawName);
    } else if (rawName.isEmpty && userIdentifier.isNotEmpty) {
      rawName = prefs.getString('apple_name_$userIdentifier') ?? '';
    }

    // 2. Email пользователя (из credential, JWT identityToken или кэша)
    String? email = credential.email?.trim();
    if (email == null || email.isEmpty) {
      email = _extractEmailFromJwt(credential.identityToken);
    }
    if (email != null && email.isNotEmpty && userIdentifier.isNotEmpty) {
      await prefs.setString('apple_email_$userIdentifier', email);
    } else if ((email == null || email.isEmpty) && userIdentifier.isNotEmpty) {
      email = prefs.getString('apple_email_$userIdentifier') ?? '';
    }

    // 3. Формирование отображаемого имени
    String displayName = rawName.isNotEmpty ? rawName : '';
    if (displayName.isEmpty) {
      if (email != null &&
          email.isNotEmpty &&
          !email.contains('privaterelay')) {
        final prefix = email.split('@').first;
        displayName = prefix.isNotEmpty
            ? prefix[0].toUpperCase() + prefix.substring(1)
            : 'Apple ID';
      } else {
        displayName = 'Apple ID';
      }
    }

    final finalEmail = email ?? '';

    final profile = UserProfile(
      id: 'apple_$userIdentifier',
      name: displayName,
      email: finalEmail,
      avatarUrl: null,
      provider: AuthProviderType.apple,
      createdAt: DateTime.now(),
    );

    return await _completeCredential(
      attempt,
      credential.identityToken,
      expectedUserId: profile.id,
      name: profile.name,
      authorizationCode: credential.authorizationCode,
    );
  }

  Future<bool> completeWebSignIn(Map<String, String> params) {
    final provider = params['provider'] ?? 'unknown';
    return _runSignIn(provider, (attempt) async {
      if (params['error'] != null) {
        lastFailure = params['error'] == 'access_denied'
            ? AuthFailure.cancelled
            : params['error'] == 'invalid_state'
            ? AuthFailure.response
            : AuthFailure.provider;
        return false;
      }
      if (provider == 'apple') {
        final token = params['id_token'];
        final nonce = params['expected_nonce'];
        if (nonce == null ||
            nonce.isEmpty ||
            jwtClaim(token, 'nonce') != nonce) {
          lastFailure = AuthFailure.response;
          return false;
        }
        return await _completeAppleSignIn(
          attempt,
          AuthorizationCredentialAppleID(
            authorizationCode: params['code'] ?? '',
            identityToken: token,
            userIdentifier: null,
            givenName: params['firstName'],
            familyName: params['lastName'],
            email: null,
            state: params['state'],
          ),
        );
      }
      lastFailure = AuthFailure.response;
      return false;
    });
  }

  Future<bool> signInWithTelegram(BuildContext context) =>
      _runSignIn('telegram', (attempt) async {
        final result = await _providerRequest(
          attempt,
          () => TelegramAuthSheet.show(context),
          timeout: null,
        );
        if (result != null) {
          if (!_wanted(attempt)) return false;
          return await _acceptServerSession(
            attempt,
            user: result.user,
            token: result.token,
            expiresAt: result.expiresAt,
          );
        }
        return false;
      });

  Future<bool> completeServerSession({
    required UserProfile user,
    required String token,
    required DateTime expiresAt,
  }) => _runSignIn(
    user.provider.name,
    (attempt) => _acceptServerSession(
      attempt,
      user: user,
      token: token,
      expiresAt: expiresAt,
    ),
  );

  Future<bool> _acceptServerSession(
    _SignInAttempt attempt, {
    required UserProfile user,
    Object? profile,
    required String token,
    required DateTime expiresAt,
  }) async {
    if (!_wanted(attempt)) return false;
    if (user.provider.name != attempt.provider ||
        !user.id.startsWith('${attempt.provider}_') ||
        user.id.length <= attempt.provider.length + 1 ||
        token.isEmpty ||
        !expiresAt.isAfter(DateTime.now())) {
      lastFailure = AuthFailure.response;
      _reportAuth(attempt, 'auth.session', code: 'invalid_response');
      return false;
    }
    final avatarPrefs = await SharedPreferences.getInstance();
    if (!_wanted(attempt)) return false;
    var temporarySession = false;
    attempt.persistenceQueued = true;
    try {
      await _queueSessionOperation(() async {
        // A UI timeout can already have committed this verified session in
        // memory. Persist it later only while it is still the current account.
        final stillCurrent =
            attempt.committed &&
            attempt.committedRevision == _accountRevision &&
            _currentUser?.id == user.id;
        if (!_wanted(attempt) && !stillCurrent) return;
        await _writeSession({
          'userId': user.id,
          'token': token,
          'expiresAt': expiresAt.toIso8601String(),
        });
      }).timeout(const Duration(seconds: 5));
    } catch (_) {
      temporarySession = true;
      debugPrint(
        'AuthService: session storage unavailable; using memory session',
      );
    }
    if (!_wanted(attempt)) {
      _rollbackCancelledWrite(attempt);
      return false;
    }
    _sessionToken = token;
    _sessionExpiresAt = expiresAt;
    final base = user.withProfile(
      useDefault:
          user.useDefaultAvatar ||
          (avatarPrefs.getBool('default_avatar_${user.id}') ?? false),
    );
    // Legacy sessions do not include independent profile settings.
    _currentUser = base.withServerProfile(profile) ?? base;
    sessionIsTemporary = temporarySession;
    lastFailure = null;
    attempt.committed = true;
    final committedRevision = ++_accountRevision;
    attempt.committedRevision = committedRevision;
    await _saveUser();
    if (_accountRevision != committedRevision) return false;
    notifyListeners();
    await PremiumService.instance.onAuthChanged(user);
    if (_accountRevision != committedRevision) return false;
    unawaited(ProgressSyncService.instance.syncWithServer());
    return true;
  }

  Future<bool> _completeSignIn(
    _SignInAttempt attempt,
    UserProfile profile,
    String? credential,
  ) => _completeCredential(
    attempt,
    credential,
    expectedUserId: profile.id,
    name: profile.name,
  );

  Future<bool> _completeCredential(
    _SignInAttempt attempt,
    String? credential, {
    String? expectedUserId,
    String? name,
    String? authorizationCode,
    // A retry keeps the original deadline: repeating must not extend the life
    // of a provider confirmation.
    DateTime? retryUntil,
  }) async {
    if (!_wanted(attempt)) return false;
    final provider = attempt.provider;
    if (credential == null ||
        credential.isEmpty ||
        !BackendConfig.hasNotifier) {
      lastFailure = AuthFailure.provider;
      _reportAuth(attempt, 'auth.session', code: 'missing_credential');
      return false;
    }
    Map<String, dynamic> metadata = {};
    try {
      metadata = await InstallReporter.clientMetadata().timeout(
        const Duration(seconds: 2),
      );
    } catch (_) {}
    if (!_wanted(attempt)) return false;
    // Сессия выдаётся без записи на сервере — повторить запрос безопасно.
    final stats = attempt.stats;
    final http.Response response;
    try {
      response = await sendWithRetry(
        (host) => attempt.client.post(
          Uri.parse('$host/api/auth/session'),
          headers: serverHeaders,
          body: jsonEncode({
            'provider': provider,
            'credential': credential,
            'name': ?name,
            if (authorizationCode != null && authorizationCode.isNotEmpty)
              'authorizationCode': authorizationCode,
            'platform': metadata['platform'],
            'appVersion': metadata['version'],
            'device': metadata['device'],
          }),
        ),
        hosts: BackendConfig.notifierHosts,
        stillWanted: () => _wanted(attempt),
        stats: stats,
        acceptLateSuccess: true,
        // Only session issuance is safe to retry. A temporary provider/JWKS
        // outage must not be shown as rejected credentials after one HTTP reply.
        retryStatusCodes: const {500, 502, 503, 504},
      );
    } catch (error) {
      // The account is confirmed; only our server was out of reach. Keep the
      // confirmation briefly so "Retry" does not reopen the provider window.
      if (_wanted(attempt) && isRetryableNetworkError(error)) {
        _pendingCredential = _PendingCredential(
          provider: provider,
          credential: credential,
          expectedUserId: expectedUserId,
          name: name,
          authorizationCode: authorizationCode,
          until: retryUntil,
        );
      }
      rethrow;
    }
    if (!_wanted(attempt)) return false;
    final diagnosticId = response.headers['x-auth-diagnostic-id'];
    if (diagnosticId != null &&
        RegExp(r'^[a-f0-9-]{36}$').hasMatch(diagnosticId)) {
      lastDiagnosticId = diagnosticId;
    }
    if (response.statusCode != 200) {
      lastFailure = response.statusCode == 403
          ? AuthFailure.appKey
          : response.statusCode == 401
          ? AuthFailure.credential
          : AuthFailure.server;
      return false;
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final user = UserProfile.fromMap(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    final token = data['token'] as String;
    final expiry = DateTime.parse(data['expiresAt'] as String);
    if (user.provider.name != provider ||
        !user.id.startsWith('${provider}_') ||
        user.id.length <= provider.length + 1 ||
        (expectedUserId != null && user.id != expectedUserId) ||
        token.isEmpty ||
        !expiry.isAfter(DateTime.now())) {
      lastFailure = AuthFailure.response;
      _reportAuth(attempt, 'auth.session', code: 'invalid_response');
      return false;
    }
    final accepted = await _acceptServerSession(
      attempt,
      user: user,
      profile: data['profile'],
      token: token,
      expiresAt: expiry,
    );
    if (!accepted) return false;
    // Вход удался, но потребовался повтор или запасной адрес — это сигнал о
    // плохой связи у части пользователей, хотя на экране ошибки не было.
    if (stats.neededRecovery) {
      _reportAuth(
        attempt,
        'auth.recovered',
        code: stats.host == BackendConfig.notifierUrl
            ? 'retry_ok:${stats.attempts}x'
            : 'fallback_ok:${stats.attempts}x',
      );
    }
    return true;
  }

  Future<void> signOut() async {
    if (_signingOut) return;
    final oldUserId = _currentUser?.id;
    final oldHeaders = serverHeaders;
    final hadSession = hasServerSession;
    final wasDevSession = isDevSession;
    cancelSignIn();
    _pendingCredential = null;
    _signingOut = true;
    _updateSignInBusy();
    try {
      _accountRevision++;
      _sessionToken = null;
      _sessionExpiresAt = null;
      _currentUser = null;
      sessionIsTemporary = false;
      ProgressSyncService.instance.cancel();
      // Remove account state before any slow network or platform sign-out.
      notifyListeners();
      final premiumLogout = PremiumService.instance.onAuthChanged(null);
      await SupportChatService.clearAccountCache(oldUserId);
      if (hadSession && !wasDevSession) {
        unawaited(
          http
              .post(NotifierApi.uri('/api/auth/logout'), headers: oldHeaders)
              .timeout(const Duration(seconds: 8))
              .catchError((_) => http.Response('', 503)),
        );
      }
      try {
        await _queueSessionOperation(
          _clearSession,
        ).timeout(const Duration(seconds: 5));
      } catch (_) {}
      try {
        if (!wasDevSession) {
          try {
            final googleSignIn = GoogleSignIn(
              clientId: kIsWeb ? googleWebClientId : null,
            );
            if (kIsWeb ||
                await googleSignIn.isSignedIn().timeout(
                  const Duration(seconds: 5),
                )) {
              await googleSignIn.signOut().timeout(const Duration(seconds: 5));
            }
          } catch (_) {}
        }
        _currentUser = null;
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefKeyUser);
        await premiumLogout;
      } catch (e) {
        debugPrint('AuthService: sign out error: $e');
      }
    } finally {
      _signingOut = false;
      _updateSignInBusy();
    }
  }

  /// Removes the account on the server and signs out locally after confirmation.
  Future<bool> deleteAccount() async {
    if (_deletingAccount || _currentUser == null) return false;
    cancelSignIn();
    _deletingAccount = true;
    _updateSignInBusy();
    try {
      var deleted = false;
      var requiresAppleRevocation = false;
      var pendingAppleRevocation = false;
      appleManualRevocationUrl = null;
      appleRevocationPending = false;
      final user = _currentUser;
      final revision = _accountRevision;
      try {
        if (user != null && (BackendConfig.hasNotifier || isDevSession)) {
          final resp = await NotifierApi.post(
            '/api/user/delete',
            idempotent: false,
            headers: serverHeaders,
            body: jsonEncode({'userId': user.id}),
          ).timeout(const Duration(seconds: 10));
          if (resp.statusCode == 200) {
            final body = jsonDecode(resp.body);
            deleted =
                body is Map && body['ok'] == true && body['deleted'] == user.id;
            requiresAppleRevocation =
                deleted &&
                user.provider == AuthProviderType.apple &&
                body['appleRevocation'] == 'manual_required';
            pendingAppleRevocation =
                deleted &&
                user.provider == AuthProviderType.apple &&
                body['appleRevocation'] == 'pending';
          }
        }
      } catch (e) {
        debugPrint('AuthService: delete account error: $e');
      }
      if (!deleted) return false;
      if (revision != _accountRevision) return true;
      if (user != null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await PremiumService.instance.forgetDeletedAccount(prefs, user.id);
          await prefs.remove('default_avatar_${user.id}');
          await prefs.remove('rating_overview_cache_v1:${user.id}');
          await prefs.remove('rating_overview_v1:${user.id}');
        } catch (_) {}
      }
      appleRevocationPending = pendingAppleRevocation;
      if (requiresAppleRevocation) {
        // Use a fixed Apple URL; never open an arbitrary URL from a response.
        appleManualRevocationUrl = Uri.parse(
          'https://account.apple.com/account/manage',
        );
      }
      try {
        await signOut();
      } catch (e) {
        debugPrint('AuthService: sign out after delete error: $e');
      }
      return deleted;
    } finally {
      _deletingAccount = false;
      _updateSignInBusy();
    }
  }

  Future<bool> editProfile({
    required String owner,
    required int accountRevision,
    String? name,
    String? avatar,
    Uint8List? photo,
  }) async {
    final user = _currentUser;
    if (user == null ||
        user.id != owner ||
        accountRevision != _accountRevision ||
        !hasServerSession) {
      return false;
    }
    try {
      final response = await NotifierApi.post(
        '/api/user/profile',
        idempotent: false,
        headers: serverHeaders,
        body: jsonEncode({
          'id': owner,
          if (name != null) 'nickname': name == user.providerName ? null : name,
          'avatar': ?avatar,
          if (avatar == 'photo' && photo != null) 'photo': base64Encode(photo),
        }),
      );
      if (response.statusCode != 200) return false;
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['ok'] == true &&
          await applyProfileSettings(data['profile'], accountRevision);
    } catch (_) {
      return false;
    }
  }

  // Profile edits and the background account sync can finish out of order.
  Future<bool> applyProfileSettings(
    Object? settings,
    int accountRevision,
  ) async {
    final user = _currentUser;
    if (user == null || accountRevision != _accountRevision) return false;
    final updated = user.withServerProfile(settings);
    if (updated == null) return false;
    if (identical(user, updated)) return true;
    _currentUser = updated;
    notifyListeners();
    await _saveUser();
    return accountRevision == _accountRevision && _currentUser?.id == user.id;
  }

  Future<void> _saveUser() async {
    if (_currentUser == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final active = _currentUser;
      if (active != null) await prefs.setString(_prefKeyUser, active.toJson());
    } catch (e) {
      debugPrint('AuthService: save user error: $e');
    }
  }
}
