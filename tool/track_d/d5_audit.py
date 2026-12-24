"""Reconcile the D4 cohorts with authenticated goal probes. No student records."""
import csv
from collections import defaultdict, Counter
from pathlib import Path
import sys

import d5
from coverage import flags, quantitative, required, targets, write, match, slot, status
from d5_scope import campus_names, mappings

FULL='완전'
NONE='총점 미연결'
PART='부분'
MIX='혼재'


def grouped(data):
    groups=defaultdict(list)
    for r in data.values():
        if quantitative(r):
            groups[tuple(r[k] for k in ('university','university_id','campus','year','phase','track'))].append(r)
    return groups


def level(group):
    states={FULL if r['complete'] else PART if flags(r)['partial'] else NONE for r in group}
    return next(iter(states)) if len(states)==1 else MIX


def cause(key,old,new):
    name,uid,site,year,season,track=key
    if level(new)==FULL:
        if name=='강원대학교' and site=='제3캠퍼스':
            return 'E','강릉 치의예과 28 계획과 직접 대조 후 교과·수능 배점 연결'
        if name in ('제주대학교','충북대학교','한국기술교육대학교','울산과학기술원(UNIST)','한국에너지공과대학교') and season=='정시':
            return 'C','기존 점수 엔진 재사용 및 응시 범위·직업탐구·최고점 보완'
        if name=='고려대학교':
            return 'D','공식 계산기·탐구표 확보 후 계열별 합계 연결'
        if name=='광주교육대학교':
            return 'D','계획안 수능표 확인 · 수능만 완전, 출결 포함 선발 총점 제외'
        return 'A' if level(old)==PART else 'B','학교 원문 교과 산식·반영 조건 구조화 및 전용 배점 검증'
    if name=='한국공학대학교' and year==2028:
        return 'D','계획 4–6·14쪽 교과별 상위 4과목과 배점 확인 · 동점·부족 과목 처리와 합산 근거 필요'
    if name=='서울대학교' and year==2027:
        return 'D','단계별 모집단위 지원자 최고·최저점 필요'
    if name=='전북대학교' and year==2027:
        return 'D','요강안과 지원자 평균 이수단위 한계 · 확정판 대조 필요'
    if name=='제주대학교':
        return 'C','전형 산식 연결 · 별도 한 과목 예시 2개는 부분 유지'
    if name in ('서울여자대학교','한국항공대학교'):
        return 'E','등록 비활성 UUID 유지 · 별도 활성화, 교과 배점과 모집단위 확인 필요'
    if 'DGIST' in name or 'KAIST' in name or 'GIST' in name or 'UNIST' in name:
        return 'D','확정 모집요강과 공식 탐구 변환표 대조 필요' if 'DGIST' in name else '해당 연도 대학 자체 탐구 변환표 필요'
    if name=='서경대학교':return 'D','영역 가중평균 연결 · 최종 반영배점 근거 필요'
    if year==2028 and name=='서강대학교' and season=='정시':
        return 'F','계획 32쪽에 수능 성적 발표 후 탐구 변환표 공지 예정 명시'
    if name in ('광운대학교','단국대학교') and season=='수시':return 'D','출결 세부 배점과 이수학점 합산 보완 필요'
    if name in ('대구교육대학교','청주교육대학교','춘천교육대학교','공주교육대학교'):
        return 'D','환산표 외 국어·수학·탐구 합산과 소수 처리 근거 필요'
    if year==2027 and level(old)==MIX:
        return 'C','완전 규칙과 부분·최저 규칙이 공존 · 모집단위별 중복 및 예외 범위 분리 필요'
    if year==2027 and season=='정시':
        return 'D' if any('변환' in r.get('note','') and '탐구' in r.get('note','') for r in new) else 'B','영어·한국사 외 탐구표와 모집단위별 영역 가중·가산 기준 대조 필요'
    if year==2028 and name in ('성신여자대학교','인하대학교') and season=='수시':
        return 'A','상위 선택과목·단위 기준 및 등급표 산식 구현 필요' if name=='성신여자대학교' else '교과별 환산점수와 이수단위 산식의 표 대조 및 구현 필요'
    return 'B',('학교별 교과 반영 대상·등급표·학기·출결 합산' if season=='수시' else '모집단위별 수능 반영영역·가중·가산표')+' 구조화 필요 · 미발표 판정 아님'


def read(file):
    with file.open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))


