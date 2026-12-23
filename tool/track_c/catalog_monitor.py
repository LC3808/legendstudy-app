"""Operator-only, read-only source change monitor. Never modifies ingestion_ops or the catalog.

Use --source <extracted C0 root> --manifest <reviewed C0 JSON with sources[]>
--archive <private non-Git directory> --only <source ID> [--only ...].
Dry run by default. --refresh checks due sources only; --force ignores due time.
Review exceptions against the official document before creating a new published revision.
"""
import argparse
from datetime import datetime, timezone, timedelta
import fcntl
import json
import os
from pathlib import Path
import re
import sys
from urllib.parse import urlsplit
import uuid

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ingestion.schedule import next_due


def monitor(sources, archive, fetch, now, *, refresh=False, force=False):
    archive = archive.resolve()
    if any((p/'.git').exists() for p in [archive, *archive.parents]):
        raise ValueError('Use an external private archive')
    if archive.exists() and archive.stat().st_mode & 0o077:
        raise ValueError('Archive must be owner-only')
    archive.mkdir(mode=0o700, parents=True, exist_ok=True)
    run = dict(run_id=str(uuid.uuid4()), mode='refresh' if refresh else 'dry_run',
               started_at=now.isoformat(), counts=dict(due=0, failed=0, changed=0, unchanged=0),
               exceptions=[])
    counts = run['counts']
    with (archive/'observations.jsonl').open('a+') as ledger:
        fcntl.flock(ledger, fcntl.LOCK_EX | fcntl.LOCK_NB)
        ledger.seek(0)
        latest = {obs['id']: obs for obs in map(json.loads, ledger)}
        for row in sources:
            key = row['id']
            if (not re.fullmatch(r'[a-zA-Z0-9_-]+', key)
                    or not re.fullmatch(r'[a-f0-9]{64}', row['source_sha256'])
                    or not row['url'].startswith('https://')
                    or not urlsplit(row['url']).hostname.endswith(('.ac.kr','.go.kr','.or.kr','.adiga.kr'))):
                raise ValueError('Reviewed official source required')
            prior = latest.get(key, {})
            if prior and not force and now < datetime.fromisoformat(prior['next_due_at']):
                continue
            counts['due'] += 1
            if not refresh:
                continue
            observed = fetch(row, archive, refresh=True)
            failed = observed.get('acquisition') != 'DOWNLOADED'
            previous = prior.get('sha256', row['source_sha256'])
            digest = previous if failed else observed['source_sha256']
            status = 'failed' if failed else 'unchanged' if digest == row['source_sha256'] else 'changed'
            counts[status] += 1
            obs = dict(id=key, run_id=run['run_id'], url=row['url'], observed_at=now.isoformat(),
                       baseline=row['source_sha256'], sha256=digest, status=status,
                       revision=prior.get('revision', 0) + int(previous != digest),
                       next_due_at=((now+timedelta(hours=1)) if failed else next_due(now)).isoformat())
            if not failed:
                obs['archive_relative'] = observed['archive_relative']
            ledger.write(json.dumps(obs)+'\n')
            ledger.flush()
            if status != 'unchanged':
                run['exceptions'].append(dict(obs, review_required=True))
    run['status'] = 'partial' if run['exceptions'] else 'success'
    return run


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ['source','manifest','archive']:
        parser.add_argument('--'+key, type=Path, required=True)
    parser.add_argument('--only', action='append', required=True)
    parser.add_argument('--refresh', action='store_true')
    parser.add_argument('--force', action='store_true')
    args = parser.parse_args()
    os.umask(0o077)
    sys.path.insert(0, str(args.source.resolve()/'tool/internal_admissions'))
    from acquire import acquire
    registry = {r['id']: r for r in json.loads(args.manifest.read_text())['sources']}
    sources = [registry[k] for k in dict.fromkeys(args.only)]
    result = monitor(sources, args.archive, acquire, datetime.now(timezone.utc),
                     refresh=args.refresh, force=args.force)
    print(json.dumps(result, ensure_ascii=False))
    return int(bool(result['counts']['failed']))


if __name__ == '__main__':
    raise SystemExit(main())
