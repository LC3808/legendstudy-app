"""Pin first-edition plans, preserving existing IDs, minimum criteria and source history."""
from zipfile import ZipFile
from d5region import PRIVATE, sha256, source_plan, attendance, choose
from rules import CHECK, field

REV = 'd-20261224.6'
SOURCES = {
    '경희대학교[서울][본교]': (1,'7eeecb3015dee43d9827a3d17a78c5a0670b8acb0c423a41fd44c4aea525d7dc',[22,23,57,58,60]),
    '국민대학교[서울][본교]': (2,'01d0c5af2bd86c608b4510337757915abd29efeab51b4a124a8fe1a8565378f6',[15,16,51,52,53,54]),
    '이화여자대학교[서울][본교]': (4,'c89a3d384370b66ccc5e388dbf5c684331504dd36cf1d548f51c7adc195876de',[10]),
    '아주대학교[경기][본교]': (3,'2d76d33b7f5e86f50a94390b9c27053903293fb4e19a5075ca48d2219ee8edcb',[1,3,6,7,11]),
    '한성대학교[서울][본교]': (4,'3aebeda8ba720a99e31de5ea232fd77cc14072fc486b9e2ce2d35bd0666fb828',[5,10,11,13]),
    '숙명여자대학교[서울][본교]': (3,'7a33e0cc4acb6141ddd27239d7bc143505863e3c6c67e19fe9cda6a5accc05b3',[11]),
    '성신여자대학교[서울][본교]': (3,'1ad2bb29d2139057ee2f6183b362e83488e2852ced7e4eb6ec2eacde5e4bd784',[11,19,20,21]),
    '인하대학교[인천][본교]': (4,'9656586f66923be001c5029920dc4717af856579e5cbe23039e6f76eb4110dbf',[35,36]),
    '서울여자대학교[서울][본교]': (3,'b545615947697358b2d0b38dc8225af7fa6ee9c7980cec1fb51b785913ddbdb1',[15,21,22,23]),
    '한국항공대학교[경기][본교]': (4,'c87ff76a9c3a29547af7320299ab694f3f2a7b5ec0a9bc464b03fe56b2b58883',[9,10,14,18]),
}


def plans():
    result={}
    from d6exam import ARCHIVE
    for part,(fid,sn,digest) in ARCHIVE.items():
        path=PRIVATE/f'd5special/ad{part}.zip'
        assert sha256(path.read_bytes()).hexdigest()==digest
        with ZipFile(path) as z:
            for key,(n,h,pages) in SOURCES.items():
                if n!=part:
                    continue
                member,=[x for x in z.namelist() if x.startswith(key+'_2028_')]
                assert sha256(z.read(member)).hexdigest()==h
                result[key]=dict(sha256=h,archive_sha256=digest,member=member,published='2026-05-15',
                    url=f'https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId={fid.zfill(20)}&fileSn={sn}',revised=None)
    return result


