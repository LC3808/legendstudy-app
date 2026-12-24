"""Chungcheong and Honam transcript policies from pinned PDFs. No transcript inputs."""
import json
from copy import deepcopy
from pathlib import Path
from hashlib import sha256

from rules import field, CHECK

DATA = Path("data/track_d")
PRIVATE = Path.home() / "LegendStudy_Private/TrackD_20261224"
REGION = '충청권(충북·세종·대전·충남)'
DOCTORS = [
    ('청주', '청주권(청주·보은·옥천·영동·증평·진천)', 46),
    ('충주', '충주권(충주·괴산·음성)', 49),
    ('제천', '제천권(제천·단양)', 52),
    ('광역', REGION, 55),
]


def new_routes(rows, plan):
    for ix, (name, district, page) in enumerate(DOCTORS):
        base = 'p28-cb-1-7' if plan else 'x27-cb-reg-med'
        r = deepcopy(rows[base])
        r['id'] = ('p28-' if plan else 'x27-') + 'cb-dr-' + str(ix)
        r['track'] = '학생부교과(지역의사' + ('광역권전형)' if ix == 3 else f'진료권({name})전형)')
        r['source']['pages'] = [9, 10, 11, 12] if plan else [page, page+1]
        r['checks'] = dict(
            middle=f'{REGION}의 중학교 전 과정을 이수·졸업하고 재학 중 충청권에 거주했나요?',
            region=f'{district} 고교의 입학부터 졸업까지 전 과정 이수와 같은 권역 거주 요건을 충족하나요?',
            service_intent=('충청북도' if ix == 3 else name+'권')+'에서 의사 면허 취득 후 10년 동안 의무복무할 의사가 있나요?',
        )
        r['minimum'][0]['limit'] = 6
        yield r
    for group, j, limit in [('med', 7, 6), ('pharm', 6, 8), ('nurse', 8, 11 if plan else 7)]:
        r = deepcopy(rows['p28-cb-1-'+str(j) if plan else 'x27-cb-reg-'+group])
        r['id'] = ('p28-' if plan else 'x27-') + 'cb-aid-' + group
        r['track'] = '학생부교과(지역경제배려대상자전형)'
        r['source']['pages'] = [9, 11, 12] if plan else [43, 44, 45]
        r['checks']['assistance'] = '수급자·차상위계층·한부모가족 지원대상 중 하나에 해당하며 증빙을 제출할 수 있나요?'
        r['minimum'][0]['limit'] = limit
        yield r


