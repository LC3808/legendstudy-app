"""Compile versioned university rules. All scoring runs in PostgreSQL."""
from itertools import combinations
from pathlib import Path
import json

DATA = Path('data/track_c')
KHU = 'b401cc24-dd17-575e-8ac6-0fd8c9c8405d'
YS = '9076637b-d827-5bb6-8e4e-954bd2a05805'
GUIDE = json.loads((DATA / 'calendar_delta_2027.json').read_text())
CSAT = GUIDE['csat']
REV = 'd-20261224.1'
NEW = {
    'khu27': ('https://iphak.khu.ac.kr/file/download.do?ofn=2027%ED%95%99%EB%85%84%EB%8F%84+%EA%B2%BD%ED%9D%AC%EB%8C%80%ED%95%99%EA%B5%90+%EC%88%98%EC%8B%9C+%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95-%EC%B5%9C%EC%A2%85.pdf&sfn=20260513065257380_2027%ED%95%99%EB%85%84%EB%8F%84+%EA%B2%BD%ED%9D%AC%EB%8C%80%ED%95%99%EA%B5%90+%EC%88%98%EC%8B%9C+%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95-%EC%B5%9C%EC%A2%85.pdf', '09bc3be36fc71c3eb3f88dc980b259118bf8753e2ebf76db375aea708e1f642e'),
    'ys28': ('https://admission.yonsei.ac.kr/seoul/upload/info/20261218112831UZ8G4H.PDF', 'c80faf0d9a54e490b521ce7e15c664790c2c0fdfa79f27a65b506d594ac4b7ca')
}
AREAS = dict(ko='국어', math='수학', en='영어', inq='탐구', inq1='통합사회', inq2='통합과학')
CHECK = ['아직 모름', '예', '아니요', '대학에 확인 필요']


def field(key, label, low=1, high=9, options=None):
    f = dict(key=key, label=label, min=low, max=high, step=1)
    if options:
        f.update(min=0, max=len(options)-1, options=options)
    return f


def source(title, pages, url, sha256):
    return dict(title=title, pages=pages, url=url, sha256=sha256, published=None, revised=None)


def minimum(areas, n, limit, history, required=(), **kw):
    return dict(areas=areas, count=n, limit=limit, history=history, required=list(required), **kw)


def school():
    guides = json.loads((DATA / 'series96.json').read_text())['guides']
    for y, start in [(2025, 106), (2026, 104), (2027, 111)]:
        g = next((x for x in guides if x['year'] == y), None)
        src = source(f'경희대학교 {y}학년도 수시 모집요강', [29, *range(start, start+4)],
                     *((g['url'], g['sha256']) if g else NEW['khu27']))
        for key, scope in [('human', '인문(한의예 제외)'), ('science', '자연(의약학 제외)'),
                           ('open', '자율전공학부·자유전공학부'), ('med', '의예·한의예(자연)·치의예·약학'),
                           ('oriental', '한의예(인문)')]:
            subjects = ['국어', '영어', '수학', '사회', '과학', '한국사']
            if y == 2025 and key != 'open':
                subjects = subjects[:4]+['한국사'] if key in ('human','oriental') else subjects[:3]+['과학']
            med = key in ('med','oriental')
            current = y == 2027
            yield dict(id=f'khu-{y}-{key}', university_id=KHU, university='경희대학교',
                       campus='서울·국제', year=y, phase='수시', track='학생부교과 지역균형',
                       scope=scope, source=src, stage='guide', school=True, scale=9,
                       subjects=subjects, rank=[100,96,89,77,60,40,23,11,0], career=[100,80,60],
                       absence=list(range(3,22,2)) if current else list(range(3,18,2)),
                       attendance=list(range(50,-1,-5)) if current else [50,44,38,32,26,20,14,8,0],
                       hours=[1,3,5,7,9,11,13,15], service=[0,12,18,24,30,35,40,45,50],
                       maximum=700, mode='school', precision=5, complete=True,
                       minimum=minimum(['ko','math','en','inq'], 3 if med else 2, 4 if med else 5, 5, inquiry='average'),
                       checks=dict(domestic='모집요강에서 인정한 국내 고교인가요?',
                                   terms='교과 성적이 3학기 이상 있나요?',
                                   principal='인재상·추천 요건을 충족하고 학교장 추천을 받았나요?'+(' (고교별 5% 이내 등)' if y==2025 else '')),
                       note='·'.join(subjects)+' 공통·일반 80%, 진로 상위 3개 20%(한국사 제외, 없으면 공통·일반 100%). 교과 560점과 출결·봉사 140점만 계산해요. 교과종합평가 300점은 별도예요. 공식 예시처럼 소수 다섯 자리까지 표시해요. 탐구 두 과목 평균을 그대로 써요.')
    a = minimum(['ko','math','inq1','inq2'],2,4,4,any_of=['ko','math'],english=3)
    b = minimum(a['areas'],2,5,4,['math'],english=3)
    for key, scope, criteria in [('human','인문',[a]), ('science','자연 일반',[b]),
                                 ('med','의예·치의예·약학',[dict(b, limit=2)]),
                                 ('combined','통합(상경·응용통계·생활과학·간호)',[a,b])]:
        yield dict(id='ys-2028-'+key, university_id=YS, university='연세대학교', campus='서울',
                   year=2028, phase='수시', track='학생부교과 추천형', scope=scope,
                   source=source('연세대학교 서울 2028학년도 시행계획',[15,16],*NEW['ys28']),
                   stage='plan', school=True, scale=5, rank=[70,63,45,25,0], career=[30,27,20,10,0],
                   maximum=100, mode='school', precision=5, complete=False, minimum=criteria,
                   checks=dict(senior='국내 고교 3학년으로 2028년 2월 졸업 예정인가요?',
                               domestic='전 과정을 국내 인정 고교에서 이수하고 제외 대상에 해당하지 않나요?',
                               principal='추천 요건을 충족하고 학교장 추천을 받았나요? (고교별 10명 이내)'),
                   note='시행계획은 바뀔 수 있어요. 공통·일반·진로 A군 등급 70점과 성취도 30점을 학점으로 가중 평균해요. 융합·체육·예술·과학탐구실험 B군 최대 10점 감점과 서류평가는 제외해요.')


