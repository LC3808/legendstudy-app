"""Offline release-config regressions: synthetic public values; never build."""
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).with_name('store-release')

class ReleaseConfigTests(unittest.TestCase):
    def check(self, config, platform='ios', *options):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'config.json'
            path.write_text(json.dumps(config))
            return subprocess.run([str(SCRIPT), platform, '--check', '--config', str(path), *options], capture_output=True, text=True)

    def fixture(self):
        return dict(SUPABASE_URL='https://stlhijzpjfgwwdgunlsd.supabase.co',
                    SUPABASE_PUBLISHABLE_KEY='sb_publishable_synthetic', APP_ENV='production', GOOGLE_OAUTH_ENABLED=True, APPLE_OAUTH_ENABLED=True,
                    KAKAO_OAUTH_ENABLED=True, GOOGLE_SERVER_CLIENT_ID='synthetic-server', GOOGLE_IOS_CLIENT_ID='synthetic-ios')

    def test_app96_client_requires_every_gate(self):
        gates = ('APP96_QA', 'APP96_GOALS', 'APP96_M9', 'APP96_ADMISSIONS', 'INTERNAL_LAB_ENABLED', 'WRONG_NOTE_ENABLED')
        config = dict(self.fixture(), **dict.fromkeys(gates, True))
        self.assertNotEqual(self.check(config).returncode, 0)
        self.assertNotEqual(self.check(dict(self.fixture(), APP96_ADMISSIONS=True)).returncode, 0)
        for platform in ('android', 'ios'):
            self.assertEqual(self.check(config, platform, '--app96').returncode, 0)
            for key in (None, 'TRUE', 1):
                self.assertNotEqual(self.check(dict(config, APP96_ADMISSIONS=key), platform, '--app96').returncode, 0)
            for gate in gates:
                self.assertNotEqual(self.check(dict(config, **{gate: False}), platform, '--app96').returncode, 0)

    def test_all_existing_social_settings_required(self):
        good = self.fixture()
        self.assertEqual(self.check(good).returncode, 0)
        for name in ('GOOGLE_OAUTH_ENABLED', 'APPLE_OAUTH_ENABLED', 'KAKAO_OAUTH_ENABLED',
                     'GOOGLE_SERVER_CLIENT_ID', 'GOOGLE_IOS_CLIENT_ID', 'SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY'):
            missing = dict(good)
            del missing[name]
            result = self.check(missing)
            self.assertNotEqual(result.returncode, 0, name)
            self.assertNotIn('synthetic-server', result.stderr)

    def test_foreign_database_or_private_key_cannot_build(self):
        for name, value in [('SUPABASE_URL', 'https://example.supabase.co'),
                            ('SUPABASE_PUBLISHABLE_KEY', 'sb_secret_do-not-embed')]:
            config = self.fixture()
            config[name] = value
            result = self.check(config)
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn(value, result.stderr)

    def test_decimal_enabled_for_both_release_targets(self):
        for platform in ('android', 'ios'):
            for value in (False, 'false', True):
                config = self.fixture()
                config['MOCK_DECIMAL_SCORING'] = value
                with tempfile.TemporaryDirectory() as directory:
                    path = Path(directory) / 'config.json'
                    path.write_text(json.dumps(config))
                    result = subprocess.run([str(SCRIPT), platform, '--check', '--config', str(path)], capture_output=True, text=True)
                self.assertEqual(result.returncode, 0)
                self.assertIn('MOCK_DECIMAL_SCORING=true', result.stdout)
                self.assertIn('BADGES_RELEASE_ENABLED=true', result.stdout)

    def test_analytics_target_must_match(self):
        for os in ('ios','android'):
            config = dict(self.fixture(), ANALYTICS_ENABLED=True,
                          FIREBASE_MESSAGING_SENDER_ID='323039160298',
                          FIREBASE_PROJECT_ID='legendstudyplus',
                          FIREBASE_API_KEY='synthetic-only',
                          FIREBASE_APP_ID=f'1:323039160298:{os}:synthetic')
            self.assertEqual(self.check(config, os).returncode, 0)
            other = 'android' if os == 'ios' else 'ios'
            mismatch = self.check(config, other)
            self.assertNotEqual(mismatch.returncode, 0)
            self.assertNotIn('synthetic-only', mismatch.stderr)

    def test_false_string_is_not_truthy(self):
        config = self.fixture()
        config['APPLE_OAUTH_ENABLED'] = 'false'
        self.assertNotEqual(self.check(config).returncode, 0)

if __name__ == '__main__':
    unittest.main()
