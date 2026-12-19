import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/services/iap_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('The first release permits practice without granting paid status', () {
    expect(CountryConfig.storeSales, isFalse);
    expect(IapService.instance.supportsStoreBilling, isFalse);
    final service = PremiumService.instance;
    expect(service.isPremium, isFalse);
    expect(service.hasPracticeAccess, isTrue);
    expect(service.canAccessFeed, isTrue);
  });
  test('Israeli store and public links use the matching locale and host', () {
    const config = CountryConfig.current;
    expect(config.appStoreId, '6849475542');
    expect(config.androidPackageName, 'online.pdddrive.israel');
    for (final language in ['he', 'en', 'ru']) {
      for (final url in [config.sourceUrl, config.termsUrl, config.privacyUrl]) {
        final uri = config.localizedPage(url, language);
        expect(uri.scheme, 'https');
        expect(uri.host, 'pdd-israel-api.sergei-pdd.workers.dev');
        expect(uri.queryParameters['lang'], language);
      }
    }
  });
}
