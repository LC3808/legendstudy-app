from datetime import datetime, timezone, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from catalog_monitor import monitor


class Monitor(unittest.TestCase):
    def test_pinned_review_retry_and_replay(self):
        with TemporaryDirectory() as temp:
            root = Path(temp)
            row = dict(id='example', url='https://www.adiga.kr/file', source_sha256='a'*64)
            now = datetime(2026, 12, 23, tzinfo=timezone.utc)

            def changed(*args, **kwargs):
                return dict(acquisition='DOWNLOADED', source_sha256='b'*64, archive_relative='example/b.pdf')

            self.assertEqual(monitor([row],root,None,now)['counts']['due'],1)
            failed = monitor([row], root, lambda *a,**k: {}, now, refresh=True)
            self.assertEqual(failed['counts']['failed'],1)
            self.assertEqual(monitor([row],root,None,now,refresh=True)['counts']['due'],0)
            later = now + timedelta(hours=1)
            for observed in [later, later+timedelta(hours=72)]:
                run = monitor([row],root,changed,observed,refresh=True)
                self.assertEqual(run['exceptions'][0]['revision'],1)
                self.assertTrue(run['exceptions'][0]['review_required'])
                self.assertEqual(run['counts']['changed'],1)
            self.assertEqual(row['source_sha256'],'a'*64)
            self.assertEqual(len((root/'observations.jsonl').read_text().splitlines()),3)

    def test_no_write_to_git(self):
        with self.assertRaises(ValueError):
            monitor([],Path(__file__).parent,None,None)


if __name__ == '__main__':
    unittest.main()
