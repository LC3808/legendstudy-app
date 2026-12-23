"""Validate candidate facts against the pinned C0 and university identities offline."""
from decimal import Decimal
from pathlib import Path
import json
import re
import sys


def check(root):
    base = Path(__file__).resolve().parents[2]
    data = base / 'data/track_c'
    registry = (base / 'supabase/candidates/track_c/registry.sql').read_text()
    schools = {uid: (name, region) for uid, name, region in
               re.findall(r"\('([0-9a-f-]{36})','([^']+)','([^']+)'", registry)}
    old = json.loads((root / 'data/internal_admissions/institutional_quotas_2028.json').read_text())['records']
    old_pages = {r['locator']['pdf_page'] for r in old}
    plans = json.loads((data / 'plan_2028_pending.json').read_text())
    ratios = json.loads((data / 'ratios_2028_pending.json').read_text())
    sources = json.loads((data / 'monitor.json').read_text())
    assert plans['source_sha256'] == sources[0]['source_sha256'] == old[0]['source_sha256']
    assert ratios['source'] == sources[3] and ratios['conversion'] is False
    for doc in (plans, ratios):
        assert doc['public'] is False and doc['year'] == 2028
        keys = set()
        for r in doc['rows']:
            key = r['page'], r['table'], r['row']
            assert key not in keys
            keys.add(key)
            name, region = schools[r['university_id']]
            assert name == r['university'] and r['region'].replace('\n','·').replace(' ','·') in region, (name,region,r['region'])
            if doc is plans:
                assert r['page'] not in old_pages
                assert sum(n for _, n in r['units']) == r['total']
                assert len(dict(r['units'])) == len(r['units'])
            else:
                assert len(r['percentages']) == 6
                assert sum(Decimal(v or '0') for v in r['percentages']) == 100
        print(len(keys), 'rows', len({r['university_id'] for r in doc['rows']}), 'universities')
    links = json.loads((data / 'admission_urls_pending.json').read_text())
    assert len({x['university_id'] for x in links}) == len(links)
    for x in links:
        assert x['university_id'] in schools and x['admission_url'] not in registry
    print(len(links), 'additional URLs')


if __name__ == '__main__':
    check(Path(sys.argv[1]))
