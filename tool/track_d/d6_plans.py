"""Native 2028 plan components with pinned sources. No inferred grades or deductions."""
from copy import deepcopy
from hashlib import sha256
import json
from d5region import PRIVATE, source_plan
from rules import CHECK, field

YS = 'c80faf0d9a54e490b521ce7e15c664790c2c0fdfa79f27a65b506d594ac4b7ca'
DK = '3c9ded160ad82b6110d15812015a9e2fb9a30d416e50a42232ac092d2be6e140'


def additions(base):
    assert sha256((PRIVATE/'ys28.pdf').read_bytes()).hexdigest()==YS
    archive=PRIVATE.parent/'Admissions_20261212'
    source=next(x for x in json.loads((archive/'expected.json').read_text()) if x['expected']==DK)
    assert sha256((archive/'matches'/source['path'].split('/')[-1]).read_bytes()).hexdigest()==DK
    for key in sorted(base):
        old=base[key]
        if not (key.startswith('ys-2028-') or old.get('formula')=='dk' and old['phase']=='수시'):
            continue
        r=deepcopy(old)
        r.update(id='d6p-'+key,supersedes=key,revision='d-20261224.6')
        if key.startswith('ys-2028-'):
            assert r['source']['sha256']==YS
            if r['mode']=='standard':
                j=int(key.split('-')[-1])
                typ=[0,1,2,1,2,2,2][j]
                assert r['weights']==[[1.5,1,2,1],[1,1.5,1,2],[1,1,1,1]][typ]
                assert r['maximum']==[900,900,900,850,900,850,900][j]
                assert r['denominator']==[900,900,700][typ]
                assert r['english']==[100,95,87.5,75,60,40,25,12.5,5]
                assert r['history']==[0,0,0,0,-.2,-.4,-.6,-.8,-1]
                r.update(complete=True,formula='standard_plan')
                other={3:'서류 100점·면접 50점',5:'면접 50점·실기 100점',6:'실기 100점'}.get(j,'서류 100점')
                r['note']=(f"2028 시행계획 유형 {typ+1} 수능 {r['maximum']}점 기준이에요. "
                           f"통합사회와 통합과학 표준점수를 구분해 입력하세요. 한국사 감점은 배점 환산 후에 적용해요. "
                           f"{other}과 학교폭력 감점은 별도예요. 소수 넷째 자리 표시는 참고용이에요.")
            else:
                assert r['school'] and r['rank']==[70,63,45,25,0] and r['career']==[30,27,20,10,0]
                r.update(formula='plan_ab',all_subjects=True,semesters=5)
                r['note']=('2028 시행계획 추천형 1단계예요. A군은 석차 70점과 성취도 30점을 학점으로 가중해요. '
                           'B군은 융합선택·체육·예술·과학탐구실험이에요. 5단계 E 또는 3단계 C가 있으면 최대 10점 감점이나 단위당 감점은 미정이에요. '
                           '학교폭력 조치 대상자는 지원할 수 없어요. 2단계 서류평가는 별도예요.')
                for f in r['fields']:
                    if f['key']=='confirmed':
                        f['label']='3학년 1학기까지 A·B군 과목과 성취도 평가 단계를 모두 확인했나요?'
        else:
            assert r['source']['sha256']==DK and r['year']==2028 and r['scale']==5
            r['source']['pages']=sorted(set(r['source']['pages']+[34]))
            r['fields']=[f for f in r['fields'] if not f['key'].startswith('fusion')]
            r.update(formula='plan_top3',semesters=5)
            r['note']=(old['note'].split('5등급제')[0].strip()+' 재학생은 5학기, 졸업생은 6학기예요. '
                       '국어·영어·수학·사회(한국사 포함)·과학에서 석차를 우선하며 성취도는 보통교과만 반영해요. '
                       '사회·과학 융합선택은 두 교과를 합쳐 환산점수 상위 3과목이에요. 교과 합산과 출결 차등표가 없어 점수별 과목 수와 융합선택 점수만 표시해요.')
            sports='예체능계열: 스포츠경영학과, 국제스포츠학부운동처방재활전공'
            for scale in (5,9):
                row=deepcopy(r)
                if scale==9:
                    del row['supersedes']
                    row.update(id=row['id']+'-graduate',semesters=6,scale=9,
                               rank=[100,99,98,96,93,85,60,10,0],career=[100,93,10])
                suffix=' · 5등급제 재학생' if scale==5 else ' · 9등급제 졸업생'
                if key=='p28-526-3':
                    assert '예체능계열: 체육교육과' in row['scope']
                    pe=deepcopy(row)
                    pe.pop('supersedes',None)
                    pe.update(id=row['id']+'-pe',scope='예체능계열: 체육교육과'+suffix,
                              note=row['note']+' 체육교육과는 교과 65%, 출결 5%, 실기 30%예요.')
                    yield pe
                    row['scope']=' / '.join(t for t in row['scope'].split(' / ') if '체육교육과' not in t)
                row['note']+=' 교과 95%, 출결 5%예요.'
                if key=='p28-526-6':
                    assert sports in row['scope']
                    special=deepcopy(row)
                    special.pop('supersedes',None)
                    special.update(id=row['id']+'-sports',scope=sports+suffix,arts_only=True,
                        note=row['note'].replace('국어·영어·수학·사회(한국사 포함)·과학','국어·영어·사회(한국사 포함)'))
                    special['checks']['subjects']='국어·영어·사회 모두 반영 가능한 성적이 있나요?'
                    for f in special['fields']:
                        if f['key']=='subjects':
                            f['label']=special['checks']['subjects']
                    yield special
                    row['scope']=' / '.join(t for t in row['scope'].split(' / ') if t.strip()!=sports)
                    assert sports not in row['scope']
                row['scope']+=suffix
                yield row
            continue
        yield r


def pending_exam(base,members):
    old=base['p28-561-8']
    assert old['track']=='수능(농어촌학생)' and old['year']==2028 and not old['complete']
    r=deepcopy(old)
    source_plan(r,members,'[서울][본교]',[20,32,33])
    assert r['source']['sha256']=='091d56a3a3828fec0ed38a40aa4ed28dfbb01b95787b11e9b31b3ebb54ec1ea7'
    r['source']['section']='나군 농어촌학생 · 정시 1유형 A/B · 영어 및 한국사 가산점'
    r.update(id='d6r-sg-rural',supersedes=old['id'],revision='d-20261224.6',
             mode='d6exam',formula='plan_pair_pending',maximum=None,
             english=[50,49.5,48.5,47,45,42.5,39.5,36,32],history=[50,50,50,50,49.5,49,48.5,48,47.5])
    r['note']=('나군 농어촌학생은 A·B 중 높은 국어·수학 가중합에 영어·한국사 가산점과 탐구 변환점수 합의 40%를 더해요. '
               '2028 수능 이후 탐구표 발표 전까지 확인된 항목만 보여 드려요. '+old['note'])
    r['fields']+=[field('ko','국어 표준점수',0,200),field('math','수학 표준점수',0,200)]
    for key,label in [('rural','농어촌 중·고 6년과 부모 포함 거주 또는 초·중·고 12년과 본인 거주 등 요강의 연속 이수·거주 조건을 충족하나요?'),
                      ('required','국어·수학·영어·통합사회·통합과학·한국사에 모두 응시했나요?')]:
        r['fields'].append(field(key,label,options=CHECK))
        r['checks'][key]=label
    assert len({x['key'] for x in r['fields']})==len(r['fields'])
    return r
