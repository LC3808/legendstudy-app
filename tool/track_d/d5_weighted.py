"""Two verified variants of the 2028 credit-weighted school score."""
from rules import field, CHECK
from d5region import PRIVATE, sha256, source_plan, attendance
from zipfile import ZipFile

SHA = 'ab3a3188a7a71b61c900cbe04e0c07f3f8247f4679b32e838be51986f97da541'
MEMBERS = {
 '서강대학교':'091d56a3a3828fec0ed38a40aa4ed28dfbb01b95787b11e9b31b3ebb54ec1ea7',
 '서경대학교':'2288eacb15cf13a5cc867af981d43d20783b92ce66ea71cffaa5c937fcfb2e67',
}


def weighted(base):
    path=PRIVATE/'d5special/ad3.zip'
    assert sha256(path.read_bytes()).hexdigest()==SHA
    archive={}
    with ZipFile(path) as bundle:
        for name,h in MEMBERS.items():
            key=name+'[서울][본교]'
            filename,=[f for f in bundle.namelist() if f.startswith(key+'_2028_')]
            assert sha256(bundle.read(filename)).hexdigest()==h
            archive[key]=dict(member=filename,archive_sha256=SHA,sha256=h,published='2026-05-15',
                revised=None,url='https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000256178&fileSn=1')
    for row in base.values():
        name=row['university']
        if row['year']!=2028 or name not in MEMBERS or not row['track'].startswith('학생부교과('):
            continue
        track=row['track']
        dual=name=='서강대학교'
        for scale in ([5] if dual else [5,9]):
            r=dict(row,id=f"d5w-{row['id']}-{scale}",mode='d5region-school',school=True,
                formula='dual_mean' if dual else 'area_mean',complete=dual,scale=scale,semesters=5,
                revision='d-20261224.5',scope=row['scope']+f' · {scale}등급제',fields=list(row['fields']),
                all_subjects=dual)
            if scale==5:
                r['supersedes']=row['id']
            source_plan(r,archive,'[서울][본교]',[10,28,32] if dual else [8,10,14,15])
            if dual:
                attendance(r)
                r.update(maximum=1000,checks=dict(recommend='국내 고교의 2028학년도 졸업예정자로 학교장 추천을 받았나요?',
                    terms='원서 마감일에 4학기 이상 교과 성적이 있고 시행계획 10쪽의 지원 제외 학교·과정에 해당하지 않나요?'),
                    note='체육·예술을 제외하고 반영해요. 석차등급과 성취도는 따로 계산해요. 4학기 이상 필요해요. 학폭 감점 전 시행계획 기준이에요.')
            else:
                r.update(weights=[50,10,10,30] if '언어' in track else [10,10,50,30] if '수리' in track else [25]*4,
                    checks=dict(domestic='국내 고교의 반영 가능한 학생부가 있고 전형별 졸업 시기와 자격(시행계획 8쪽)을 충족하나요?',
                        attended='2028학년도 수능에 응시했나요?'),
                    note='교과별 4학점 미만은 해당 영역 0점이에요. 한국사는 사회에 포함하고 사회·과학은 합산해요. 반영 배점 확정 전이라 100점 기준으로만 보여 드려요.')
            r['fields'] += [field('confirmed','학기와 반영 대상 과목을 확인했나요?',options=['확인 전','확인했어요'])]
            r['fields'] += [field(k,q,options=CHECK) for k,q in r['checks'].items()]
            yield r



def gyeonggi(base):
    from d5region import ARCHIVES
    path=PRIVATE/'d5special/ad1.zip'
    assert sha256(path.read_bytes()).hexdigest()==ARCHIVES[1][2]
    with ZipFile(path) as bundle:
        for suffix,key,h in [('10','[경기][본교]','9a837c2b2899cc02f3fae6545d81bea2d4f014a6984a356cd71acae55b6db429'),
                             ('11','[서울][제2캠퍼스]','8b035dd0cd6cdc44d2799e33f8e0b9d233d99e7ae3210a428d7353c8d8a59546')]:
            row=base['p28-479-'+suffix]
            label='경기대학교'+key
            member,=[f for f in bundle.namelist() if f.startswith(label+'_2028_')]
            assert sha256(bundle.read(member)).hexdigest()==h
            r=dict(row,id='d5w-'+row['id'],supersedes=row['id'],revision='d-20261224.5',formula='rank_credit',
                   scale=5,school=True,mode='d5region-school',semesters=5,maximum=100,complete=True,
                   checks=dict(graduate='2028년 국내 고교 졸업예정자로 반영 가능한 교과 성적이 3학기 이상 있나요?'),
                   fields=list(row['fields']),note='2028년 국내 고교 졸업예정자 기준이에요. 3학년 1학기까지 공통·일반·진로의 석차등급과 미인정 출결을 반영해요. 검정고시·기졸업자와 비교내신은 제외해요.')
            assert row['minimum'][0]['limit']==7
            source_plan(r,{label:dict(member=member,archive_sha256=ARCHIVES[1][2],sha256=h,published='2026-05-15',
                revised=None,url='https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000256172&fileSn=1')},
                key,[7,8,12,13,28,29])
            if suffix=='10':
                r['fields'].append(field('department','지원하는 모집단위 소속',options=['선택 전','인문·예술체육·사회과학','소프트웨어경영·융합과학·창의공과']))
            attendance(r)
            r['fields'] += [field('confirmed','반영 과목과 학점을 확인했나요?',options=['확인 전','확인했어요']),
                            field('graduate',r['checks']['graduate'],options=CHECK)]
            yield r