def projected(dest,data):
    # Track C's query projection is a subset of its evidence archive. Never
    # count an archived-only value as viewable, nor a dash as a number.
    from audit import rows
    from decimal import Decimal
    names={'ko':'korean_percentile_mean','math':'math_percentile_mean','english':'english_grade_mean'}
    expected={}
    for r in data.values():
        for ref in r.get('benchmarks',[]):
            for m in ref['metrics']:
                if m['key']=='mean':
                    continue
                key=names.get(m['key']) or {'50% 컷':'converted_score_cut_50','70% 컷':'converted_score_cut_70'}[m['label']]
                expected[ref['route_id'],key]=Decimal(str(m['value']))
    out=[]
    for row in rows('projection.sql'):
        dto=row['dto']
        stats=defaultdict(Counter)
        for m in dto['metric_rows']:
            route=dto['routes'][m[0]]
            key=(route['id'],m[1])
            if key in expected:
                assert m[3]=='reported' and Decimal(m[2])==expected.pop(key)
                mode='compare'
            else:
                mode='view' if m[3]=='reported' else 'marker'
            stats[m[0]][mode]+=1
        for i,c in sorted(stats.items()):
            r=dto['routes'][i]
            out.append([r[k] for k in ('university_name','campus','admission_year','phase','track','unit','id')]
                       +[c['compare'],c['view'],c['marker']])
    assert not expected and len({r[6] for r in out})==len(out)
    write(dest,'projection','대학|캠퍼스|학년도|시기|전형|모집단위|경로|개인 비교|D 조회 전용 수치|미공개 등 표기',out)
    print('projection',len(out),[sum(r[i] for r in out) for i in (-3,-2,-1)])