def additions(base):
    archive=plans()
    for rid,formula,scale,complete in [
        ('p28-524-6','rank_85',5,True),('p28-525-3','career_85',9,True),
        ('p28-601-5','attendance_50',5,False),('p28-496-6','career_preferred',5,False),
        ('p28-497-3','career_preferred',5,False),('p28-497-4','career_preferred',5,False),
        ('p28-578-3','fusion_five',5,True),('p28-578-4','fusion_five',5,True),
        ('p28-574-3','credit_bands',5,False),('p28-656-9','career_table',5,False),
        ('p28-656-10','career_night',5,False),
        ('p28-570-6','choice_matrix',5,True),('p28-570-7','career_four',9,False),
        ('p28-606-3','achievement_three',5,False),('p28-566-3','attendance_credit',5,False),
        ('p28-655-3','area_bonus',5,False),('p28-655-4','area_five',9,False)]:
        old=base[rid]
        r=dict(old,id='d6-'+rid,revision=REV,supersedes=rid,mode='d6focus',formula=formula,scale=scale,
               semesters=6 if formula=='career_four' else 5,complete=complete,school=True,
               fields=list(old['fields']),maximum=100 if complete or formula=='attendance_credit' else None)
        key,=[k for k in archive if k.startswith(old['university']+'[')]
        source_plan(r,archive,key[len(old['university']):],SOURCES[key][2])
        if formula in ('rank_85','career_85'):
            r['maximum']=1000
            choose(r,'인문계 · 자유전공(A) · 미래융합전공(A)' if scale==5 else '자유전공(A) · 미래융합전공(A)',
                     '자연계 · 자유전공(B) · 미래융합전공(B)' if scale==5 else '자유전공(B) · 미래융합전공(B)')
            if scale==9:
                r['fields'].append(field('diploma','고교 졸업 시기',options=['선택 전','2022년 2월~2027년 2월','2021년 2월 이전(포함)']))
            r['checks']=dict(recommend='학교장 추천을 받았고 3학년 1학기까지 지정 교과 석차 성적이 3학기 이상 있나요?',
                eligible='지원 가능한 국내 고등학교의 '+('2028년 2월 졸업예정자인가요?' if scale==5 else '2027년 2월까지 졸업한 학생인가요?'))
            r['note']=('5등급제 · 융합선택을 제외하고 진로선택의 석차등급을 반영해요.' if scale==5 else
                '9등급제 · 2022년 2월 이후 졸업자의 진로선택은 성취도 상위 3과목을 반영해요. 동점이면 이수단위가 큰 과목을 우선해요.')+' 국어·영어·수학과 A는 사회, B는 과학을 반영해요. 공통·일반 85%, 진로 15%이며 반영할 진로 과목이 없으면 공통·일반만 사용해요. '+old['note']
        elif formula=='attendance_50':
            r['fields'].append(field('absences','미인정 결석 일수',0,1100))
            r['checks']=dict(recommend='학교장 추천(고교당 최대 20명)을 받았나요?',
                eligible='2028년 2월 졸업예정자로 지원 가능 고교에서 2022 개정 교육과정 5학기 성적을 취득했고 학교폭력 기재가 없나요?')
            r['note']='석차등급이 있는 전 과목의 10점 기준 학점 가중평균과 출결 50점을 구분해요. 교과 800점의 최종 산출 세칙은 추가 확인이 필요해요. 서류 150점은 정성평가예요. '+old['note']
        elif formula=='career_preferred':
            r['arts']=rid=='p28-497-3'
            if not r['arts']:
                choose(r,'인문','자연',*(['자율·자유전공'] if rid=='p28-496-6' else []))
            attendance(r)
            r['fields']+=[field('service_hours','3년간 봉사 시간',0,10000),
                          field('early_entry','조기졸업·상급학교 조기입학',options=['선택 전','해당 없음','해당'])]
            r['checks']=dict(recommend='대학 핵심역량 기준에 따라 학교장이 추천했고 학교폭력 처분이 없나요?',
                eligible='지원 가능 국내 고교 졸업예정자로 교과 성적이 3학기 이상 있나요?')
            r['note']='사회·과학 진로선택은 석차와 성취도 중 유리한 등급을 써요. 미인정 지각·조퇴·결과 2회는 결석 하루예요. 봉사 15시간부터 만점이에요. 등급별 배점과 출결표 확인 전에는 총점을 표시하지 않아요. '+old['note']
        elif formula=='fusion_five':
            attendance(r)
            r['checks']=dict(recommend='학교장 추천을 받은 2027년 12월 이후 졸업예정자이며 조기졸업에 해당하지 않나요?',
                eligible='인정 고교에서 5학기를 이수했고 전형의 지원 제외 대상에 해당하지 않나요?')
            r['note']='국어·수학·영어·과학·사회 교과의 등급 80%와 성취도 20%를 반영해요. 사회·과학 융합선택은 성취도 상위 5과목을 사용해요. 교과 90점과 출결 10점 기준이며 학교폭력 감점은 별도예요. '+old['note']
        elif formula in ('choice_matrix','career_four'):
            attendance(r)
            choose(r, *(['인문계열'] if scale==5 else []),'자연·첨단분야전공' if scale==5 else '첨단분야전공','자유전공')
            r['checks']=dict(recommend='국내 고교 3학기 이상 성적이 있고 학교장 추천을 받았나요?',
                eligible='요강의 지원 제외 학교·과정이나 학교폭력 조치에 해당하지 않나요?')
            r['note']=('2028 졸업예정자 · 공통 과목과 선택 상위 10개의 학점 가중평균을 반영해요. 분포 기준 초과 시 0.1% 감점해요.'
                if scale==5 else '졸업자 · 2015 교육과정 진로 상위 4개와 출석을 확인해요. 9등급별 점수표 확인 전에는 교과 총점을 내지 않아요.')
            r['note']+=' 수강 인원이 한 명인 과목은 제외해요. 지각·조퇴·결과 세 번은 결석 하루예요.'
        elif formula=='credit_bands':
            r['checks']=dict(domestic='2028년 2월 국내 고교 졸업예정자로 5학기 이상 재학하고 성적이 기재됐나요?',
                required_courses='국어·수학·영어·사회·과학 교과별로 한 과목 이상 이수했나요?')
            r['note']='약학부 · 융합선택은 정량 계산에서 제외해요. 공통·일반은 석차와 성취도 70:30, 진로는 30:70이에요. 성취도 변환표 확인 전에는 학점과 석차등급 평균만 표시해요.'
        elif formula in ('career_table','career_night'):
            if formula=='career_table':
                choose(r,'인문사회·AI패션·문학문화콘텐츠','IT공과·AI응용·융합보안·미래모빌리티·AI기계로봇','상상력인재학부')
            r['checks']=dict(domestic='2028년 2월 졸업예정자로 지원 가능한 국내 고교에서 전 과정을 이수했나요?',
                required_courses='5학기마다 반영 과목이 있고 교과별 석차등급이 있는 과목을 3개 이상 이수했나요?')
            r['note']='5등급제 · 진로선택은 등급과 성취도 중 높은 성적을 반영하고 융합선택은 제외해요. 과목별 환산표 범위만 보여 드려요. 학점 합산 방식과 학교폭력 감점은 별도 확인이 필요해요.'
        elif formula=='achievement_three':
            r['source']['title']+='(안)'
            r['note']='2028 졸업예정자 · 진로·융합 상위 3개는 성취도가 같으면 학점이 큰 과목을 우선해요. 등급 환산표는 모집요강에 공지될 예정이에요. 석차등급 반영 과목이 10개 이하면 교과 0점이에요.'
        elif formula=='attendance_credit':
            r['checks']=dict(recommend='2028년 2월 국내 고교 졸업예정자로 학교장 추천을 받았나요?',
                eligible='지원 제외 학교나 학교폭력 조치 기록에 해당하지 않나요?')
            r['fields'] += [field(k,'미인정 '+n+' 횟수',0,1100) for k,n in
                            [('absences','결석'),('late','지각'),('early','조퇴'),('missed','결과')]]
            r['note']='2028년 2월 졸업예정자 · 5학기 동안 석차등급이 있는 반영 교과 60학점 이상이 필요해요. 결석 2회 초과 시의 감점 범위가 모호하면 교과점수만 표시해요.'
        else:
            choose(r,'공과·AI융합·스마트드론·AI자율주행·공학적성','항공경영·항공운항·자유전공')
            r['checks']=dict(domestic='지원 가능한 국내 고교에서 3학기 이상 이수한 '+('졸업예정자' if scale==5 else '졸업자')+'인가요?')
            r['note']=('사회·과학 진로선택은 등급과 성취도 중 유리한 점수를 사용해요. 융합선택은 최대 3개 가산해요.'
               if scale==5 else '교과별 상위 5개와 진로선택 최대 3개의 가산표를 확인해요.')
            r['note']+=' 교과 내 학점 처리와 가산 적용 기준이 확정될 때까지 교과별 값만 제공해요.'
        r['fields'] += [field('confirmed','학기와 과목을 확인했나요?',options=['확인 전','확인했어요'])]
        r['fields'] += [field(k,q,options=CHECK) for k,q in r['checks'].items()]
        yield r


