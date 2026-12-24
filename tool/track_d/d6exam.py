"""D6 CSAT components. Keep source revisions and minimums separate from scores."""
from copy import deepcopy
from functools import lru_cache
from zipfile import ZipFile

from d5region import ARCHIVES, PRIVATE, sha256
from d5_weighted import SHA
from rules import field, CHECK


REV = 'd-20261224.6'
ARCHIVE = {
    **ARCHIVES,
    2: ('256175', 2, 'aaf585611d59f5ce459ca7fc62544a8a7952480843b603b08a2ff5a97b4106cd'),
    3: ('256178', 1, SHA),
}
SOURCES = {
    '서울대학교': (3, '8a59cc93fb77484064326e6c49826b333d9381dedfbdec21f7d615c3bb10a46e', [26,27,28,30]),
    '고려대학교': (1, '4ed751ac92c41ba021f7ce9aa333d075f655100a9ee73555df89467c74c08b6f', [24,25]),
    '부산대학교': (3, '26f818da23a00591c29ceeabf854fc5a0c1984545572de73583b70520ab09464', [20,31,32]),
    '세종대학교': (3, 'f0b2ea2a85889111efd7bcf0575b203b4523cfe855e84b72200c4a54bd06e1ea', [23,24]),
    '아주대학교': (3, '2d76d33b7f5e86f50a94390b9c27053903293fb4e19a5075ca48d2219ee8edcb', [5,9,15]),
    '중앙대학교': (4, '968c7fde17c6bccb1326f7d404333b991c28739b5ce42461e05ee31360d30209', [32]),
    '충남대학교': (4, 'a9c04e1f24760a84f5cc9d7358bcb355afb5e20af9a112f94e618fd67466630c', [37,38]),
    '죽전': (2, '0bcaa99ccd12f9cbd2e7921b7a8d81abeb44f198b22b02d01f8078fe84f0ce0e', [35]),
    '천안': (2, 'fdc2ce843208153695d1f3ce6e84eb01bead4b895d51da6ae660a8f0764cf9f5', [35]),
}


@lru_cache(None)
def source_index():
    result = {}
    for n, (fid, sn, digest) in ARCHIVE.items():
        path = PRIVATE/f'd5special/ad{n}.zip'
        assert sha256(path.read_bytes()).hexdigest() == digest
        with ZipFile(path) as archive:
            for key, (num, h, pages) in SOURCES.items():
                if n != num:
                    continue
                name = '단국대학교' if key in ('죽전','천안') else key
                member, = [f for f in archive.namelist() if f.startswith(name+'[')
                           and sha256(archive.read(f)).hexdigest() == h]
                result[key] = dict(title=name+' 2028학년도 대학입학전형 시행계획',
                    section='정시 수능 영역·등급별 산출 기준 (PDF 쪽)',
                    sha256=h, archive_sha256=digest, member=member, pages=pages,
                    url=f'https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId={fid.zfill(20)}&fileSn={sn}',
                    published='2026-05-15', revised=None)
    return result


def candidate(base, rid, formula, note, grade, history, *, variants=None, pct=False,
              maximum=None, full=True, omit=(), checks=None):
    row = deepcopy(base[rid])
    old = row['fields']
    if row['year'] == 2028:
        if 'minimum' in row:
            row.setdefault('minimum_source', row['source'])
            note += ' '+row['note']
        else:
            note += ' 시행계획 기준으로 최종 요강에서 달라질 수 있어요.'
        src = row['campus'] if row['university']=='단국대학교' else row['university']
        if src == '경북대학교':
            h = 'b3de91d77dc7dbfaf56a4e883177d2e96e60cbef17bdd6339d073f227aa28b6b'
            assert sha256((PRIVATE/'expand28/knu.pdf').read_bytes()).hexdigest()==row['source']['sha256']==h
            row['source'].update(pages=[44,45,49],section='정시 수능 영역별 산출·최저·지정 영역')
        else:
            row['source'] = deepcopy(source_index()[src])
    # Do not leak the earlier percentage weights to a revised calculation.
    for key in ('weights','total','maximum'):
        row.pop(key, None)
    row.update(id='d6e-'+rid, supersedes=rid, revision=REV, mode='d6exam', formula=formula,
               complete=full, note=note, precision=6, english=grade, history=history)
    if maximum is not None:
        row['maximum'] = maximum
    fields = []
    if variants:
        row['variants'] = [v for _,v in variants]
        fields.append(field('stream','모집요강의 반영 구분',options=['선택 전']+[label for label,_ in variants]))
    names = ['국어','수학'] + (['통합사회','통합과학'] if row['year']==2028 else ['탐구 1','탐구 2'])
    if formula != 'parts':
        for i,(key,title) in enumerate(zip(['ko','math','inq1','inq2'],names)):
            if key in omit:
                continue
            high = 100 if pct or i>=2 else 200
            fields.append(field(key,title+(' 백분위' if pct else ' 표준점수'),0,high))
            if formula=='highest':
                fields.append(field('max_'+key,title+' 해당 시험 전체 최고 표준점수',1,high))
    fields.append(field('english','영어 등급'))
    if history is not None:
        fields.append(field('history','한국사 등급'))
    fields.extend(f for f in old if f['key'] not in {'ko','math','inq1','inq2','english','g_en','history'})
    if checks:
        row['checks'].update(checks)
        fields.extend(field(k,q,options=CHECK) for k,q in checks.items())
    row['fields'] = fields
    return row


