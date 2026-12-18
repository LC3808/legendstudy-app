"""Render SQL to stdout. Roll back by default. --apply publishes only new policies."""
import json
import sys
from pathlib import Path

D = Path(__file__).resolve().parent
rows = json.loads((D / 'policies.json').read_text())
tables = {x['key']: x for x in json.loads((D / 'evidence.json').read_text())}
assert len(rows) == len({x['k'] for x in rows}) == 40
for x in rows:
    src = x['source']
    table = tables[x['k']]
    assert table['heads'] == ['등급', '원점수', '표준점수', '백분위']
    assert x['variant'] not in ('짝수형', 'even')
    assert len(x['bounds']) == 8 and sorted(x['bounds'], reverse=True) == x['bounds']
    proof = src.get('distribution')
    if proof:
        assert [n for n in proof['unassigned'] if n <= 8] == src['unassigned']
    else:
        assert src['url'] == src['legendstudy']['url']
    for n, bound in enumerate(x['bounds'], 1):
        grade, raw, std, percentile = table['rows'][n]
        assert int(grade) == n
        if n in src['unassigned']:
            assert n > 1 and bound == x['bounds'][n-2] and raw == std == percentile == '-'
        elif src.get('last_grade_note') and n == 8:
            assert bound == 0 and 9 in proof['unassigned']
        else:
            assert int(raw) == bound
    for score in range(51):
        result = next((i for i, b in enumerate(x['bounds'], 1) if score >= b), 9)
        assert result not in src['unassigned']
    # Keep the evidence archive separate from the student-facing response.
    x['source'] = {k: src[k] for k in ('name','url','sha256','score_kind','subject','post_url','unassigned','verified_on','encoding')}
    if proof:
        x['source']['distribution_url'] = proof['url']
        x['source']['distribution_sha256'] = proof['sha256']
        if 'author' in proof:
            x['source']['distribution_author'] = proof['author']

payload = json.dumps(rows, ensure_ascii=False, separators=(',', ':')).replace("'", "''")
sql = (D / 'insert.sql').read_text().replace('PAYLOAD', payload)
print(sql)
if sys.argv[1:] == ['--smoke']:
    print((D / 'smoke.sql').read_text(), end='')
elif sys.argv[1:] == ['--apply']:
    print('commit;')
else:
    print('rollback;')
