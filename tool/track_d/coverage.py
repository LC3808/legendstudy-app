"""Generate Wiki evidence from the candidate and pinned source metadata, never student records."""
import csv
import json
import sys
from collections import Counter,defaultdict
from pathlib import Path
from audit import totals, rows
from expand import expanded, DATA
from rules import rules

targets=json.loads((DATA/'required.json').read_text())
assert len(targets)==66 and len({t['id'] for t in targets})==65
required={t['id'] for t in targets}
pending=json.loads((DATA/'special_pending.json').read_text())
baseline={r['id']:r for r in rules()}
all_rules=list((baseline|expanded()).values())
stages={'guide':'요강','plan':'시행계획','portal':'어디가','statistics':'공식통계'}
def flags(r):
    full=r['complete']
    score=r['mode'] not in ('minimum','x28minimum','indicator','information')
    school=r['school'] or r['mode']=='x28course'
    return dict(full=full,partial=score and not full,school=school and score,exam=not school and score,
        minimum=bool(r.get('minimum')),eligible=bool(r['checks']) and (r['mode']!='minimum' or r['id'].startswith('x27-')),
        simulation=score or bool(r.get('minimum')),ref=bool(r.get('benchmarks')))

def quantitative(r):
    # Track-only rows with an explicit grade or CSAT selection still belong in
    # the denominator even if we have only encoded the minimum requirements.
    f=flags(r)
    if f['school'] or f['exam']:return True
    if r['mode']=='indicator':return False
    return ('교과' in r['track'] or '수능' in r['track'] or r['mode']=='minimum')


def ratio(items):
    buckets=defaultdict(list)
    for r in items:
        if quantitative(r):
            buckets[tuple(r[k] for k in ('university_id','campus','year','phase','track'))].append(r['complete'])
    return sum(all(v) for v in buckets.values()),len(buckets)


def status(r):
    if r['complete']:return '완전 환산'
    if r['mode']=='indicator':return '공식 지표 비교 전용'
    if r['stage']=='faq':return '근거 확보 필요 · FAQ만 확인'
    if flags(r)['partial']:return '부분 환산'
    if quantitative(r):return '정량 근거 추가 확인 · 산식 개발 미완료'
    if r['id'].startswith('d3edu-') and r['phase']=='수시':return '정성평가 · 정량 환산 해당 없음'
    if r['mode']=='information' and '정성' in r.get('note',''):return '정성평가 · 정량 환산 해당 없음'
    return '정량 적용 여부 추가 근거 필요'


def summary(items):
    print('quantitative',ratio(items))
    for key in ['all','full','partial','minimum','eligible','simulation','ref']:
        sub=[r for r in items if key=='all' or flags(r)[key]]
        print(key,totals(sub),[totals([r for r in sub if r['year']==y]) for y in [2027,2028]])
    for key in ['school','exam']:
        print(key,[totals([r for r in items if flags(r)[key] and flags(r)[level]]) for level in ['full','partial']])
    print('stages',Counter((r['year'],r['stage']) for r in items))
    print('2027 guide schools',totals([r for r in items if r['stage']=='guide' and r['year']==2027]))

def slot(t):
    return t['name']+(' '+t['campus'] if t['name']=='한양대학교' else '')
def match(t,r):
    if r['university_id']!=t['id']:return False
    return t['name']!='한양대학교' or r['campus']==t['campus']

def write(dest,name,header,body):
    with (dest/(name+'.csv')).open('w',encoding='utf-8-sig',newline='') as out:
        writer=csv.writer(out,lineterminator='\n')
        writer.writerow(header.split('|'))
        for row in body:
            assert len(row)==len(header.split('|')),row
            writer.writerow([str(v).replace('\n',' ').strip() if v is not None else '' for v in row])