def convert(row, scale, replace):
    r = deepcopy(row)
    key = r['id']
    cn = key.startswith('x27-cn-')
    plan = r['year'] == 2028
    if replace:
        r['supersedes'] = key
    r.update(id='d4region-'+key+'-'+str(scale), revision='d-20261224.4',
             mode='d4region-school', scale=scale, school=True, complete=True,
             all_subjects=cn, maximum=100 if cn else 80,
             formula='credit_mean' if cn else 'weighted' if scale == 5 else 'semester_mean')
    subjects = '국어 영어 수학 사회 과학 한국사'.split()
    r['subjects'] = subjects
    pages = r['source']['pages']
    if cn:
        pages.extend([94, 95, 97])
        r['rank'] = list(range(100, 19, -10))
        policy = ('국영수·한국사·사회·과학과 기술·가정·제2외국어·한문 및 지정 전문교과를 학점으로 가중해요. '
                  '기타는 반영하는 과목만 선택하세요. 예체능·교양과 석차 없는 과학탐구실험은 빼세요.')
    else:
        pages.extend([23,24,25,27,28] if plan else [101,102,103])
        r['rank'] = ([5,4,3,1,0] if scale == 5 else [10,9.5,9,8,7,6,4.5,2.5,0] if plan
                     else [10,9.5,9,8.5,8,7.5,7,4,0])
        policy = '국영수·사회(역사·도덕 포함)·과학에서 같은 학년의 동일 과목은 두 학기 점수를 먼저 평균하고 총 학점으로 가중해요.'
    r['source']['pages'] = sorted(set(pages))
    r['source']['section'] = '지원 자격·전형 방법·수능 최저·학생부 반영 및 성적 산출'
    r.pop('semesters', None)
    r.pop('career', None)
    fields = [field('confirmed', '반영 과목과 학점을 학생부에서 모두 확인했나요?', options=['확인 전','확인했어요'])]
    if scale == 5:
        r['career'] = [5,4.5,3.5,1.5,0]
        r['scope'] += ' · 2028 졸업 예정 5등급제'
        policy += ' 3학년 1학기까지 석차등급과 성취도가 함께 있는 경우예요. 석차가 없으면 분포 환산점까지만 안내해요.'
    else:
        if plan:
            r['scope'] += ' · 2027 이전 졸업 9등급제'
            policy += ' 이전 졸업자 9등급표로 전 학기를 반영해요.'
        else:
            fields.insert(0, field('semester','졸업 여부',options=['졸업 예정','졸업']))
            policy += ' 졸업 예정자는 3학년 1학기까지, 졸업자는 전 학기를 반영해요.'
        policy += ' 진로선택은 성취도별 비율이 필요해요.'
    minimum = r['minimum'][0]
    checks = r['checks']
    math = '수학 포함 ' if 'math' in minimum['required'] else ''
    rule = f"최저는 {math}{minimum['count']}개 영역 합 {minimum['limit']} 이내예요."
    if plan:
        science = any('inq2' in x for x in minimum['sets'])
        rule += ' 탐구는 '+('통합과학' if science else '통합사회·통합과학 중 상위 한 과목')+'을 반영해요.'
        checks['attended'] = r['attendance']
        rule += ' 시행계획은 최종 모집요강에서 달라질 수 있어요.'
    else:
        pair = minimum['inquiry'] == 'average'
        kind = key.rsplit('-',1)[-1]
        advanced = kind in ('med','pharm') or (cn and kind=='vet') or '-dr-' in key
        science = kind in ('vet','engineering') or advanced
        inquiry = '과탐' if science else ('사탐·과탐' if kind=='nurse' and not cn else '탐구')
        rule += ' '+inquiry+(' 두 과목 평균을 소수점까지 반영해요.' if pair else ' 상위 한 과목을 반영해요.')
        checks['exam'] = ('국어·영어·한국사, 수학'+(' 미적분 또는 기하' if advanced else '')+
                          ', '+inquiry+(' 두 과목' if pair else ' 한 과목 이상')+'에 응시했나요?')
    fields += [f for f in r['fields'] if f['key'].startswith('g_')]
    fields += [field(k, label, options=CHECK) for k, label in checks.items()]
    r['fields'] = fields
    r['note'] = rule+' '+policy+' 국내 학생부 기준이며 학폭 감점 전 점수예요.'
    return r