# Same published table and track. Preserve both D5 identifiers in the history
# view, but never offer students a second, minimum-only version of the rule.
# Both old 5-band coefficient examples are now covered by the full Jeju
# course calculation. A minimum belongs to the destination cohort only.
JEJU_EXAMPLES={'p28-jj-relative','p28-jj-fusion'}
ALIASES={**dict.fromkeys(sorted(JEJU_EXAMPLES),'d5region-p28-617-3-5'),'adiga-2027-78-recommended':'x27-78-hum','adiga-2027-203-recommended':'x27-203-school'}


def school27(base):
    for old,canonical in ALIASES.items():
        a,b=base[old],base[canonical]
        assert a['source']['sha256']==b['source']['sha256'] and b['complete']
        assert all(a[k]==b[k] for k in ('campus','year','phase','track','university_id'))
        if old in JEJU_EXAMPLES:
            assert a['scale']==b['scale']==5 and not a.get('minimum')
            assert set('국어국문학과 영어영문학과 사학과 철학과 경제학과'.split()) <= set(
                b['scope'].split(':')[1].split(' · ')[0].split(', '))
        else:
            assert a['minimum']==b['minimum']
    # The portal combines both streams. The guide has different exam checks,
    # but the same grade weights. Do not substitute one stream's eligibility.
    a,b=base['x27-ewha-hum'],base['x27-ewha-nat']
    i='adiga-2027-163-recommended'
    assert {k for k in a if a[k]!=b.get(k)}=={'id','scope','fields','checks'}
    assert a['minimum']==base[i]['minimum'] and a['year']==base[i]['year']
    prompt='인문계열은 국어, 자연계열은 수학 영역을 응시했나요?'
    yield dict(a,id='d6-'+i,revision=REV,supersedes=i,track=base[i]['track'],scope=base[i]['scope'],
        minimum_source=base[i]['source'],checks=dict(a['checks'],exam=prompt),
        fields=[dict(f,label=prompt) if f['key']=='exam' else f for f in a['fields']])
    images={'20260526_184121701_81744.png':'20c3e12a1c368556207590768098696efb183100e4bc7d02a2952d6bcb17019b',
            '20260522_174224478_85699.png':'ade0d311c38850c6610bd9aa950fd0ff098fa130516ba18e6739c0718d762576'}
    portal=(PRIVATE.parent/'TrackC_20261223/0000169-2027.html').read_bytes()
    for name,digest in images.items():
        assert name.encode() in portal and sha256((PRIVATE/'d6compare'/name).read_bytes()).hexdigest()==digest
    for suffix in ('hum','nat','med'):
        i='adiga-2027-169-regional-'+suffix
        old=base[i]
        assert sha256(portal).hexdigest()==old['source']['sha256']
        row=dict(old,id='d6-'+i,supersedes=i,revision=REV,formula='career_rank3',mode='d6focus',
           maximum=1000,school=True,complete=True,semesters=6,scale=9,stream=suffix,
           source=dict(old['source'],images=images,section='Ⅲ-1 교과 영역 평가방법 · 산출식 ③·④'),
           fields=[*old['fields'],field('semester','졸업 여부',options=['졸업 예정','졸업']),
                   field('confirmed','학기와 과목을 확인했나요?',options=['확인 전','확인했어요'])],
           note='국어·수학·영어와 '+('사회(한국사 포함)' if suffix=='hum' else '과학')+'을 반영해요. 진로선택은 성취도가 높은 순으로 3개까지, 동점이면 이수단위가 높은 과목부터 반영해요. '+old['note'])
        if suffix!='med':
            row['fields'].append(field('department','반영 교과 구분',options=['선택 전','해당 계열 일반 모집단위','자유전공융합학부(사회·과학 모두 반영)']))
        yield row