def linkage(r,known,ids,tracks):
    names=r['campus'].split('·')
    uid=r['university_id']
    keys=[(uid,c) for c in names]
    matches=[t for t in tracks if (t['uid'],t['year'],t['phase'],t['track'])==
              (uid,r['year'],r['phase'],r['track'])]
    def counts(rows):return sum(t['units'] for t in rows),sum(t['tracks'] for t in rows)
    verified=[t for t in matches if t['campus'] in names]
    if r['campus']=='연제' or (r['university']=='강원대학교' and any(n in names for n in ['강릉','원주','제3캠퍼스'])):
        state='통합 관련 변경 · ID 확인 필요'
    elif all(key in known for key in keys):
        state='기존 ID 재사용'
    elif all(key in ids for key in keys):
        state='후보 ID 연결 필요'
    elif any(n in ('본교','제2캠퍼스','제3캠퍼스') for n in names):
        state='추가 공식 근거 필요'
    else:
        state='후보 ID 연결 필요 · 대조 목록에 없음'
    # Matching by track title only gives a review queue, not unit-level identity.
    return [state,*counts(matches),*counts(verified),
            '동일 기준 직접 선택' if r['mode']=='indicator' else
            '목표 등록 대기' if r.get('inactive') else
            '목표별 ID 검사' if all(key in ids for key in keys) else '단독 계산·조회 / 캠퍼스 지정 연결 제한',
            r['source'].get('published',''),r['source'].get('revised','')]


