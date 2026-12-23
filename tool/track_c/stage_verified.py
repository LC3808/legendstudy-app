"""Build offline, source-scoped review candidates. Never grant publication or infer campuses."""
from pathlib import Path
import json
import sys
from hashlib import sha256

data = Path(__file__).resolve().parents[2]/'data/track_c'


def stage(kind, destination):
    path = data/f'{kind}_2028_pending.json'
    audit = json.loads((data/f'{kind}_scope_audit.json').read_text())
    if sha256(path.read_bytes()).hexdigest()!=audit['candidate_sha256']:
        raise ValueError('Candidate changed')
    rows = json.loads(path.read_text())['rows']
    passed = set(audit['passed'])
    review = {int(i) for i in audit['review']}
    if passed & review or passed | review != set(range(len(rows))):
        raise ValueError('Incomplete split')
    active = {v['id'] for v in json.loads((data/'members_pending.json').read_text())['members'].values()
              if v['status']=='active'}
    with (destination/f'{kind}_verified_source.jsonl').open('x') as out:
        for i in sorted(passed):
            if rows[i]['university_id'] not in active:
                raise ValueError('Inactive registry')
            out.write(json.dumps(dict(source_sha256=audit['source_sha256'],year=2028,kind=kind,
                        scope='PUBLISHED_LABEL_ONLY',public=False,record=rows[i]), ensure_ascii=False)+'\n')
    print(kind,len(passed),len(review),audit['counts'])


if __name__=='__main__':
    for kind in ('plan','ratios'):
        stage(kind,Path(sys.argv[1]))
