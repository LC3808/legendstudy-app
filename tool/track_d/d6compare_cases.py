"""Local-only cases for D6 direct-to-transcript conversions and Dongguk."""
import sys
from collections import Counter
from copy import deepcopy

import d5
from d5_compare_cases import sql
from d6compare import additions


def check(r, v, expected=None):
    global count
    count += 1
    small = {k: r[k] for k in ('mode', 'scale', 'formula', 'fields', 'year')}
    small['fields'] = r['fields'][:2] if r['formula'] in ('d5cmp_seoultech25','d5cmp_kmu23','d5cmp_inu25','d5cmp_sejong25') else r['fields'][:1]
    print(f"""do $$declare n numeric;
      begin
      n:=app96_private.d6compare({sql(small)}, {sql(v)});
      if n is distinct from {expected if expected is not None else 'null'} then
        raise exception 'D6 compare {r["year"]} {r["formula"]} case {count} got %',n;
      end if; end$$;""")


def sample(r):
    # Uniform two-credit rank 2 and career B. Preserve each term, name and area.
    f = r['formula'][6:]
    t = dict(entry_year=r['year']-3, scale=9, subject='수학', credits=2, kind='rank', grade=2)
    ranks = [dict(t, name='수학선택'+str(i), year=i//2+1, term=i%2+1) for i in range(5)]
    elective = dict(t, year=2, term=1, category='career', kind='career',
                    achievement='B', distribution={'A': 20, 'B': 40, 'C': 40})
    del elective['grade']
    extras = [dict(elective, name='기하'+str(i)) for i in range(3)]
    if f == 'seoultech25':
        for rank in ranks:
            rank['credits'] = 18
    elif f == 'ajou25':
        ranks += [dict(t,name=a,subject=a,year=1,term=2) for a in ('국어','영어','사회','과학')]
    elif f == 'pnu23':
        for name in ('국어', '수학', '영어', '통합사회', '통합과학', '한국사'):
            ranks.append(dict(t, name=name, subject=name.replace('통합', ''), year=1, term=2))
        ranks += [dict(t, name='국어선택'+str(i), subject='국어', year=2, term=2) for i in range(5)]
    elif f == 'ssu':
        ranks += [dict(t, name=a, subject=a, year=1, term=2) for a in ('국어', '영어', '사회', '과학')]
    elif f == 'uos23':
        ranks.append(dict(t, name='독일어', subject='외국어', year=1, term=2))
    elif f in ('korea', 'korea25'):
        if f == 'korea25':
            for course in ranks:
                course['enrollment'] = 30
        for course in extras:
            course['achievement'] = 'A'
    v = dict(exam_kind='manual', same_basis=1, department=0, courses=ranks+extras)
    if f in ('uos23', 'pnu23', 'ssu', 'inha', 'hongik24', 'seoultech25', 'inu25', 'kmu23'):
        v['series'] = 1
    if f == 'sejong25':
        v['series'] = 2
    return v


def ssu(r):
    # Portal examples. Actual credits and grades by term. For the natural stream
    # include all subjects from the published 2023 science selection.
    science = r['year'] == 2023
    courses = []
    for subject, grades in [
        ('국어', [[(4,3)],[(4,3)],[(4,2)],[(4,2)],[(4,2)]]),
        ('수학', [[(4,2)],[(4,2)],[(4,2)],[(4,1)],[(4,1),(3,1)]]),
        ('영어', [[(4,2)],[(4,2)],[(4,1)],[(4,1)],[(4,1)]]),
        ('사회', [[(3,2),(4,2)],[(3,1),(3,1)],[],[],[(3,3),(3,3)]]),
        ('과학', [[(4,2)],[(3,2)],[(3,3),(3,1),(3,1)],[(3,2),(3,1),(3,3)],[(3,2)]])
    ]:
        for i, group in enumerate(grades):
            for j, (credits, grade) in enumerate(group):
                courses.append(dict(subject='한국사' if subject=='사회' and i==0 and j==1 else subject,
                                    name=subject+str(j), year=i//2+1, term=i%2+1, grade=grade,
                                    kind='rank', scale=9, entry_year=r['year']-3, credits=credits))
    for i, (subj,a) in enumerate([('수학','B'),('수학','B'),('사회','A'),('과학','A')]):
        courses.append(dict(subject=subj, name='진로'+str(i), year=2+i//2, term=2 if i==1 else 1,
                            category='career', kind='career', achievement=a, scale=9,
                            entry_year=r['year']-3, credits=2))
    return dict(exam_kind='manual', same_basis=1, department=0, series=2 if science else 1, courses=courses)


if __name__ == '__main__':
    print("""begin;
    do $$begin
     if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
      raise exception 'local only';
     end if;
    end$$;""")
    delta = '--r5' in sys.argv
    if delta:
        from d6compare_r4 import comparisons
        rules = [r for r in comparisons('r5') if r['formula'] in ('d5cmp_cbnu25','d5cmp_sejong25','d5cmp_cnu25')]
    else:
        before = d5.previous()
        base = d5.merge(before, d5.additions(before))
        # R6 ranked profiles and SW grades have separate end-to-end RPC cases.
        rules = [r for r in additions(base) if r['formula'] != 'csat_profile' and r['id'] != 'd6-ref-hufs25-sw']
    count = 0
    stats = Counter()
    routes = set()
    for r in rules:
        f, year = r['formula'][6:], r['year']
        for ref in r['benchmarks']:
            assert ref['revision'] == r['revision'] and ref['sha256'] == r['source']['sha256']
            assert ref['route_id'] not in routes
            routes.add(ref['route_id'])
            stats['supersedes' in r] += len(ref['metrics'])
        if 'supersedes' in r:
            old = deepcopy(base[r['supersedes']]['benchmarks'])
            for item in old:
                item['revision'] = r['revision']
            assert old == r['benchmarks']
        v = sample(r)
        cs = v['courses']
        expected = dict(ssu=95, uos23=979, inha=998, korea=78.88, korea25=79, hongik24=95.4, ew23=760,
                        cbnu25=77.25, sejong25=986.25, kmu23=990, inu25=2, cnu25=86.25, smwu25=862.5, ajou25=98.925, seoultech25=989.38,
                        pnu23=99, sg23=760, hy23=971.25, all=2)[f]
        check(r, v, expected)
        check(r, dict(v, courses=[], mean=2), 2)
        check(r, dict(v, courses=cs[1:]))
        check(r, dict(v, courses=cs+[cs[0]]))
        check(r, dict(v, same_basis=0))
        check(r, dict(v, exam_year=year))
        check(r, dict(v, exam_kind='mock'))
        check(r, dict(v, mean=3))
        for wrong in [dict(scale=5), dict(grade=0), dict(entry_year=year-4), dict(credits=0)]:
            check(r, dict(v, courses=[dict(cs[0], **wrong)]+cs[1:]))
        if 'series' in v:
            check(r, dict(v, series=0))
        if f=='ssu':
            check(r, ssu(r), 96.469 if year==2023 else 95.899)
            check(r, dict(v, series=3), 95)
            check(r, dict(v, series=4), 95)
        if f=='kmu23':
            check(r, dict(v, courses=[dict(c,grade=6) for c in cs[:5]]), 700)
            check(r, dict(v, courses=[dict(c,subject='과학') for c in cs[:5]]))
            natural = [dict(c,subject='과학') for c in cs[:5]]
            idx = r['fields'][1]['options'].index('AI빅데이터융합경영학과[자연]')
            check(r, dict(v, series=2, courses=natural))
            check(r, dict(v, series=2, department=idx, courses=natural), 990)
        if f=='seoultech25':
            idx = r['fields'][1]['options'].index('건축학부건축학전공')
            check(r, dict(v, department=idx))
            check(r, dict(v, department=idx, series=3), 989.38)
            check(r, dict(v, courses=cs[:5]), 990)
            check(r, dict(v, courses=[dict(cs[0],credits=17)]+cs[1:5]))
        if f=='smwu25':
            check(r, dict(v, courses=cs[:-1]))
            check(r, dict(v, courses=cs+[dict(cs[-1],name='진로 추가',credits=6)]), 850)
        if f=='ajou25':
            check(r, dict(v, courses=cs[:8]+cs[9:]))
            check(r, dict(v, courses=cs+[dict(cs[-1],name='진로 동점',credits=4)]))
        if f=='cnu25':
            check(r, dict(v, courses=[dict(cs[0],subject='기타')]+cs[1:]))
            check(r, dict(v, courses=cs[:-1]+[dict(cs[-1],distribution=None)]))
            for ratio, result in [(96,90),(96.1,100),(4,20),(4.1,30)]:
                dist={'A':100-ratio, 'B':ratio, 'C':0}
                check(r, dict(v, courses=cs[:5]+[dict(cs[-1],credits=10,distribution=dist)]), (90+result)/2)
        if f=='cbnu25':
            assert len(r['benchmarks']) == (80 if r['id'].endswith('-0') else 54)
            check(r, dict(v, courses=cs[:5]), 78)
            both = [dict(cs[0], credits=4, grade=1), dict(cs[1], name=cs[0]['name'], grade=9)]+cs[2:5]
            check(r, dict(v, courses=both), 69)
            check(r, dict(v, courses=both[::-1]), 69)
            graduate = [dict(c,entry_year=2021) for c in cs[:5]]
            check(r, dict(v, courses=graduate))
            check(r, dict(v, courses=graduate+[dict(graduate[0],year=3,term=2)]), 78)
            check(r, dict(v, courses=cs[:-1]+[dict(cs[-1],distribution=None)]))
            for ratio, result in [(96,9.5),(96.1,10),(4,0),(4.1,4),(11,4),(11.1,7)]:
                dist={'A':100-ratio, 'B':ratio, 'C':0}
                check(r, dict(v, courses=cs[:5]+[dict(cs[-1],credits=10,distribution=dist)]), 59+2*result)
        if f=='sejong25':
            assert len(r['benchmarks']) == (8 if r['id'].endswith('-0') else 1)
            assert all(x['metrics'][0]['value']>x['metrics'][1]['value'] for x in r['benchmarks'])
            check(r, dict(v, courses=cs[:5]), 990)
            extra = dict(cs[0],name='화학',subject='과학',grade=3)
            check(r, dict(v, courses=cs[:5]+[extra]), 988.33333333)
            check(r, dict(v, series=1))
            if r['id'].endswith('-0'):
                idx = r['fields'][1]['options'].index('경영학부')
                check(r, dict(v, department=idx,series=1,courses=cs[:5]+[extra]), 990)
                check(r, dict(v, department=idx,series=2))
                idx = r['fields'][1]['options'].index('자유전공학부')
                free = dict(v, department=idx,series=3)
                ranks = [dict(c,credits=9) for c in cs[:5]]
                check(r, dict(free, courses=ranks+cs[5:]), 988)
                check(r, dict(free, courses=ranks+cs[5:7]+[dict(cs[7],credits=1)]))
                check(r, dict(free, courses=[dict(c,credits=11) for c in ranks]))
                check(r, dict(free, series=2, courses=ranks+cs[5:]))
        if f=='inu25':
            idx = r['fields'][1]['options'].index('패션산업학과')
            check(r, dict(v, department=idx, series=2))
            check(r, dict(v, courses=[dict(cs[0],grade=3,credits=8)]+cs[1:]), 2.2)
        if f=='korea25':
            for n, grade, result in [
                (1, 5, 80), (2, 4, 80), (2, 6, 75.2), (3, 5, 75.2), (4, 7, 56),
                (5, 2, 80), (12, 8, 32), (13, 2, 78.4), (0, 2, None),
                (None, 2, None), (1, 1, None), (2, 5, None), (3, 8, None),
                (12, 9, None), ('20', 2, None)
            ]:
                check(r, dict(v, courses=[dict(c, enrollment=n, grade=grade) for c in cs[:5]]), result)
        if f=='ew23':
            check(r, dict(v, courses=cs[:5]))
            check(r, dict(v, courses=[dict(c, entry_year=year-4) for c in cs]), 760)
            # Published rounding of each component before the 90/10 blend.
            check(r, dict(v, courses=cs[:-1]+[dict(cs[-1], achievement='A')]), 763.73336)
        if f=='hongik24':
            for ref in r['benchmarks']:
                assert ref['metrics'][0]['source_metric']=='converted_score_mean'
                assert all(m['value']>0 and '50%' not in m['label'] for m in ref['metrics'])
            check(r, dict(v, courses=cs[:5]))
            check(r, dict(v, courses=[dict(c, entry_year=year-4) for c in cs]), 95.4)
            # 한국사 포함 계열과 미포함 계열, 학기별 이수단위 가중.
            extra = dict(cs[0], name='한국사', subject='한국사', credits=10, grade=1)
            check(r, dict(v, courses=cs+[extra]), 97.2)
            check(r, dict(v, courses=cs+[extra], series=2), 95.4)
        if f in ('korea', 'korea25', 'sg23'):
            check(r, dict(v, courses=cs[:-1]+[dict(cs[-1], distribution=None)]))
        if f=='pnu23':
            check(r, dict(v, courses=cs[:5]+cs[6:]))
            check(r, dict(v, courses=cs[:-3]), 79.2)
        if f=='hy23':
            check(r, dict(v, courses=cs+[dict(cs[-1],credits=3,name='동점')]))
    assert stats == ({False:572} if delta else {True:1302,False:1094})
    print(f"select 'D6_COMPARE {count} cases checked'; rollback;")