def jeonnam():
    from itertools import combinations
    digest = '4001f0044701c305fb25b82613845b0c1644081db7d263487cd7137bad0baae2'
    assert sha256((PRIVATE/'d4region/257031.pdf').read_bytes()).hexdigest() == digest
    # pp.12–15 actual seats; None = no selection; 0 = no minimum.
    routes = [
        ('med','의학과',14,3,[None,5,6],[0, 86, 4]),
        ('dental','치의학전문대학원 학·석사통합과정',15,3,[5,6,7],[5, 12, 1]),
        ('vet','수의예과',13,3,[6,7,None],[10, 14, 0]),
        ('pharm','약학부',14,3,[6,7,8],[9, 25, 2]),
        ('nurse','간호학과',12,3,[9,10,0],[10, 20, 2]),
        ('biz','경영학부',12,3,[9,10,None],[55, 40, 0]),
        ('econ','경제학부',12,3,[9,10,None],[24, 22, 0]),
        ('industrial','산업공학과',12,2,[7,8,None],[11, 11, 0]),
        ('math-ed','수학교육과',13,2,[7,8,None],[6, 4, 0]),
        ('phys-ed','물리교육과',13,2,[7,8,None],[4, 5, 0]),
        ('chem-ed','화학교육과',13,2,[7,8,None],[4, 3, 0]),
        ('math','수학과',15,2,[8,9,None],[6, 6, 0]),
        ('stat','통계학과',15,2,[8,9,None],[4, 4, 0]),
        ('physics','물리학과',15,2,[8,9,None],[9, 9, 0]),
        ('fish','수산생명의학과',14,2,[8,9,None],[13, 5, 0]),
    ]
    for code, scope, page, count, limits, seats in routes:
        for i, (limit, track) in enumerate(zip(limits,['일반','지역인재','지역균형'])):
            assert bool(seats[i]) == (limit is not None)
            if limit is None:
                continue
            source = dict(title='전남대학교 2027학년도 수시모집요강',
                url='https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000257031&fileSn=1',
                sha256=digest,pages=[page,22+i]+([25] if i==2 else [])+[48,49,50,59,60],
                published=None,revised=None,section='모집 인원·지원 자격·교과·진로·출결 반영·최저·소수 처리')
            checks = dict(graduate='국내 고교 졸업(2027년 2월 예정 포함) 또는 동등 이상 학력인가요?')
            if i:
                checks = dict(region='광주·전남·전북의 초중등교육법 제2조 고교에서 입학부터 졸업(2027년 2월 예정 포함)까지 마쳤나요? 영재학교·각종학교·학력인정학교는 제외해요.')
                if code in ('med','dental','nurse','pharm'):
                    checks['resident'] = '2022년 전 중학교 입학인가요? 이후 입학했다면 비수도권 중학교와 호남권 고교 전 과정을 이수하고 그 기간 각 학교 소재 지역에 살았을 때만 예를 선택하세요.'
                if i==2:
                    checks['aid'] = '기초생활보장 수급권자·수급자·차상위 또는 한부모 지원 대상자로 본인 명의 증빙을 낼 수 있나요?'
            fields = [field('confirmed','국내 9등급제, 2022년 2월 이후 졸업(예정)자로 3학년 1학기까지 반영 과목·학점과 미인정 출결란을 확인했나요?',options=['확인 전','확인했어요']),
                field('absences','미인정 결석 일수 (21일 이상은 21)',0,21),
                field('late','미인정 지각·조퇴·결과 합계 (63회 이상은 63)',0,63)]
            note = '수능 최저는 없어요.'
            extra = {}
            if limit:
                pair = code in ('med','dental')
                sci = pair or code in ('vet','pharm') or code.endswith('-ed')
                advanced = sci or code in ('math','stat','physics')
                checks['exam'] = ('2027 수능에서 '+('미적분 또는 기하를 선택하고 ' if advanced else '')+
                    ('과탐 두 과목에 응시했나요?' if sci else '최저에 반영할 영역에 응시했나요?'))
                areas = ['ko','math','en','inq']
                extra['minimum'] = [dict(areas=areas,count=count,limit=limit,required=['math'] if pair else [],
                    inquiry='average' if pair else 'best',
                    sets=[list(x) for x in combinations(areas,count) if not pair or 'math' in x])]
                fields += [field('g_'+k,'최저 · '+s+' 등급') for k,s in zip(
                    ['ko','math','en','inq1','inq2'],['국어','수학','영어','탐구 1','탐구 2'])]
                note = ('최저는 '+('수학 포함 ' if pair else '')+f'{count}개 영역 합 {limit} 이내예요. '+
                    ('과탐 두 과목 평균을 소수점까지 반영해요.' if pair else '탐구는 상위 한 과목을 반영해요.'))
            fields += [field(k,s,options=CHECK) for k,s in checks.items()]
            yield dict(id=f'd4region-jn-{i}-{code}',revision='d-20261224.4',university='전남대학교',
                university_id='f6396984-c0a3-4000-ad01-838bb1ae2ca1',campus='여수' if code=='fish' else '광주',
                year=2027,phase='수시',stage='guide',track=f'학생부교과({track})',scope=scope,source=source,
                mode='d4region-school',school=True,formula='weighted_attendance',fields=fields,
                scale=9,maximum=1000,rank=[100,95,90,85,80,75,70,65,0],career=[15,9,3],
                subjects='국어 영어 수학 한국사 사회 과학'.split(),complete=True,checks=checks,
                note=f'모집요강 기준 {seats[i]}명 모집. '+note+' 국영수·한국사·사회·과학 석차와 진로 상위 3개를 반영해요. 3개 미만이면 비교내신을 써요. 출결은 미인정 항목이 있는 학생부에서 졸업자만 3학년 2학기까지 입력하세요. 학폭 감점 전이에요.',**extra)


def build():
    yield from jeonnam()
    for y in ('27', '28'):
        plan = y == '28'
        rows = {r['id']:r for r in json.loads((DATA/f'expand{y}.json').read_text())
                if r['id'].startswith(('x27-cn-','x27-cb-','p28-cb-0-','p28-cb-1-'))}
        for name in (['cb'] if plan else ['cn', 'cb']):
            digest = sha256((PRIVATE/f'expand{y}'/(name+'.pdf')).read_bytes()).hexdigest()
            assert {r['source']['sha256'] for k,r in rows.items() if '-'+name+'-' in k} == {digest}
        for r in [*rows.values(), *new_routes(rows, plan)]:
            yield convert(r, 5 if plan else 9, r['id'] in rows)
            if plan:
                yield convert(r, 9, False)


if __name__ == '__main__':
    items = list(build())
    assert len(items) == len({r['id'] for r in items}) == 114
    (DATA/'d4region.json').write_text(json.dumps(items, indent=2, ensure_ascii=False)+'\n')