def additions(base):
    # Hongik merged cells span Korean and mathematics only. Sejong applicants
    # choose one; do not silently optimize across subjects or select art weights.
    for site in ('seoul','sejong'):
        rid = 'adiga-2027-212-'+site
        item = base[rid]
        h = '69bf6444f549634abdc77ff42082e1bf279a61795367d06524354941cc84bf6f'
        assert sha256((PRIVATE.parent/'TrackC_20261223/0000212-2027.html').read_bytes()).hexdigest()==h
        assert item['source']['sha256']==h
        human = [('인문',[.30,.30,.25,.25,.15])] if site=='seoul' else [
            ('인문 · 국어 선택',[.4,0,.4,.4,.2]),('인문 · 수학 선택',[0,.4,.4,.4,.2])]
        yield candidate(base,rid,'weighted',
            '다군 인문·자연과 해당 캠퍼스자율전공 기준이에요. 사탐·과탐 두 과목의 표준점수를 합산해요. 미술계열은 제외해요.',
            item['english'],item['history'],variants=human+[('자연',[.20,.35,.30,.30,.15])],
            checks={'graduate':'고교 졸업(예정)자 또는 동등 이상 학력이 있나요?',
                    'exam':'선택한 모집계열의 수능 지정 영역과 탐구 2과목에 응시했나요?'})

    # Fixed 200/100 denominators. No Korean history bonus for military contracts.
    for key in ('572-6','572-7','572-8','573-3'):
        total = 1000 if key=='573-3' else 800
        row = candidate(base,'p28-'+key,'weighted',
            f'군계약학과 1단계 수능 {total}점 기준이에요. 한국사 가산은 없어요. 면접·체력 등 후속 절차는 별도예요.',
            [200,198,196,194,170,150,120,100,0], None, maximum=total,
            checks={'exam':'한국사를 포함한 지정 영역에 모두 응시했나요?',
                    'military':'해당 군 계약학과의 지원 요건과 임관 조건을 확인하고 충족하나요?'})
        row['factors'] = [total*.2/200,total*.35/200,total*.1/100,total*.15/100,total*.2/200]
        yield row

    row = candidate(base,'p28-555-5','weighted',
        '지역의사 수시 이월 시 같은 광역권·진료권만 지원할 수 있어요. 의예과 수능 800점에 한국사 가산점을 더해요.',
        [160,158,155,150,145,140,135,130,125],[10,10,10,10,9.8,9.6,9.4,9.2,9],maximum=810,
        checks={'region':'이월 지역과 일치하는 지역의사 자격 및 의무복무 요건을 충족하나요?'})
    row['factors'] = [.8,1.2,.6,1.8,1]
    yield row

    # No normalized 80% total inferred for Korea's military assessment.
    row = candidate(base,'p28-505-6','weighted',
        '사이버국방학과 수능 640점 기준이에요. 수능 80% 적용 전이며 군 면접 등 기타 평가 20%는 제외해요.',
        [0,-1,-3,-6,-12,-15,-18,-21,-24],[0,0,0,0,-.2,-.4,-.6,-.8,-2],maximum=640,
        checks={'military':'소위 임관 자격과 수능 지정 응시영역을 모두 충족하나요?'})
    row['factors'] = [1,1.2,1,1,1]
    row['en_label']='영어 감점'
    yield row

    for key in ('565-3','564-8'):
        row = candidate(base,'p28-'+key,'snu',
            '시행계획 27~28쪽의 소속별 표를 확인하세요. 교과역량·실기는 별도예요. 체육교육과는 2단계 수능 80점, 나머지는 수능 60점이에요.',
            [0,-.5,-2,-4,-6,-8,-10,-12,-14],None,pct=True,
            variants=[('인문·사회·경영·농경제·인문사범·소비자아동',[1,1.2,.5,.3,1]),
                      ('자연·공학·농생대(농경제 제외)·과학 및 수학 사범·의약·수의·첨단',[1,1.2,.3,.5,1]),
                      ('학부대학·간호·식품영양·의류',[1,1.2,.4,.4,1]),
                      ('체육교육과 2단계',[1,1.2,.4,.4,1])],
            checks={'exam':'한국사를 포함한 지정 영역에 응시했나요?',
                    'basis':('시행계획의 농어촌 재학·거주·졸업 요건을 충족하나요?' if key=='565-3'
                             else '시행계획의 저소득 지원 자격을 충족하나요?')})
        row['en_label']='영어 감점'
        yield row

    # Ajou uses actual session-wide maxima, not scale maxima or cohort records.
    row = candidate(base,'p28-579-9','highest',
        '국방디지털융합학과 자연계열 수능 1,000점 기준이에요. 같은 시험의 공식 최고 표준점수가 필요해요. 소수점 여섯 자리 표시이며 최종 반올림은 모집요강을 확인하세요.',
        [100,98,96,84,60,40,20,10,0],[0,0,0,0,-5,-10,-20,-30,-40],maximum=1000,
        checks={'military':'시행계획의 임관·국적·보증보험·연령 등 국방IT 특별 요건을 충족하나요?'})
    row['factors'] = [200,400,50,250,1]
    yield row

    for key in range(1,8):
        rid = 'p28-dk-exam-'+str(key)
        item = base[rid]
        row = candidate(base,rid,'best' if key>=5 else 'weighted',
            '수능 1,000점과 한국사 가산점 기준이에요. 학생부 정성평가는 별도예요.'+
            (' 통합사회와 통합과학 중 높은 백분위를 반영해요.' if key>=5 else ''),
            item['english'],item['history'],pct=True,maximum=1005,
            checks={'exam':'모집단위 지정 수능 반영영역에 모두 응시했나요?'})
        w = item['weights']
        row['factors']=[w['ko']/10,w['math']/10,w.get('inq',w.get('inq1'))/10,w.get('inq2',0)/10,w['en']/10]
        yield row

    for rid in ('p28-knu-exam-1','p28-490-5'):
        common = rid=='p28-knu-exam-1'
        row = candidate(base,rid,'weighted',
            '일반학과 수능 900점에 한국사 가산점을 더해요. 교과 100점은 제외해요. 자율전공과 자율미래인재를 구분해 확인하세요.',
            [100,97,92,87,82,77,72,67,62],[10,10,10,10,9.8,9.6,9.4,9.2,9],maximum=910,
            variants=[('인문·관광',[1.5,1,2,1,1]),('자연(별도 지정 제외)',[1,1.5,1,2,1]),
                      ('자율전공·생태환경(관광 제외)·과학기술·자율미래인재',[1.25,1.25,1.5,1.5,1])] if common else None)
        if common:
            row['scope']='일반학과 수능(예체능 제외)'
        else:
            row['factors']=[1,1.5,1,2,1]
        yield row

    # Missing normalization or future tables cannot be reconstructed from weights.
    yield candidate(base,'p28-635-8','parts',
        '수시 이월 시 해양안보학전공의 영어·한국사 감점이에요. 국어·수학·사회·과학 표준점수의 120·90·45·45점 환산 세칙은 모집요강을 확인하세요.',
        [0,-2,-5,-8,-11,-14,-18,-22,-26],[0,0,0,-1,-1,-1,-2,-2,-2],full=False)
    for rid in sorted(base):
        if rid.startswith(('p28-626-','p28-627-')) and base[rid]['track']=='수능(수능67)':
            yield candidate(base,rid,'parts',
                '수능67의 한국사 가산만 표시해요. 등급별 환산점수는 추후 모집요강에서 발표해요. 서류 33%는 별도예요.',
                None,[10,10,10,10,9.6,9.2,8.8,8.4,8],full=False)