def regular():
    base = GUIDE['sources'][0]
    for j, r in enumerate(GUIDE['admission_elements']['rules']):
        typ = r['csat_type']
        t = CSAT['types'][typ-1]
        for y in [2027,2028]:
            plan = y == 2028
            refs = source('연세대학교 서울 2028학년도 시행계획',[7,24,25,29],*NEW['ys28']) if plan else source(
                '연세대학교 서울 2027학년도 정시 수능 반영점수 산출방법',t['pages']+[5,6],CSAT['source_url'],CSAT['sha256'])
            weights = [[1.5,1,2,1],[1,1.5,1,2],[1,1,1,1]][typ-1] if plan else [
                t['korean'],t['math'],t['inquiry_sum'],t['inquiry_sum']]
            yield dict(id=f'ys-{y}-regular-{j}', university_id=YS, university='연세대학교', campus='서울',
                       year=y, phase='정시', track='일반전형', scope=r['scope'], stage='plan' if plan else 'guide',
                       source=refs, basis=[] if plan else [source('연세대학교 서울 2027학년도 정시 모집요강',
                       r['guide_pages'],base['source_url'],base['sha256'])],
                       mode='standard' if plan else 'percentile', precision=4, complete=not plan,
                       maximum=([900,900,900,850,900,850,900][j] if plan else r['final_points']['csat']),
                       denominator=[900,900,700][typ-1] if plan else t['denominator'], weights=weights,
                       english=CSAT['english_by_grade'], history=[-x for x in CSAT['history_deduction_by_grade']],
                       bonus=None if plan or typ==3 else typ-1,
                       checks=dict(graduate='고교 졸업(예정) 또는 동등 학력이 있나요?',
                          required='국어·수학·영어·한국사·통합사회·통합과학에 모두 응시했나요?') if plan else dict(graduate='고교 졸업(예정) 또는 동등 학력이 있나요?',
                           required='해당 수능 국어·수학·영어·한국사와 서로 다른 사탐·과탐 두 과목을 응시했나요? (제2외국어·한문 대체 불가)'),
                       note=('시행계획은 바뀔 수 있어요. 탐구는 사회·과학 표준점수예요. 최종 반올림은 미확정이라 네 자리로 표시해요. ' if plan else
                            '가군 탐구는 백분위별 변환점수예요. '+t['bonus'].replace('없음','가산점 없음')+'. ')+
                            f'유형 {typ} 국어·수학·탐구 가중치 '+ ' / '.join(map(str,weights))+' 적용 후 영어를 더하고 배점으로 환산해 한국사를 감점해요. 수능 영역만 계산해요.')


