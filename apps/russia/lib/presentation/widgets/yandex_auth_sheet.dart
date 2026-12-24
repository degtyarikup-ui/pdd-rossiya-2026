import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:pdd_app/data/services/yandex_native_auth.dart';
import 'package:pdd_app/data/services/web_oauth_redirect_stub.dart'
    if (dart.library.js_interop) 'package:pdd_app/data/services/web_oauth_redirect.dart';
import 'package:webview_flutter/webview_flutter.dart';

class YandexAuthResult {
  final String token;
  const YandexAuthResult(this.token);
}

/// Only an explicit, matched success may leave the WebView as a credential.
/// Keep provider text and the redirected URL out of logs.
({String? token, String? failure}) parseYandexCallback(
  String fragment,
  String expectedState,
) {
  const invalid = (token: null, failure: 'invalid_response');
  late final Map<String, String> params;
  try {
    params = Uri.splitQueryString(fragment);
  } on FormatException {
    return invalid;
  } on ArgumentError {
    return invalid;
  }
  // A delayed callback from an earlier WebView request must not dismiss
  // the current attempt, including when that callback was a cancellation.
  if (params.containsKey('state') && params['state'] != expectedState) {
    return (token: null, failure: 'stale_state');
  }
  if (params['error'] == 'access_denied') return (token: null, failure: null);
  if (params['state'] != expectedState || expectedState.isEmpty) return invalid;
  final error = params['error'];
  if (error != null) {
    final code = switch (error) {
      'invalid_client' ||
      'unauthorized_client' ||
      'invalid_scope' ||
      'invalid_request' ||
      'unsupported_response_type' => 'provider_rejected:configuration',
      'server_error' ||
      'temporarily_unavailable' => 'provider_rejected:temporary',
      _ => 'provider_rejected',
    };
    return (token: null, failure: code);
  }
  final token = params['access_token'];
  if (token == null || token.isEmpty) return invalid;
  return (token: token, failure: null);
}

class YandexAuthSheet extends StatefulWidget {
  const YandexAuthSheet({super.key});

  static Future<YandexAuthResult?> show(BuildContext context) {
    HapticFeedbackHelper.tap();
    // В браузере — переход в той же вкладке, без всплывающих окон.
    if (kIsWeb) return _signInOnWeb();
    if (defaultTargetPlatform == TargetPlatform.iOS) return _signInOnIos();
    return showModalBottomSheet<YandexAuthResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const YandexAuthSheet(),
    );
  }

  /// The same-tab flow works in iPhone browsers that block OAuth popups.
  static Future<YandexAuthResult?> _signInOnWeb() async {
    final state = _randomState();
    // A distinct callback URL also avoids an older cached popup-only page.
    final redirect = Uri.base
        .resolve('yandex-auth.html')
        .replace(queryParameters: {'flow': 'redirect'})
        .toString();
    final url = Uri.https('oauth.yandex.ru', '/authorize', {
      'response_type': 'token',
      'client_id': AuthService.yandexClientId,
      'redirect_uri': redirect,
      'state': state,
    });
    await startWebOAuth('yandex', url);
  }

  static Future<YandexAuthResult?> _signInOnIos() async {
    final token = await YandexNativeAuth.signIn();
    if (token == null) return null;
    return YandexAuthResult(token);
  }

  static String _randomState() => List.generate(
    32,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  @override
  State<YandexAuthSheet> createState() => _YandexAuthSheetState();
}

class _YandexAuthSheetState extends State<YandexAuthSheet> {
  late final WebViewController _controller;
  late String _oauthState;
  bool _callbackFailed = false;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isProcessingToken = false;
  static const String _redirectScheme = 'ru.pdd.pddapp://oauth';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            _checkUrlForToken(url);
          },
          onPageFinished: (url) {
            if (mounted) {
              setState(() => _isLoading = false);
            }
            _checkUrlForToken(url);
          },
          onNavigationRequest: (request) {
            if (_isRedirect(request.url)) {
              _checkUrlForToken(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            // The WebView cannot open our app scheme itself; that redirect
            // carries the token and is handled above, it is not a failure.
            if (error.isForMainFrame != true ||
                (error.url != null && _isRedirect(error.url!))) {
              return;
            }
            ErrorReporter.report(
              ErrorCategory.auth,
              'yandex.webview',
              code: 'page_load_failed:${error.errorType?.name ?? 'unknown'}',
              provider: 'yandex',
            );
            if (mounted && !_isProcessingToken) {
              setState(() {
                _isLoading = false;
                _loadFailed = true;
              });
            }
          },
        ),
      )
      ..loadRequest(_nextRequest());
  }

  Uri _nextRequest() {
    _oauthState = YandexAuthSheet._randomState();
    return Uri.https('oauth.yandex.ru', '/authorize', {
      'response_type': 'token',
      'client_id': AuthService.yandexClientId,
      'redirect_uri': _redirectScheme,
      'state': _oauthState,
    });
  }

  void _retryLoad() {
    setState(() {
      _loadFailed = false;
      _callbackFailed = false;
      _isProcessingToken = false;
      _isLoading = true;
    });
    _controller.loadRequest(_nextRequest());
  }

  bool _isRedirect(String url) {
    final uri = Uri.tryParse(url);
    final redirect = Uri.parse(_redirectScheme);
    return uri != null &&
        uri.scheme == redirect.scheme &&
        uri.host == redirect.host &&
        uri.path == redirect.path &&
        !uri.hasPort &&
        uri.userInfo.isEmpty;
  }

  void _checkUrlForToken(String url) {
    if (!mounted || _isProcessingToken || !_isRedirect(url)) return;
    final result = parseYandexCallback(Uri.parse(url).fragment, _oauthState);
    if (result.failure == 'stale_state') return;
    _isProcessingToken = true;
    if (result.failure case final failure?) {
      ErrorReporter.report(
        ErrorCategory.auth,
        'yandex.callback',
        code: failure,
        provider: 'yandex',
      );
      setState(() {
        _isLoading = false;
        _callbackFailed = true;
      });
      return;
    }
    final token = result.token;
    Navigator.of(context).pop(token == null ? null : YandexAuthResult(token));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Container(
      height: screenHeight * 0.88,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                8,
                8,
                8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFC3F1D),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text(
                            'Я',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        appL10n.yandexSignInTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_isLoading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: Color(0xFFFC3F1D),
                backgroundColor: Colors.transparent,
              ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: _loadFailed || _callbackFailed
                    ? _LoadFailedView(
                        onRetry: _retryLoad,
                        callbackFailed: _callbackFailed,
                      )
                    : WebViewWidget(controller: _controller),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown instead of the WebView's own error page, which offers no way back.
class _LoadFailedView extends StatelessWidget {
  const _LoadFailedView({required this.onRetry, required this.callbackFailed});

  final bool callbackFailed;

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              callbackFailed
                  ? Icons.error_outline_rounded
                  : Icons.wifi_off_rounded,
              size: 40,
              color: colors.secondaryText,
            ),
            const SizedBox(height: 12),
            Text(
              callbackFailed
                  ? appL10n.authErrorProvider
                  : appL10n.yandexPageLoadFailed,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: colors.primaryText),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFC3F1D),
                foregroundColor: Colors.white,
              ),
              child: Text(appL10n.yandexPageRetry),
            ),
          ],
        ),
      ),
    );
  }
}
