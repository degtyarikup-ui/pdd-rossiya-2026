import unittest

from check_secrets import scan_lines, scan_path


class CheckSecretsTest(unittest.TestCase):
    def test_blocks_forbidden_paths(self):
        for bad in [
            ".env",
            "apps/israel/.env.prod",
            "apps/israel/secrets/api.json",
            "apps/israel/android/key.properties",
            "apps/israel/android/release.keystore",
            "apps/israel/ios/Runner/GoogleService-Info.plist",
            "apps/israel/android/app/google-services.json",
            "service-account-prod.json",
        ]:
            self.assertTrue(scan_path(bad), f"Expected {bad} to be blocked")

    def test_allows_safe_paths(self):
        for ok in [
            "AGENTS.md",
            "apps/israel/lib/israel_config.dart",
            "apps/israel/assets/content/sample_bank.json",
            ".github/workflows/ci.yml",
        ]:
            self.assertEqual(scan_path(ok), [], f"Expected {ok} to be allowed")

    def test_detects_token_patterns_and_hardcoded_passwords(self):
        # Construct synthetic fixtures dynamically so static scanners don't false-positive on test source.
        fake_google = "AIza" + "SyAbCdEfGhIjKlMnOpQrStUvWxYz1234567"
        fake_pem = "-----BEGIN " + "PRIVATE KEY-----"
        fake_lines = [
            f'const key = "{fake_google}";',
            'const team = "DEVELOPMENT_TEAM = 6FGN868G3F";',
            'const password = "SuperRealPassword99!";',
            fake_pem,
        ]
        hits = scan_lines("apps/israel/lib/bad.dart", fake_lines)
        self.assertGreaterEqual(len(hits), 4)

    def test_allows_env_lookups_and_placeholders(self):
        safe_lines = [
            'const apiKey = String.fromEnvironment("API_KEY");',
            'const password = "your_placeholder_password";',
            'final sourceUrl = "https://data.gov.il/dataset/tqru";',
        ]
        self.assertEqual(scan_lines("apps/israel/lib/ok.dart", safe_lines), [])


if __name__ == "__main__":
    unittest.main()
