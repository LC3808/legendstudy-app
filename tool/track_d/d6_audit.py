"""Compare the locked D5 cohorts with authenticated D6 lookups on the isolated fixture."""
from collections import Counter, defaultdict
from pathlib import Path
import sys

import d6
from d5_audit import grouped, level, FULL, NONE, PART, MIX, read
from coverage import flags, required, targets, write, match, slot, status


# Unresolved extraction and interpretation are not evidence of non-publication.
PLANS = {
    '건국대학교':'17·46쪽 기준점수표 및 상위 20과목 동점 처리 근거 필요',
    '경인교육대학교':'기존 HWP 본문의 배점표 추출 필요 · 미리보기로 확정 불가',
    '서울교육대학교':'5쪽 영역별 소수 넷째 자리 반올림 확인 · 국수탐 분모와 266.7점 × 3의 800점 경계 근거 필요',
    '서울시립대학교':'10·21쪽 고교추천·지역균형선발 명칭과 석차점수표 확인 필요',
    '세종대학교':'26쪽 전형 배점과 개별 등급 점수표 추가 대조 필요',
    '숭실대학교':'39쪽 교과 점수표 적용 범위와 합산 확인 필요',
    '중앙대학교':'15·48쪽 최소 이수 과목수와 교과·출결 상세 배점 근거 필요',
    '한국외국어대학교':'21쪽 교과별 점수표와 산출 단위 확인 필요',
    '한양대학교':'34–35쪽 출결과 학년별 반영표 추가 확인 필요',
    '홍익대학교':'36쪽 교과 반영과 최종 등급별 배점 대조 필요',
}