def prepare(rule):
    r = dict(revision=REV, mode='component', school=False, checks={}, complete=False)
    r.update(rule)
    f = []
    if r['mode'] in ('standard','percentile'):
        f += [field('ko','국어 표준점수',0,200),field('math','수학 표준점수',0,200)]
        for i in (1,2):
            if r['mode']=='standard':
                f.append(field('inq'+str(i),AREAS['inq'+str(i)]+' 표준점수',0,100))
            else:
                f.extend([field('inq'+str(i),f'탐구 {i} 백분위',0,100),
                          field('type'+str(i),f'탐구 {i} 구분',options=['사회','과학'])])
    if r['mode'] in ('capped','best','smu','smu_hum','top3'):
        best = r['mode']!='capped'
        unit = ' 백분위' if best else ' 표준점수'
        f += [field('ko','국어'+unit,0,100 if best else 200),field('math','수학'+unit,0,100 if best else 200)]
        f += [field('inq1','탐구 1'+unit,0,100),field('inq2','탐구 2'+unit+(' (선택)' if best else ''),0,100)]
        if r['mode']=='smu':
            f += [field('calculus','수학 선택',options=['확률과 통계','미적분·기하']),
                  field('science','탐구 구분',options=['사회','과학','사회·과학 혼합(산출 보류)'])]
    if r.get('english'):
        f.append(field('english','영어 등급'))
    if r.get('history') or r.get('school'):
        f.append(field('history','한국사 등급'))
    if r['school']:
        if r['scale']==9:
            y = r['year']
            f += [field('semester', '졸업 시기',options=['졸업 예정(3학년 1학기까지)',
                f'{y-2}년 2월 이후 졸업' if y>2025 else '이미 졸업','조기 졸업 예정(2학년 1학기까지)','지원 기간 밖']),
                field('absences','미인정 결석 일수',0,1100),field('service','봉사 시간',0,20000)]
            if y==2027:
                f.append(field('late','미인정 지각·조퇴·결과 총 횟수',0,4000))
        f.append(field('confirmed','반영 학기와 대상 과목을 모두 확인했나요?',options=['아직 확인 전','모두 확인했어요']))
    if r.get('minimum') and not r.get('school'):
        r['mode']='minimum'
    if r.get('minimum'):
        groups = r['minimum'] if isinstance(r['minimum'],list) else [r['minimum']]
        for g in groups:
            g['sets']=[list(c) for c in combinations(g['areas'],g['count']) if
                       set(g.get('required',[])) <= set(c) and (not g.get('any_of') or set(g['any_of']) & set(c))]
            assert g['sets']
        r['minimum']=groups
        if r['school']:
            r['note']+=' 최저는 '+' 또는 '.join(
                f"{g['count']}개 합 {g['limit']} 이내"+(' (수학 포함)' if g['required'] else ' (국어 또는 수학 포함)' if g.get('any_of') else '')
                for g in groups)+('와 영어 3·한국사 4 이내예요.' if r['year']==2028 else '와 한국사 5 이내예요.')
        for k in ('ko','math','en','inq1','inq2'):
            label = f'탐구 {k[-1]}' if k.startswith('inq') and r['year']<2028 else AREAS[k]
            f.append(field('g_'+k,'최저 · '+label+' 등급'))
    for k,label in r['checks'].items():
        f.append(field(k,label,options=CHECK))
    r['fields']=f
    if r['mode']=='component':
        assert r.get('english') or r.get('history')
    for key in ['english','history']:
        if r.get(key):
            assert len(r[key])==9
    if r['mode']=='minimum' and r['checks']:
        r['inquiry_confirmation']=True
    assert len(set(x['key'] for x in f))==len(f)
    return r


def rules():
    extra = json.loads(Path('data/track_d/extra.json').read_text())
    result = [prepare(r) for r in [*school(), *regular(), *extra]]
    assert len(result) == len({r['id'] for r in result})
    return result


if __name__ == '__main__':
    print(json.dumps(rules(),ensure_ascii=False,indent=2))
