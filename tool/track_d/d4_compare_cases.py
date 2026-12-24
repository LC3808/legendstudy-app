"""Run offline with the private Track C source snapshots, not a live database."""
from collections import Counter
from copy import deepcopy

from d3 import additions, expanded, merge, rules
from d4_compare import comparisons, pick, rows, resolve


def check():
    old = merge({r['id']: r for r in rules()} | expanded(), additions())
    previous = {b['route_id'] for r in old.values() for b in r.get('benchmarks', [])}
    original = {p['route_id']: p for x in rows('data.sql') if x['kind'] == 'history'
                for p in [x['payload']] if 'route' in p}
    results = list(comparisons())
    paths = set()
    counts = Counter()
    assert len(previous) == 485 and len(results) == len({r['id'] for r in results}) == 54
    for r in results:
        assert r['basis_kind'] == 'manual' and r['stage'] == 'statistics' and not r['complete']
        field, departments, confirm = r['fields']
        assert [field['key'], departments['key'], confirm['key']] == ['mean', 'department', 'same_basis']
        assert str(r['year']) in confirm['label'] and confirm['options'][0] == '확인 필요'
        assert departments['options'] == [b['name'] for b in r['benchmarks']]
        for b in r['benchmarks']:
            rid = b['route_id']
            assert rid not in previous and rid not in paths
            paths.add(rid)
            p = original[rid]
            route = p['route']
            assert (b['name'], r['year'], r['track']) == (route['unit'], route['admission_year'], route['track'])
            assert p['revision'] == r['source']['sha256'] == b['sha256']
            assert all(s in b['basis'] for s in (str(r['year']), r['campus'], r['track'], b['name'], '최종등록자'))
            published = {m['definition'][0]: m for m in p['metrics'] if m['status'] == 'reported'}
            for m in b['metrics']:
                code = m['source_metric']
                source = published[code]
                assert source['definition'][1:3] == [m['unit'], 'final_enrolled']
                assert source['locator'] == m['locator'] and float(source['value']) == m['value']
                assert field['min'] <= m['value'] <= field['max']
                if m['unit'] == '점':
                    assert field['max'] == float(published['conversion_maximum']['value'])
                    assert str(field['max']) + '점' in confirm['label']
                else:
                    assert field['max'] == 9
                counts[code] += 1
    assert counts == dict(converted_score_cut_50=1475, converted_score_cut_70=1475,
                          school_grade_cut_50=112, school_grade_cut_70=112, school_grade_mean=49)
    assert len(paths) == 1636
    assert resolve(14, '간호학과', 20) == '양산'
    assert resolve(14, '국어국문학과', 19) == '부산'
    assert resolve(14, 'IT응용공학과', 20) == '밀양'
    assert resolve(5, '경영학부', 23) == '대구'
    assert resolve(5, '관광학과', 23) == '상주'
    assert resolve(14, '확인되지 않은 모집단위', 19) is None
    assert resolve(192, '미확인', 30) is None
    # An official converted score requires a reported maximum. Missing marks
    # must not reappear as zeros, inferred values, or another route's figures.
    p = next(original[b['route_id']] for r in results if r['year'] == 2025 and r['campus'] == '양산'
             and '지역인재' in r['track'] for b in r['benchmarks'] if b['name'] == '간호학과')
    assert [m['value'] for m in pick(p)[-1]] == [78.8, 78.58]
    for withheld in ['conversion_maximum', 'converted_score_cut_70']:
        altered = deepcopy(p)
        for m in altered['metrics']:
            if m['definition'][0] == withheld:
                m.update(status='not_disclosed', value=None)
        result = pick(altered)
        if withheld == 'conversion_maximum':
            assert result is None
        else:
            assert [m['value'] for m in result[-1]] == [78.8]
    print('new comparisons', len(results), len(paths), sum(counts.values()), 'overlap', len(paths & previous))


if __name__ == '__main__':
    check()