def summary(dest,prior,paths):
    dest.mkdir(exist_ok=True,parents=True)
    base=d6.previous()
    now=d6.merge(base,d6.additions(base))
    _,labels=d6.d6_scope.paths(base,now)
    before={i:r for i,r in base.items() if r['university_id'] in required}
    data={i:r for i,r in now.items() if r['university_id'] in required}

    after={r['supersedes']:i for i,r in data.items() if r.get('supersedes')}
    after.update(d6.ALIASES)
    linked=defaultdict(set)
    for rec in read(paths):
        assert rec['id'] in now
        linked[rec['id']].add(rec['kind'])
    def link(i):
        return '·'.join(t for k,t in [('site','캠퍼스 ID'),('route','기존 단위·전형 ID'),('manual','학과명 선택')] if k in linked[i])
    def why(i):
        r=data[i]
        if r.get('inactive'):return '기존 비활성 UUID'
        if r['mode']=='indicator':return '공시 학과명 고정 · 해당 연도 입결 비교만' if i in d6.d6_scope.HISTORICAL and 'manual' in linked[i] else '공식 입결 기준 직접 선택'
        if r['stage']=='draft':return '확정본 근거 필요'
        if 'site' in linked[i]:return '공식 명칭·소속 기준 캠퍼스'
        if 'route' in linked[i]:return '공식 전형·모집단위 동일 ID와 출처 · 물리 캠퍼스 미지정'
        if 'manual' in linked[i]:return '공식 명칭 직접 선택 · 물리 캠퍼스 미지정'
        return '전 계열 공통 · 개별 소속 근거 필요' if '전 계열' in r['scope'] else '계열·예외 범위와 개별 모집단위 대조 필요'
    sites={(u,n):i for u,n,i,_ in d6.d6_scope.sites(base)}
    def site(r):return labels.get(r['id'],r['campus'])
    def ids(r):return ' / '.join(sites.get((r['university_id'],n),'') for n in site(r).split('·') if (r['university_id'],n) in sites)
    def show(items):
        return [len(items),sum(bool(link(i)) for i in items),sum('site' in linked[i] for i in items),
            sum('route' in linked[i] for i in items),sum('manual' in linked[i] for i in items),
            sum(bool(link(i)) and data[i]['complete'] for i in items)]
    rows=read(prior/'restricted.csv')
    restricted={r['D5'] for r in rows}
    assert len(restricted)==944 and len(before)==1206
    assert all(link(after.get(r['D5'],r['D5'])) for r in rows if r['인증 목표 조회'])
    cases=[]
    for i in sorted(restricted):
        j=after.get(i,i)
        r=data[j]
        cases.append([i,j,r['university'],r['university_id'],r['year'],r['phase'],r['track'],r['scope'],before[i]['campus'],site(r),ids(r),link(j),why(j),status(r),r['source']['url']])
    write(dest,'restricted','D5|D6|학교|UUID|학년도|시기|전형|범위|D5 표기|D6 적용|캠퍼스 ID|인증 목표 조회|처리 근거·한계|계산 범위|출처',cases)
    audit=read(prior/'campus-audit.csv')
    assert len(audit)==854
    out=[]
    for r in audit:
        j=after.get(r['D5'],r['D5'])
        assert not r['인증 목표 조회'] or link(j)
        out.append([*r.values(),j,site(data[j]),ids(data[j]),link(j),why(j)])
    write(dest,'campus-audit','|'.join(audit[0])+'|D6|D6 적용|D6 캠퍼스 ID|D6 인증 목표 조회|D6 처리 근거·한계',out)
    print('total,linked,site,route,name,linked-full')
    print('restricted',show([after.get(i,i) for i in restricted]))
    print('audit',show([x[-5] for x in out]))
    for k in sorted({r['분류'] for r in audit}):
        print(k,show([line[-5] for line,r in zip(out,audit) if r['분류']==k]))
    print('required',show(data))
    b=grouped(before)
    n=grouped(data)
    assert set(b)<=set(n) and len(b)==273
    assert Counter(map(level,b.values()))=={NONE:60,PART:56,FULL:151,MIX:6}
    prior_groups={tuple(row.values())[:6]:row for row in read(prior/'quantitative.csv')}
    out=[]
    for key,l in sorted(n.items()):
        old=level(b[key]) if key in b else '추가'
        assert old!=FULL or level(l)==FULL
        entry=prior_groups.get(tuple(map(str,key)),{})
        code='추가' if key not in b else '유지' if old==FULL else entry['주원인']
        note=' / '.join(dict.fromkeys(r['note'] for r in l if r['revision']==d6.REV))
        if any(r['id'] in d6.d6focus.JEJU_EXAMPLES for r in b.get(key,())):
            note='동일 공식 원문의 5등급제 단일 항목을 학과별 통합 계산으로 연결 · 모집단위별 최저 분리'
        elif any(r['id'] in d6.ALIASES for r in b.get(key,())):
            note='같은 출처·전형·최저의 중복 항목을 기존 교과 계산 화면으로 통합'
        if not note and level(l)==NONE and code=='B' and str(key[3])=='2028':
            note=PLANS.get(key[0],note)
        if level(l)!=FULL and key[0]=='연세대학교' and str(key[3])=='2028':
            note=('추천형 A군 학점 가중 반영 · 융합·체육·예술·과학탐구실험 B군 감점(최대 10점)과 서류 제외'
                  if key[4]=='수시' else '유형별 국수탐 표준점수 가중·영어·한국사 반영 · 최종 소수 처리와 교과 합산 미확정')
        if key[0]=='숭실대학교' and key[4]=='정시' and str(key[3])=='2028':
            note='40쪽 계열별 영어·한국사만 반영 · 국수탐 표준점수 배점 환산 및 계열별 최종 가중 산식 대조 필요'
        out.append([*key,old,code,note or entry.get('근거 및 남은 조건',''),level(l),sum(r['complete'] for r in l),len(l),
                    sum(bool(link(r['id'])) for r in l),' / '.join(r['id'] for r in l),
                    ' / '.join(dict.fromkeys(r['source']['url'] for r in l))])
    write(dest,'quantitative','학교|UUID|원래 캠퍼스 구분|학년도|시기|전형|D5|주원인|근거 및 남은 조건|D6|완전 규칙|규칙수|목표 조회 규칙|규칙 ID|출처',out)
    print('fixed',Counter(level(n[k]) for k in b), 'new',Counter(level(n[k]) for k in n.keys()-b.keys()))
    for k in 'ABCDEF':
        print(k,Counter(r[9] for r in out if r[7]==k))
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
    assert len({x[2] for x in matrix})==65
    assert len({x[19] for x in details})==len(data)
    assert {x[0] for x in cases}==restricted
    write(dest,'required','군|대학|대학 UUID|활성|27 규칙|28 규칙|전체|목표 조회|캠퍼스 ID|기존 단위 전형 ID|학과명|완전 규칙 중 목표 조회|정량 전형|완전 전형|입결 경로|최저|조건|상태',matrix)
    write(dest,'rules','군|대학|UUID|적용 캠퍼스 또는 공시 구분|캠퍼스 ID|학년도|시기|전형|모집단위·범위|자료명|등급제|계산|산식|인증 목표 조회|제한|최저|조건|시뮬레이션|입결 경로|규칙 ID|revision|교체 대상|URL|SHA256|묶음 SHA256|묶음 내 파일|쪽|주의|최저 근거',details)
    write(dest,'comparison','대학|구분|학년도|시기|전형|범위|비교|경로|지표|규칙 ID|공식 자료|주의',compared)
    print('comparison',len({r[0] for r in compared}),sum(r[7] for r in compared),sum(r[8] for r in compared))
    for y in [2027,2028]:
        print(y,Counter(level(l) for k,l in n.items() if k[3]==y))
    print('goals by institution',sum(x[7]>0 for x in matrix),sum(x[8]>0 for x in matrix))


if __name__=='__main__':
    summary(*map(Path,sys.argv[1:]))