def summary(dest,prior,paths):
    dest.mkdir(exist_ok=True,parents=True)
    base=d5.previous()
    now=d5.merge(base,d5.additions(base))
    before={i:r for i,r in base.items() if r['university_id'] in required}
    data={i:r for i,r in now.items() if r['university_id'] in required}
    projected(dest,data)
    after={r['supersedes']:i for i,r in data.items() if r.get('supersedes')}
    linked=defaultdict(set)
    for rec in read(paths):
        assert rec['id'] in now
        linked[rec['id']].add(rec['kind'])
    def link(i):
        return '·'.join(t for k,t in [('site','캠퍼스 ID'),('route','기존 단위·전형 ID'),('manual','학과명 선택')] if k in linked[i])
    def why(i):
        r=data[i]
        if r.get('inactive'):return '기존 비활성 UUID'
        if r['mode']=='indicator':return '공식 입결 기준 직접 선택'
        if r['stage']=='draft':return '확정본 근거 필요'
        if 'site' in linked[i]:return '공식 명칭·소속 기준 캠퍼스'
        if 'route' in linked[i]:return '공식 전형·모집단위 동일 ID와 출처 · 물리 캠퍼스 미지정'
        if 'manual' in linked[i]:return '공식 명칭 직접 선택 · 물리 캠퍼스 미지정'
        return '전 계열 공통 · 개별 소속 근거 필요' if '전 계열' in r['scope'] else '계열·예외 범위와 개별 모집단위 대조 필요'
    sites={(u,n):i for u,n,i in mappings(now)[1]}
    def site(r):return '·'.join(campus_names(r)) or r['campus']
    def ids(r):return ' / '.join(sites.get((r['university_id'],n),'') for n in campus_names(r))
    def show(items):
        return [len(items),sum(bool(link(i)) for i in items),sum('site' in linked[i] for i in items),
            sum('route' in linked[i] for i in items),sum('manual' in linked[i] for i in items),
            sum(bool(link(i)) and data[i]['complete'] for i in items)]
    d4rows=read(prior/'rules.csv')
    restricted={r['규칙 ID'] for r in d4rows if r['적용 제한'].endswith('지정 연결 제한')}
    assert len(restricted)==944 and len(before)==1094
    cases=[]
    for i in sorted(restricted):
        j=after.get(i,i)
        r=data[j]
        cases.append([i,j,r['university'],r['university_id'],r['year'],r['phase'],r['track'],r['scope'],before[i]['campus'],site(r),ids(r),link(j),why(j),status(r),r['source']['url']])
    write(dest,'restricted','D4|D5|학교|UUID|학년도|시기|전형|범위|D4 표기|D5 적용|캠퍼스 ID|인증 목표 조회|처리 근거·한계|계산 범위|출처',cases)
    audit=read(prior/'campus-audit.csv')
    assert len(audit)==854
    out=[]
    for r in audit:
        j=after.get(r['유효 규칙'],r['유효 규칙'])
        out.append([*r.values(),j,site(data[j]),ids(data[j]),link(j),why(j)])
    write(dest,'campus-audit','|'.join(audit[0])+'|D5|D5 적용|캠퍼스 ID|인증 목표 조회|처리 근거·한계',out)
    print('total,linked,site,route,name,linked-full')
    print('restricted',show([after.get(i,i) for i in restricted]))
    print('audit',show([x[-5] for x in out]))
    for k in sorted({r['분류'] for r in audit}):
        print(k,show([line[-5] for line,r in zip(out,audit) if r['분류']==k]))
    print('required',show(data))
    b=grouped(before)
    n=grouped(data)
    assert len(b)==270 and set(b)<=set(n)
    assert Counter(map(level,b.values()))=={NONE:120,PART:60,FULL:83,MIX:7}
    rem=[]
    for key in sorted(b):
        if level(b[key])==FULL:
            assert level(n[key])==FULL
            continue
        code,detail=cause(key,b[key],n[key])
        l=n[key]
        rem.append([*key,level(b[key]),code,detail,level(l),sum(r['complete'] for r in l),len(l),
                    sum(bool(link(r['id'])) for r in l),' / '.join(r['id'] for r in l),
                    ' / '.join(dict.fromkeys(r['source']['url'] for r in l))])
    write(dest,'quantitative','학교|UUID|원래 캠퍼스 구분|학년도|시기|전형|D4|주원인|근거 및 남은 조건|D5|완전 규칙|규칙수|목표 조회 규칙|규칙 ID|출처',rem)
    print('quantitative',Counter(level(n[k]) for k in b),Counter(level(l) for l in n.values()))
    for i in (None,2027,2028,NONE):
        sub=[r for r in rem if i is None or i in (r[3],r[6])]
        print(i,Counter(r[7] for r in sub),Counter(r[9] for r in sub))
    matrix=[]
    details=[]
    compared=[]
    for t in targets:
        rr=[r for r in data.values() if match(t,r)]
        q=[l for l in n.values() if any(match(t,r) for r in l)]
        refs= [r for r in rr if r.get('benchmarks')]
        matrix.append([t['group'],slot(t),t['id'],t['active'],*[sum(r['year']==y for r in rr) for y in [2027,2028]],
            *show([r['id'] for r in rr]),len(q),sum(level(l)==FULL for l in q),
            sum(len(r['benchmarks']) for r in refs),sum(bool(r.get('minimum')) for r in rr),sum(bool(r.get('checks')) for r in rr),
            '부산대학교 연제에 합산 · 이전 UUID 보존' if not rr else '활성화 후보' if not t['active'] else '격리 QA'] )
        for r in rr:
            i=r['id']
            s=r['source']
            details.append([t['group'],slot(t),t['id'],site(r),ids(r),r['year'],r['phase'],r['track'],r['scope'],s['title'],
              r.get('scale'),status(r),r.get('formula') or r['mode'],link(i),why(i),bool(r.get('minimum')),bool(r.get('checks')),
              flags(r)['simulation'],len(r.get('benchmarks',[])),i,r['revision'],r.get('supersedes'),s['url'],s['sha256'],
              s.get('archive_sha256'),s.get('member'),','.join(map(str,s.get('pages',[]))),r['note'],(r.get('minimum_source') or {}).get('url')])
        for r in refs:
            mode=('A/B 내신' if str(r.get('formula')).startswith('d5cmp_') else 'C 공식 환산점수' if r.get('basis_kind')=='manual'
                else '기존 교과 산식' if r['mode']=='school' else '기존 동일기준 성적표·평균 입력')
            compared.append([slot(t),site(r),r['year'],r['phase'],r['track'],r['scope'],mode,len(r['benchmarks']),
               sum(len(m['metrics']) for m in r['benchmarks']),r['id'],r['source']['url'],r['note']])
    assert len(details)==len(data) and len(matrix)==66
    write(dest,'required','군|대학|대학 UUID|활성|27 규칙|28 규칙|전체|목표 조회|캠퍼스 ID|기존 단위 전형 ID|학과명|완전 규칙 중 목표 조회|정량 전형|완전 전형|입결 경로|최저|조건|상태',matrix)
    write(dest,'rules','군|대학|UUID|적용 캠퍼스 또는 공시 구분|캠퍼스 ID|학년도|시기|전형|모집단위·범위|자료명|등급제|계산|산식|인증 목표 조회|제한|최저|조건|시뮬레이션|입결 경로|규칙 ID|revision|교체 대상|URL|SHA256|묶음 SHA256|묶음 내 파일|쪽|주의|최저 근거',details)
    write(dest,'comparison','대학|구분|학년도|시기|전형|범위|비교|경로|지표|규칙 ID|공식 자료|주의',compared)
    print('comparison',len({r[0] for r in compared}),sum(r[7] for r in compared),sum(r[8] for r in compared))
    for y in [2027,2028]:
        print(y,Counter(level(l) for k,l in n.items() if k[3]==y))
    print('goals by institution',sum(x[7]>0 for x in matrix),sum(x[8]>0 for x in matrix))


if __name__=='__main__':
    summary(*map(Path,sys.argv[1:]))
