"""New read-only comparisons. Audit only the headers and route keys being used.
Never infer grades from the total score, or change the Track C publication flags.
"""
from collections import defaultdict
from functools import lru_cache
import html
import re

from audit import PREVIOUS, rows
from build import digest
from rules import field

REV = 'd-20261224.3'
# portal edition 2026 reports 2025 entrants. Table indices are the pinned locators.
SECTIONS = {
    ('0000052', '학생부종합(KU자기추천)'): '산술',
    ('0000175', 'CAU융합형인재 전형'): '가중',
    ('0000175', 'CAU탐구형인재 전형'): '가중',
    ('0000175', '지역균형 전형'): '가중',
}
HUFS = {12:'서울',13:'글로벌',15:'서울',16:'글로벌',17:'서울',18:'글로벌'}
# Only explicitly scoped units. Do not guess an unlabelled campus from a
# university-wide portal label or combine two campuses with identical names.
SEOUL = set('국어국문학과 영어영문학과 철학과 역사학과 공공인재학부 심리학과 문헌정보학과 사회복지학부 미디어커뮤니케이션학부 사회학과 화학공학과 기계공학부 에너지시스템공학부 전자전기공학부 융합공학부 소프트웨어학부 교육학과 유아교육과 영어교육과 체육교육과 경영학부(경영학) 경영학부(글로벌금융) 경제학부 응용통계학과 광고홍보학과 정치국제학과 약학부 의학부 간호학과 간호학과(인문) 간호학과(자연) AI학과 물리학과 화학과 생명과학과 수학과'.split())


@lru_cache(None)
def header(code, section, sha):
    path = PREVIOUS.parent.parent / (code+'-2026.html')
    assert digest(path)==sha
    line, = [s for s in path.read_text().splitlines() if 'id="'+section+'"' in s]
    text = re.sub(r'\s+', '', html.unescape(re.sub('<[^>]+>', '',line)))
    expected = {'0000052':'국어,영어,수학,사회,과학과목의단순산술평균',
                '0000175':'국영수사과이수단위가중평균','0000192':'국,수,영,사,과단순평균'}
    assert expected[code] in text and '최종등록자' in text
    return text


def comparisons():
    groups = defaultdict(list)
    evidence = {}
    for row in rows('data.sql'):
        if row['kind']!='history':
            continue
        p = row['payload']
        src = p['source']
        route = p.get('route',{})
        metrics = []
        if route.get('admission_year')==2025:
            code = src['id'][6:13]
            track, name = route['track'],route['unit']
            method = SECTIONS.get((code,track))
            section,table = p['metrics'][0]['locator'][:2]
            if code=='0000192' and section=='con_22' and table in HUFS:
                method='산술'
            if not method or (code=='0000175' and name not in SEOUL):
                continue
            campus = HUFS[table] if code=='0000192' else '서울'
            assert src['portal_year']==2026 and src['source_sha256']==p['revision']
            assert route['university_id']==p['university_id'] and src['university_id']==p['university_id']
            header(code,section,p['revision'])
            year, school, page = 2025,route['university_name'],None
            for m in p['metrics']:
                key,unit,pop,label = m['definition']
                if key not in ('school_grade_cut_50','school_grade_cut_70') or m['status']!='reported':
                    continue
                assert (unit,pop)==('등급','final_enrolled') and m['locator'][:2]==[section,table]
                assert 1<=float(m['value'])<=9 and '등급' in label
                metrics.append(dict(key='mean',label='교과 평균 등급 '+key[-2:]+'% 컷',unit='등급',value=float(m['value'])))
        elif p.get('year')==2026 and 'admission.ewha.ac.kr/' in src['url'] and p['track']=='수능(수능전형)':
            # The published combined value only. Do not assume inquiry weights.
            year,school,page,method,campus = 2026,'이화여자대학교',9,'백분위','서울'
            track = p['group']+'군 '+p['track']
            name = p['unit']+' ('+p['scope']+')'
            assert p['phase']=='정시' and p['group'] in ('가','나','다')
            for m in p['metrics']:
                if m['metric'] not in ('국수탐평균백분위50%컷','국수탐평균백분위70%컷') or m['status']!='reported':
                    continue
                assert m['pdf_page']==page and m['population']=='최종등록자' and 0<=float(m['value'])<=100
                metrics.append(dict(key='mean',label=m['metric'],unit='백분위',value=float(m['value'])))
        else:
            continue
        if not metrics:
            continue
        uid = p['university_id']
        key = (school,uid,year,campus,track,method)
        assert len(metrics)==len({m['label'] for m in metrics})
        groups[key].append(dict(name=name,route_id=p['route_id'],university_id=uid,metrics=metrics,
            source=src['url'],sha256=p['revision'],revision=REV,page=page,
            basis=f'{year}학년도 {campus} {track} · {name} · 최종등록자'))
        evidence[key] = dict(title=f'{school} {year}학년도 전형 결과',url=src['url'],
                             sha256=p['revision'],pages=[page] if page else [])
    for key,refs in sorted(groups.items()):
        school,uid,year,campus,track,method = key
        exam = method=='백분위'
        if exam:
            assert digest(PREVIOUS.parent/'expansion_ewha/r.pdf')==evidence[key]['sha256']
        assert len({x['name'] for x in refs})==len(refs)
        assert {x['sha256'] for x in refs}=={evidence[key]['sha256']}
        refs.sort(key=lambda x:x['name'])
        label = ('국어·수학·탐구 평균 백분위' if exam else
            '국어·영어·수학·사회·과학 '+('이수단위 가중평균' if method=='가중' else '단순평균')+' 등급')
        import hashlib
        rid = 'd3-ref-'+hashlib.sha256('|'.join(map(str,key)).encode()).hexdigest()[:16]
        yield dict(id=rid,university=school,university_id=uid,year=year,campus=campus,phase='정시' if exam else '수시',
            track=track,scope=label,stage='statistics',mode='indicator',school=False,complete=False,checks={},
            basis_kind='csat' if exam else 'manual',revision=REV,source=evidence[key],benchmarks=refs,
            note=f'{year}학년도 '+('수능 성적표를 선택하고 해당 대학과 같은 산출 기준으로 확인한 합산 백분위 평균만 입력하세요. 탐구 비율을 모르면 비교를 보류하세요.' if exam else
            '9등급제 반영 과목만 사용하세요. 5등급제나 전체 내신 평균을 입력하면 안 돼요.')+' 전형 평가점수나 합격 예측이 아니에요.',
            fields=[dict(field('mean',label,0 if exam else 1,100 if exam else 9),step=0.01),
                    field('department','같은 모집단위',options=[x['name'] for x in refs]),
                    field('same_basis',f'{year}학년도 '+label+' 기준과 일치하나요?',options=['확인 필요','일치해요'])])
