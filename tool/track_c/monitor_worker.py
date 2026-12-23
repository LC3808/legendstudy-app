"""Optional step for the existing material sync session. Only hashes leave memory."""
from datetime import datetime, timezone, timedelta
from hashlib import sha256
import json
from pathlib import Path
from urllib.request import build_opener, HTTPRedirectHandler

from ingestion.schedule import next_due


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def read_digest(row):
    number = row['id'].removeprefix('adiga-2028-summary-')
    if number not in ('1','2','3','4') or row['url'] != (
        'https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000272120&fileSn='+number
    ):
        raise ValueError('Unreviewed URL')
    with build_opener(NoRedirect).open(row['url'], timeout=25) as response:
        data = response.read(32*1024*1024+1)
        if response.status != 200 or not data.startswith(b'%PDF-') or len(data) > 32*1024*1024:
            raise ValueError('Invalid document')
        return sha256(data).hexdigest()


def check(row, prior, now, fetch=read_digest):
    if prior and prior['next_due_at'] > now and prior['baseline'] == row['source_sha256']:
        return None
    baseline = row['source_sha256']
    previous = prior['digest'] if prior else baseline
    revision = prior['revision'] if prior else 0
    try:
        digest = fetch(row)
        status = 'unchanged' if digest == baseline else 'changed'
        due = next_due(now)
    except (OSError, ValueError):
        digest, status, due = previous, 'failed', now + timedelta(hours=1)
    return row['id'], now, baseline, digest, status, revision + int(previous != digest), due


def run(conn):
    if not conn.execute('select enabled from ingestion_ops.config where singleton').fetchone()['enabled']:
        return
    manifest = Path(__file__).resolve().parents[2] / 'data/track_c/monitor.json'
    if not conn.execute('select pg_try_advisory_lock(178431, 96) as ok').fetchone()['ok']:
        return
    try:
        for row in json.loads(manifest.read_text()):
            prior = conn.execute(
                'select * from ingestion_ops.admissions_observations where source_id=%s '
                'order by observed_at desc limit 1', (row['id'],)).fetchone()
            result = check(row, prior, datetime.now(timezone.utc))
            if result:
                conn.execute('insert into ingestion_ops.admissions_observations '
                             '(source_id,observed_at,baseline,digest,status,revision,next_due_at) '
                             'values (%s,%s,%s,%s,%s,%s,%s)', result)
                if result[4] != 'unchanged':
                    print('::warning::Admission source review required', row['id'], result[4])
    finally:
        conn.execute('select pg_advisory_unlock(178431, 96)')
