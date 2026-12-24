"""Audit existing Track C artifacts without importing or summing overlapping stages.

The sole argument is a private JSON export of SELECT id FROM public.universities
WHERE is_active. Only IDs of already registered universities are used.
"""
from collections import Counter, defaultdict
import json
from pathlib import Path
import sys
from build import ROOT, digest
from rules import rules

PREVIOUS=ROOT/'TrackC_20261223/Additional_candidates/app96_final_20261224'


def rows(file):
    with (PREVIOUS/file).open() as stream:
        for line in stream:
            if '$data96$' in line:
                yield from json.loads(line.split('$data96$')[1])


def totals(items):
    tracks={(r['university_id'],r['campus'],r['year'],r['phase'],r['track']) for r in items}
    return len({x[0] for x in tracks}),len(tracks),len(items)


def audit(active):
    assert digest(PREVIOUS/'SHA256SUMS')=='29614254c6899113e2688b3ff04609f9b5d4894efe506fd48b50d886708ae72d'
    assert digest(PREVIOUS/'02_install.sql')=='5b5efac947e84d1f2b188a29d6c71cafe42639e31b3476837e0ff584d9f9e89b'
    counts=Counter()
    stages=defaultdict(set)
    for row in rows('data.sql'):
        kind,p=row['kind'],row['payload']
        counts[kind]+=1
        stages[kind].add(p['university_id'])
        for m in p.get('metrics',[]):
            counts['cells']+=1
            counts['reported']+=int(m['value'] is not None)
        if kind=='history':
            assert not p['comparison_allowed']
    series=set()
    for row in rows('projection.sql'):
        dto=row['dto']
        counts['dto']+=1
        counts['projected']+=len(dto['metric_rows'])
        counts['regular']+=sum(t['phase']=='정시' for t in dto['routes'])
        for x in dto['metric_rows']:
            if dto['routes'][x[0]]['phase']=='정시':
                counts['regular_'+x[3]]+=1
        series.update(c['official_series_id'] for c in dto['comparison_contracts'] if c.get('official_series_id'))
    print('Track C separate snapshots',dict(counts),'series',len(series))
    assert [counts[k] for k in ('cells','reported','history','plan','ratios','calendar','dto',
        'projected','regular','regular_reported','regular_dash_unspecified')]==[
        53357,50322,8767,27949,1439,67,201,2200,53,1036,24] and len(series)==208
    d=rules()
    assert all(r['university_id'] in active for r in d)
    inputs={s['sha256'] for r in d for s in [r['source'],*r.get('basis',[])]}
    print('D originals',len(inputs),'active',len(active),'without D',len(active-{r['university_id'] for r in d}))
    print('Track C active with ratios',len(active&stages['ratios']),'with plans',len(active&stages['plan']))
    groups=dict(all=d,full=[r for r in d if r['complete']],
                partial=[r for r in d if not r['complete'] and r['mode']!='minimum'],
                eligible=[r for r in d if r['checks'] and r['mode']!='minimum'],
                minimum=[r for r in d if r.get('minimum')],
                simulation=[r for r in d if r['mode']!='minimum'])
    for name,items in groups.items():
        print(name,totals(items),'2025..28',[totals([r for r in items if r['year']==y]) for y in range(2025,2029)])
    print('direct comparisons',sum(bool(r.get('reference')) for r in d))


if __name__=='__main__':
    audit({x['id'] for x in json.loads(Path(sys.argv[1]).read_text())})
