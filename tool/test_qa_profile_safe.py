import importlib.machinery
import importlib.util
from pathlib import Path
import unittest

loader = importlib.machinery.SourceFileLoader('qa_profile_safe', str(Path(__file__).with_name('qa-profile-safe')))
spec = importlib.util.spec_from_loader(loader.name, loader)
guard = importlib.util.module_from_spec(spec)
loader.exec_module(guard)


class ProfileSafetyTest(unittest.TestCase):
    def test_operational_or_unknown_identity_is_rejected(self):
        for identity in ('com.legendstudy.app', '', None, 'com.other.app'):
            with self.subTest(identity=identity), self.assertRaises(ValueError):
                guard.require_qa(identity)
        guard.require_qa(guard.QA_ID)

    def test_cleanup_is_disabled_and_binary_is_required(self):
        for device in (guard.ANDROID, guard.IOS):
            cmd = guard.command('/verified/sdk', '/tmp/qa binary', device)
            self.assertEqual(cmd.count('--keep-app-running'), 1)
            self.assertIn('--use-application-binary=' + str(Path('/tmp/qa binary').resolve()), cmd)
            self.assertNotIn('uninstall', cmd)
            self.assertNotIn('clear-data', cmd)
            self.assertEqual(cmd[-2:], ['-d', device])

    def test_unknown_device_is_rejected(self):
        with self.assertRaises(ValueError):
            guard.command('/sdk', '/qa', 'unverified-device')


if __name__ == '__main__':
    unittest.main()
