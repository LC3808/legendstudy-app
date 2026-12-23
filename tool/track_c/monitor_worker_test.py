"""Run with PYTHONPATH=tool against a fresh, isolated PostgreSQL fixture only."""
from datetime import datetime, timezone, timedelta
from pathlib import Path
import os
import unittest
from unittest.mock import patch

from track_c import monitor_worker as worker


class WorkerTest(unittest.TestCase):
    def test_transitions(self):
        now = datetime.now(timezone.utc)
        source = dict(id='sample',source_sha256='a'*64)
        changed = worker.check(source, None, now, lambda _: 'b'*64)
        self.assertEqual(changed[4:6], ('changed',1))
        prior = dict(zip(('source_id','observed_at','baseline','digest','status','revision','next_due_at'), changed))
        self.assertIsNone(worker.check(source, prior, now))
        later = now + timedelta(days=3)
        self.assertEqual(worker.check(source, prior, later, lambda _: 'b'*64)[5], 1)
        self.assertEqual(worker.check(source, prior, later, lambda _: 'a'*64)[4:6], ('unchanged',2))
        with patch.object(worker,'build_opener',side_effect=OSError):
            result = worker.check(dict(source,url=''),prior,later)
            self.assertEqual(result[3:],('b'*64,'failed',1,later+timedelta(hours=1)))

    @unittest.skipUnless(os.getenv("PGHOST")=="/private/tmp/tcpg" and os.getenv("PGDATABASE","").startswith("tc_monitor_"), "Disposable PG required")
    def test_state_in_isolated_schema(self):
        import psycopg
        from psycopg.rows import dict_row
        with psycopg.connect('',autocommit=True,row_factory=dict_row) as conn:
            if not conn.info.dbname.startswith('tc_monitor_') or conn.info.host != '/private/tmp/tcpg':
                self.skipTest('Requires disposable local ingestion_ops schema')
            conn.execute('create schema ingestion_ops')
            conn.execute('grant usage on schema ingestion_ops to legendstudy_material_sync')
            conn.execute('create table ingestion_ops.config as select true as singleton, true as enabled')
            conn.execute('grant select on ingestion_ops.config to legendstudy_material_sync')
            conn.execute(Path('supabase/candidates/track_c/monitor_candidate.sql').read_text())
            conn.execute('set role legendstudy_material_sync')
            original = worker.check
            with patch.object(worker, 'check', side_effect=lambda *args: original(*args, fetch=lambda r:'b'*64)):
                worker.run(conn)
                worker.run(conn)
            self.assertEqual(len(conn.execute('select * from ingestion_ops.admissions_observations where review_required').fetchall()),4)
            with self.assertRaises(psycopg.errors.InsufficientPrivilege):
                conn.execute('delete from ingestion_ops.admissions_observations')


if __name__ == '__main__':
    unittest.main()
