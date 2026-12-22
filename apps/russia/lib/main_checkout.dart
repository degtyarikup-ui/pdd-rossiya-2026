import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/web_checkout_route.dart';
import 'package:pdd_app/data/services/web_oauth_redirect_stub.dart'
    if (dart.library.js_interop) 'package:pdd_app/data/services/web_oauth_redirect.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/premium_web_checkout_screen.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

// This entry runs only on the web payment route, independent of the public
// app and the school login build. Keep checkout preferences separate as well.
Future<void> main() async {
  if (!BackendConfig.checkoutOnly || BackendConfig.notifierSecret.isNotEmpty) {
    throw StateError('Use the standalone checkout build');
  }
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setPrefix('pdd_sbp.');
  final returned = takeWebOAuthReturn();
  final route =
      WebCheckoutRoute.resolve(Uri.base, returned) ?? const WebCheckoutRoute();
  await initAppDateFormatting();
  await NotifierRoute.restore().timeout(
    const Duration(seconds: 1),
    onTimeout: () {},
  );
  await PremiumService.instance.init();
  await AuthService.instance.init();
  final navigator = GlobalKey<NavigatorState>();
  runApp(
    ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: navigator,
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: PremiumWebCheckoutScreen(
          initialTier: route.tier,
          campaignId: route.campaignId,
        ),
      ),
    ),
  );
  if (returned != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = navigator.currentContext;
      if (context != null) {
        AuthModalSheet.show(
          context,
          initialAction: () => AuthService.instance.completeWebSignIn(returned),
        );
      }
    });
  }
}