def build(dest,d3=False,audit=None):
    global all_rules
    if d3:
        from d3 import additions,merge
        all_rules=list(merge({r['id']:r for r in all_rules},additions()).values())
        if audit:
            from d4 import additions as latest
            old=all_rules
            all_rules=list(merge({r['id']:r for r in old},latest()).values())
            tracks=json.loads((audit/'tracks.json').read_text())
            live=json.loads((audit/'campdata.json').read_text())
        stages.update(faq='입학처 FAQ',draft='모집요강(안)')
    dest.mkdir(parents=True,exist_ok=True)
    summary(all_rules)
    print('new',len({r['university_id'] for r in all_rules}-{r['university_id'] for r in baseline.values()}))
    print('sources',len({s['sha256'] for r in all_rules for s in [r['source'],*r.get('basis',[]),r.get('minimum_source')] if s}))
    print('required')
    summary([r for r in all_rules if r['university_id'] in required])
    print('full',sorted({r['university']for r in all_rules if r['complete']}))
    names={t['id']:t['name'] for t in targets}
    c=defaultdict(Counter)
    units=defaultdict(set)
    counts=defaultdict(Counter)
    cells=Counter()
    reported=Counter()
    history=defaultdict(set)
    refs={b['route_id']:b for r in all_rules for b in r.get('benchmarks',[])}
    compared=Counter()
    for b in refs.values():
        for m in b['metrics']:
            label=m['label']
            if 'source_metric' in m:key=m['source_metric']
            elif m['key']=='mean':
                key=label if m['unit']=='백분위' else 'school_grade_cut_'+label.split('%')[0][-2:]
            elif m['key']=='score':key='환산점수'+label.replace(' ','')
            else:key=label.replace(' ','')
            compared[key]+=1
    for x in rows('data.sql'):
        p=x['payload']
        uid=p['university_id']
        kind=x['kind']
        for m in p.get('metrics',[]):
            key=m.get('metric') or (m.get('definition') or ['기타'])[0]
            cells[key]+=1
            reported[key]+=int(m['value'] is not None)
        if uid not in required or kind not in ('plan','ratios','history'):continue
        c[uid][kind]+=1
        g=p['group'] if isinstance(p.get('group'),list) else [None]*7
        route=p.get('route',{})
        year=p.get('year') or route.get('admission_year')
        campus=g[2] or route.get('campus') or p['source'].get('portal_label') or '캠퍼스 확인 필요'
        track=g[6] or route.get('track') or p.get('track')
        phase=g[3] or route.get('phase') or p.get('phase')
        if phase=='not_explicitly_resolved':phase='시기 확인 필요'
        unit=p.get('unit') or route.get('unit') or p.get('record',{}).get('unit_scope') or '공통'
        if kind=='plan':units[uid].add((g[5],track,unit))
        if kind=='history':history[uid].add(year)
        s=(uid,campus,p.get('campus_id') or '',year,phase,track,kind,p['source'].get('url',''))
        group=counts[s]
        group['count']+=1
        if kind=='history' and p['route_id'] in refs:
            group['linked']+=1
            group['linked_cells']+=len(refs[p['route_id']]['metrics'])
        for m in p.get('metrics',[]):
            tag=m.get('metric') or m['definition'][0]
            if m['value'] is None:continue
            if tag in ('competition_ratio','경쟁률'):
                group['competition']+=1
                c[uid]['competition']+=1
            if any(k in tag for k in ['grade','converted','환산점수','등급','백분위','표준점수']):
                group['result']+=1
                c[uid]['result']+=1
    assert sum(cells.values())==53357
    print('profile',sum(reported.values()),len(cells),sum(len(v) for v in history.values()))
    print('linked D or C',len(set(c)|{r['university_id'] for r in all_rules if r['university_id'] in required}))
    for k in ('plan','ratios','history','competition','result'):
        print(k,sum(1 for x in c.values() if x[k]),sum(x[k] for x in c.values()))
    if d3:
        print('compared',compared,sum(n['linked'] for n in counts.values()),sum(n['linked_cells'] for n in counts.values()))
        assert not (compared-reported)
    write(dest,'metrics','공식 지표 키|전체|수치|미공개 등'+('|동일 기준 비교' if d3 else ''),[[k,n,reported[k],n-reported[k]]+([compared[k]] if d3 else []) for k,n in cells.most_common()])
    write(dest,'catalog','대학|UUID|원자료 캠퍼스|캠퍼스 ID|학년도|시기|전형|자료|행 또는 경로|경쟁률 수치|성적 지표 수치|원자료'+('|개인 비교 경로|비교 지표' if d3 else ''),
          [[names[u],u,b,i,y,p,t,{'plan':'시행계획 모집','ratios':'시행계획 비율','history':'공식 입결'}[k],
            n['count'],n['competition'],n['result'],url]+([n['linked'],n['linked_cells']] if d3 else []) for (u,b,i,y,p,t,k,url),n in counts.items()])
    ids={(t['id'],c['name']):c['id'] for t in targets for c in t.get('known_campuses',[])}
    known=ids.copy()
    if audit:
        assert known=={(r['university_id'],r['name']):r['id'] for r in live}
    for unit in rows('projection.sql'):
        ids[unit['university_id'],unit['campus']]=unit['campus_id']
    if audit:
        missing=[(slot(t),r) for t in targets for r in old if
            (match(t,r) or (t['name']=='부산교육대학교' and r['id']=='guide-2027-bnue-general'))
            and any((r['university_id'],b) not in ids for b in r['campus'].split('·'))]
        assert len(missing)==854
        print('D3 campus audit',Counter(linkage(r,known,ids,tracks)[0] for _,r in missing))
        print('D3 unresolved unique',len({r['id'] for _,r in missing}))
        successors={r['supersedes']:r['id'] for r in all_rules if r.get('supersedes')}
        write(dest,'campus-audit','표시 항목|적용 UUID|캠퍼스|학년도|시기|전형|모집단위·범위|D3 규칙|유효 규칙|분류|같은 전형 단위수|같은 전형수|캠퍼스 일치 단위수|캠퍼스 일치 전형수|제품 제한',
          [[label,r['university_id'],r['campus'],r['year'],r['phase'],r['track'],r['scope'],r['id'],
            successors.get(r['id'],r['id']),*linkage(r,known,ids,tracks)[:6]] for label,r in missing])
    regional=[]
    details=[]
    output=[]
    matrix=[]
    for t in targets:
        uid=t['id']
        label=slot(t)
        rr=[r for r in all_rules if match(t,r)]
        old=t['name']=='부산교육대학교'
        if old:rr+=[r for r in all_rules if r['id']=='guide-2027-bnue-general' or (audit and r['id'].startswith('d4special-bn28-'))]
        cc=c[uid] if t['campus']!='ERICA' else Counter()
        if t['group']=='D':
            cats=['교과','종합','지역인재','의예','치의','한의','약학','수의','간호']
            for category,tr,unit in sorted(units[uid]):
                hits=[v for v in cats if v in (category+tr if v in cats[:3] else unit)]
                regional.append([label,category,tr,unit,'·'.join(hits) or '기타','지역인재' in tr])
        def tally(k):
            return sum(flags(r)[k] for r in rr)
        n27=Counter(r['stage'] for r in rr if r['year']==2027)
        n28=sum(r['year']==2028 for r in rr)
        if not rr:gap='비율만으로 산출 불가 · 영역별 변환표와 배점 필요'
        elif not tally('full'):gap='총점 산식·변환표 또는 확정 요강 필요'
        else:gap='기재 범위 밖 전형·모집단위 근거 필요'
        if not n27['guide']:gap='27 확정 요강 연계 필요 · '+gap
        if not n28:gap+=' · 28 규칙 필요'
        if old:gap='27 부산대 연제 재표시 · 28 원자료 명칭과 통합 범위 재확인'
        if not t['active']:gap='비활성 UUID · 활성화 전 목표 연동 보류'
        if uid==pending[0]['university_id']:gap='27·28 공지 확인 · 원문 접근 오류'
        if t['name']=='강원대학교':gap='27 춘천·삼척 기준 · 강릉·원주 별도 검증'
        if d3:
            gap={
             '대구경북과학기술원(DGIST)':'27 FAQ 확인 · 27 PDF 표·28 첨부 근거 확보 필요',
             '강원대학교':'춘천·삼척 및 강릉·원주 구분 · 추가 전형 근거 필요',
             '전남대학교':'27 요강 원문 오류 · 확보 근거 추가 필요',
             '전북대학교':'27 모집요강(안) · 지원자 평균 이수단위와 확정본 필요',
             '공주교육대학교':'28 정시 최종 산식·반올림 필요',
             '대구교육대학교':'27 과목별 전국 최고점 입력 · 28 세부 산식 필요',
             '광주교육대학교':'28 등급별 배점과 최종 산출 기준 필요',
             '전주교육대학교':'28 수시 배점 학년도 혼재 · 자격만 사용',
             '제주대학교':'27 수시 확정 기준 적용 · 28 별도 시행계획',
            }.get(t['name'],gap)
            if any(r['mode']=='d3special' for r in rr):gap='27 과탐 공식 변환표 미확보 · 총점 보류'
        if audit:
            if old:gap='부산대 연제 27·28 참조 · 합계 중복 제외'
            if uid==pending[0]['university_id']:gap='27 교육청 계획 분석 · 대학 확정본 및 28 원문 확인 필요'
            if t['name']=='전남대학교' and n27['guide']:gap='27 확정 요강 · 비교내신 출결 예시 불일치 대상 제외'
            if t['name']=='대구교육대학교':gap='27 과목별 최고점 필요 · 28 영어·출결 외 최종 산식 필요'
            if t['name']=='청주교육대학교':gap='28 시행계획 · 영어 부분 환산, 나머지 세부 산식 필요'
        vals=[t['group'],label,f"{n27['guide']}/{n27['plan']}/{n27['portal']}",n28,
            *[sum(flags(r)[key] and flags(r)[level] for r in rr) for key in ('school','exam') for level in ('full','partial')],
            tally('minimum'),tally('eligible'),sum(len(r.get('benchmarks',[])) for r in rr),
            cc['plan'],cc['ratios'],cc['history'],cc['competition'],cc['result'],gap]
        if d3:
            vals.extend([uid,*ratio(rr),n27['draft'],n27['faq'],
                '기존 UUID 활성화 대기' if not t['active'] else '부산대 연제 참조' if old else 'QA 후보'])
        matrix.append(vals)
        output.append('|'+ '|'.join(map(str,[*vals[:4],f'{vals[4]}/{vals[5]}',f'{vals[6]}/{vals[7]}',
           f'{vals[8]}/{vals[9]}',vals[10],f'{vals[11]}/{vals[12]}',vals[13],gap]))+'|')
        for y in sorted({2027,2028}|{r['year'] for r in rr}):
            yr=[r for r in rr if r['year']==y]
            if not yr:
                candidates=[d for d in pending if d['university_id']==uid and d['year']==y]
                source=candidates[0] if candidates else {}
                for route in source.get('tracks',[{}]):
                    details.append([label,uid,t['campus'],'',y,'',route.get('track'),'','공지' if source else '근거 필요',
                       '',*['확인 필요']*6,'','자료 조회만' if y==2028 and cc['plan'] else '미연결',gap,'',route.get('url',source.get('notice')),'','',''])
                    if d3:details[-1].extend(['추가 공식 근거 필요','','',''])
                    if audit:details[-1].extend(['추가 근거 필요']+['']*9)
            for r in yr:
                f=flags(r)
                src=r['source']
                details.append([label,r['university_id'],r['campus'],
                  ' / '.join(ids.get((r['university_id'],b),'추가 매핑 필요') for b in r['campus'].split('·')),y,r['phase'],r['track'],r['scope'],'교육청 시행계획안 분석' if r['id'].startswith('d4special-dg27-') else stages[r['stage']],
                  r.get('scale'),*['완전' if f[k] and f['full'] else '부분' if f[k] else '별도 근거 필요' for k in ('school','exam')],
                  '판정' if f['minimum'] else '별도 확인','기본조건' if f['eligible'] else '대학 확인',
                  len(r.get('benchmarks',[])),'입력별' if f['simulation'] else '미연결',r['id'],
                  'QA 규칙 · 목표 비활성' if not t['active'] else 'APP·WEB QA 공통',r.get('note',''),r['revision'],
                  src['url'],','.join(map(str,src.get('pages',[]))),src['sha256'],(r.get('minimum_source') or {}).get('url')])
                if d3:details[-1].extend([status(r),int(quantitative(r)),r.get('supersedes',''),
                    sum(len(b['metrics']) for b in r.get('benchmarks',[]))])
                if audit:details[-1].extend([*linkage(r,known,ids,tracks),src['title'],src.get('hash_scope','')])
    write(dest,'required','군|대학|27요강/계획/어디가|28계획|교과완전|교과부분|수능완전|수능부분|최저|기본자격|개인비교경로|28모집행|28비율행|과거입결경로|경쟁률수치|성적지표수치|추가근거'+('|추적 UUID|정량 완전 전형|정량 대상 전형|27안|27FAQ|연결 상태' if d3 else ''),matrix)
    write(dest,'rules','대학|적용 UUID|캠퍼스|기존·C후보 캠퍼스 ID|학년도|시기|전형|모집단위·적용범위|근거|등급제|교과|수능|최저|자격|비교경로|시뮬레이션|규칙 ID|제품 연결|근거·주의|revision|공식 URL|쪽|출처 SHA256|별도 최저표'+('|정량 상태|분모 포함|이전 규칙 ID|비교 지표 수' if d3 else '')+('|캠퍼스 연결|대학·학년도·시기·전형 일치 단위수|동일 명칭 전형수|캠퍼스 포함 일치 단위수|캠퍼스 포함 전형수|적용 제한|발표일|개정일|문서명|해시 범위 특이사항' if audit else ''),details)
    write(dest,'regional','대학|구분|전형|모집단위|명칭상 분야|지역인재 명시'+('|학년도|기준' if d3 else ''),[r+[2028,'시행계획 · 명칭 분류, 개인 자격 별도'] for r in regional] if d3 else regional)
    print('rows',len(matrix),len(details),len(counts),len(regional))
    print('slot levels',sum(bool(v[10]) for v in matrix),sum(bool(v[3]) for v in matrix),sum(bool(v[4]+v[6]) for v in matrix))
    print('no rules',[slot(t) for t in targets if not any(match(t,r) for r in all_rules)])
    print('regional',[(t['name'],len(units[t['id']]))for t in targets if t['group']=='D'])
    print('\n'.join(output))

if __name__=='__main__':
    build(Path(sys.argv[1]),'--d3' in sys.argv or '--d4' in sys.argv,Path(sys.argv[sys.argv.index('--d4')+1]) if '--d4' in sys.argv else None)
