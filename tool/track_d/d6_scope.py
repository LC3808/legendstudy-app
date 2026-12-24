"""Exact unit evidence only. Keep printed institution labels distinct from physical campuses."""
import json
from d5_scope import campus_names, mappings, clean, plans
from d5 import DATA


def sites(base):
    known={c['id'] for t in json.loads((DATA/'required.json').read_text()) for c in t.get('known_campuses',[])}
    return [s+[s[2] in known or
               any(r['university_id']==s[0] and r['university']=='경희대학교' and s[1] in ('서울','국제') for r in base.values())]
            for s in mappings(base)[1]]


def verified(r):
    rid=r.get('supersedes') if r['revision']=='d-20261224.6' else r['id']
    rid=rid or r['id']
    if rid in ('d6e-ewha-nursing','d6e-ewha-pharmacy','d6e-knu-mobile'):
        yield r['scope']
    if rid=='d6e-p28-ginue-low':
        yield '초등교육과'
    # Adiga 2027 recruit detail, positive seats only. No inferred Sogang quota.
    yield from {
        # sogang-na-A 29fee9e0dbfc7d27ff14f7aa4a483725806ec94708e986c600f02b258311f9bd
        # sogang-na-B 641629c563eb252843cddea8c2971d7b6ca7e2ec0b06f29e3fc7bc79bc1a7a7d
        # sogang-na-D 990827b0b91dc9826fa69db84041446cb43ed45a2f38b5d3943c2bfd8f6d4bbf
        # sogang-da-F 6a6b1da9b9e470e80db8ba1e3aaff6c48d4dca11d24d003d6cc242ba263ebe07
        'adiga-2027-120-general': (
            '경영학부(경영학전공)','경제학과','글로벌한국학부','사회과학부',
            '영문학부','유럽문화학과','인문학부','중국문화학과',
            '지식융합미디어학부','물리학과','생명과학과','수학과',
            '화학과','기계공학과','반도체공학과','인공지능학과',
            '전자공학과','컴퓨터공학과','화공생명공학과','AI기반자유전공학부',
            'SCIENCE기반자유전공학부','인문학기반자유전공학부',
        ),
        # inha-A e53ca5c17187267a63af5046b980ce1031db685e6929ed3f5608081e3b23faa3
        'adiga-2027-169-regional-hum': (
            '경영학과','경제학과','교육학과','국어교육과',
            '국제통상학과','문화콘텐츠문화경영학과','미디어커뮤니케이션학과','사학과',
            '사회교육과','사회복지학과','소비자학과','아동심리학과',
            '아태물류학부','영미유럽인문융합학부','영어교육과','일본언어문화학과',
            '정치외교학과','중국학과','철학과','파이낸스경영학과',
            '한국어문학과','행정학과',
        ),
        # inha-B d81f251eca10bdf0eae1bab30b6b44c6f724254174fc5b49624012a058a9eedd
        # inha-D 938b28a9da0e5fa39f3997a2d20802bae00e1ed4367223eec5ac4e965a6aeac0
        'adiga-2027-169-regional-nat': (
            '물리학과','생명과학과','수학과','수학교육과',
            '식품영양학과','첨단바이오의약학과','통계학과','해양과학과',
            '화학과','건축학부','고분자공학과','공간정보공학과',
            '기계공학과','데이터사이언스학과','반도체시스템공학과','사회인프라공학과',
            '산업경영공학과','생명공학과','스마트모빌리티공학과','신소재공학과',
            '에너지자원공학과','인공지능공학과','전기전자공학부','조선해양공학과',
            '컴퓨터공학과','항공우주공학과','화공에너지공학부(이차전지공학전공)','화공에너지공학부(화학공학전공)',
            '환경공학과',
        ),
    }.get(rid,())
    # Adiga IV-1 exact streams, excluding exceptions with two different weights.
    yield from {
        # UOS 2027 final guides, regular natural-science group (Na) and
        # early regional recommendation. Only positive seats in the respective column.
        'adiga-2027-40-nat':'전자전기컴퓨터공학부 화학공학과 기계정보공학과 신소재공학과 토목공학과 수학과 통계학과 물리학과 생명과학과 환경원예학과 융합응용화학과 건축학부(건축공학전공) 건축학부(건축학전공) 도시공학과 교통공학과 조경학과 환경공학부',
        'x27-40-school':'도시사회학과 자유전공학부(인문) 전자전기컴퓨터공학부',
        # KNU 2027 final regular guide 20260901175338_58.pdf p.5, without rollover-only rows.
        'adiga-2027-5-general':'국어국문학과 중어중문학과 영어영문학과 고고인류학과 사학과 일어일문학과 철학과 한문학과 불어불문학과 노어노문학과 독어독문학과 정치외교학과 심리학과 사회학과 사회복지학부 지리학과 미디어커뮤니케이션학과 문헌정보학과',
        # PNU revised 2027 regular guide file 4436 PDF p.11, 42 regular seats.
        'adiga-2027-14-art':'음악학과(성악전공) 음악학과(작곡전공) 조형학과(도예전공) 조형학과(가구목조형전공) 조형학과(섬유금속전공) 디자인학과(시각디자인전공) 디자인학과(애니메이션전공)',
        # Inha IV-1 specifically assigns the English scale for each free major.
        # Other fused tracks have two separate weightings. Never reuse this in early admission.
        'adiga-2027-169-hum':'자유전공융합학부(인문)',
        'adiga-2027-169-nat':'자유전공융합학부(자연)',
        'adiga-2027-40-hum1':'경제학부 사회복지학과 세무학과 경영학부 도시행정학과 자유전공학부(인문)',
        'adiga-2027-40-hum2':'행정학과 국제관계학과 영어영문학과 국어국문학과 국사학과 철학과 중국어문화학과 도시사회학과',
        'adiga-2027-163-hum':'통합선발(인문) 의예과(인문) 뇌·인지과학부(인문) 인공지능데이터사이언스학부(인문)',
        'adiga-2027-163-nat':'통합선발(자연) 의예과(자연) 약학전공(자연) 뇌·인지과학부(자연) 지능형반도체공학전공(자연) 인공지능데이터사이언스학부(자연)',
        'adiga-2027-163-art':'체육과학부',
        # Soongsil 2027 regular guide PDF p.11, positive places only.
        'guide-2027-ssu-hum':'국어국문학과 영어영문학과 독어독문학과 불어불문학과 중어중문학과 일어일문학과 사학과 법학과 국제법무학과 사회복지학부 행정학부 정치외교학과 정보사회학과 언론홍보학과 평생교육학과',
        'guide-2027-ssu-rest':'경제학과 글로벌통상학과 금융경제학과 국제무역학과 경영학부 회계학과 벤처중소기업학과 금융학부 수학과 물리학과 화학과 정보통계·보험수리학과 의생명시스템학부 화학공학과 신소재공학과 전기공학부 기계공학부',
    }.get(rid,'').split()
    if rid.startswith('d3region-jbsu-') and r['scope'] in ('치의예과','의예과','간호학과','약학과','수의예과'):
        # Preserved 2027 draft. A name match never creates a physical campus.
        yield r['scope']
    if r['university']=='전북대학교' and r['year']==2028:
        for name in ('융합자율전공학부1(전주캠퍼스)','융합자율전공학부2(특성화캠퍼스)','수학과학교육계열'):
            if name in r['scope']:
                yield name
    # 2027 final guides, PDF page numbers. Both named tracks have seats.
    if rid.startswith('d4region-x27-cn-'):  # CNU 14–16, regional general (not low income)
        yield from dict(human=['국어국문학과','영어영문학과','사학과'],
            engineering=['환경공학과','기계공학부','항공우주공학과','전자공학과'],
            med=['의예과'],nurse=['간호학과'],pharm=['약학과'],vet=['수의예과'])[rid.split('-')[-2]]
    if rid.startswith('x27-knu2-'):  # KNU 16,18,20
        yield from dict(human=['영어영문학과','심리학과','사회학과','수학과','통계학과'],
            it=['전기공학과','인공지능시스템학과','컴퓨터학부(심화컴퓨팅전공)'],
            science=['기계공학부','신소재공학부','토목공학과','환경공학과']).get(rid.split('-')[-1],[])
    if rid.startswith('x27-ewha-') or rid=='adiga-2027-163-recommended':  # Ewha 6
        if not rid.endswith('-nat'):
            yield from ('국어국문학과','중어중문학과','정치외교학과','행정학과','경제학과','경영학부')
        if not rid.endswith('-hum'):
            yield from ('수학과','통계학과','생명과학과','식품공학과','건축학과','환경공학과')
    if rid.startswith('d4region-x27-cb-'):
        # CBNU 2027, pp.6–7. Both tracks have seats in these rows.
        if '-engineering-' in rid:
            yield '기계공학부'
        if '-human-' in rid:
            yield from ('국어국문학과','경제학과','경영학부')
    if rid.startswith('d3region-jj-'):
        # Jeju 2027 pp.7–8. Never extend to other colleges in the same stream.
        if rid.endswith('-engineering'):
            yield from ('해양생명과학과','지구해양과학과')
        if rid.endswith('-human'):
            yield from ('국어국문학과','경제학과')
        if rid.endswith('-teacher'):
            yield '국어교육과'
    if rid=='x27-knue2-regional':
        yield from ('유아교육과','초등교육과','국어교육과','영어교육과','윤리교육과','지리교육과','역사교육과','가정교육과')
    if rid.startswith('x27-knu2-') and rid.endswith('-business'):
        yield '행정학부'
        yield '자율전공학부'
    if rid in ('d3region-km-ga-a','d3region-km-na-a','x27-78-hum','adiga-2027-78-recommended'):
        if rid!='d3region-km-na-a':
            yield '자유전공(A)'
        if rid!='d3region-km-ga-a':
            yield '미래융합전공(A)'
    if rid=='x27-78-nat':
        yield from ('자유전공(B)','미래융합전공(B)')
    if rid=='d5special-guide-2027-19-regional':  # SNU guide pp.9,19
        yield from ('정치외교학부','경제학부','인류학과','사회복지학과')
    if rid=='d5special-guide-2027-19-general':
        yield from ('정치외교학부','경제학부','역사학부','사회학과','심리학과','지리학과','수리과학부','통계학과','화학부','생명과학부')
    if rid=='d3region-km-da-a':  # Kookmin pp.6–7, regular third group only
        yield from ('사회학과','동아시아국제학부','법학부')
    if rid=='d3region-km-da-b':
        yield from ('경영정보학부(자연)','AI빅데이터융합경영학과(자연)','산림기후환경학과','식품영양학과')


# Explicit plan labels. Require a positive seat count, one UUID and the
# original official campus label. A missing key is never a fuzzy match.
SCOPES={
    'd5special-p28-cb-exam-1':('수능(일반전형)','사회학과 심리학과 행정학과 정치외교학과 경제학과'),
    'd5special-p28-cb-exam-2':('수능(일반전형)','기계공학부 화학공학과 신소재공학과 건축공학과 환경공학과'),
    'd5special-p28-jj-exam-1':('수능(일반학생전형)','영어영문학과 사학과 철학과 경제학과'),
    'd5special-p28-jj-exam-2':('수능(일반학생전형)','수학과 물리학과 전기공학과'),
    'd5special-p28-jj-exam-3':('수능(일반학생전형)','생물교육전공 물리교육전공 의예과 수의예과 약학과'),
    'p28-knu-exam-1':('수능(일반학생)','국어국문학과 사학과 철학과 영어영문학과'),
    'p28-knu-sch':('수능(일반학생)','국어국문학과 사학과 철학과 영어영문학과'),
    'p28-ssu-exam-1':('수능(일반전형)','국어국문학과 사학과 영어영문학과'),
    'p28-ssu-exam-2':('수능(일반전형)','경제학과 경영학부 수학과 물리학과 화학과 기계공학부 컴퓨터학부'),
    'p28-656-10':(None,'AI패션학부[야] 크리에이티브인문학부[야] 미래융합사회과학대학[야]'),
    'p28-gc-ach':(None,'유아교육학과 간호학과 치위생학과 물리치료학과 방사선학과 자유전공학부(자유전공)'),
    'd5region-p28-617-3-5':(None,'국어국문학과 영어영문학과 사학과 철학과 경제학과'),
}


# Historical cohorts with exact unit labels, without a current campus UUID.
HISTORICAL={
    'd5-ref-71b7c5ddcd92e39a',
    'd5-ref-b60a08e1449730f1',
    'd5-ref-df39f91fd0e6ec91',
    'd5-ref-8ba4ec857588bdf2',
    'd5-ref-d3b6ee7eb82d068f',
    'd5-ref-8679e1cc0eae5407',
    'd5-ref-8c40f168911971bb',
    'd3-ref-68707ff76249835b',
    'd3-ref-1b2f34f75bfc45e0',
    'd3-ref-a327c513b70f7be7',
}


def historical_paths(rules):
    from collections import defaultdict
    cohorts=defaultdict(list)
    for rid in sorted(HISTORICAL):
        r=rules[rid]
        assert r['mode']=='indicator' and r['year'] in (2025,2026)
        for b in r['benchmarks']:
            assert b['university_id']==r['university_id'] and b['revision']==r['revision']
            name=b['name']
            key=(r['university_id'],r['year'],r['phase'],r['track'],clean(name))
            cohorts[key].append((rid,name))
    for key,items in cohorts.items():
        if len(items)==1 and key[-1]:
            rid,name=items[0]
            yield [rid,key[-1],None,None,None,name,None]


def paths(base,rules):
    # D5 lookups included special-case labels keyed by the original rule ID.
    # Carry them over only if campus, track, year, phase and scope still agree.
    old,_=mappings(base)
    routes,unused=mappings(rules)
    routes.extend(historical_paths(rules))
    labels={}
    previous={}
    for i,r in rules.items():
        orig=base.get(r.get('supersedes')) if i not in base else None
        if i.startswith('d6p-p28-'):
            orig=base[i[4:].removesuffix('-pe').removesuffix('-sports').removesuffix('-graduate')]
        if i.startswith(('d6s-557-9-', 'd6s-558-3-')):
            orig=base['p28-'+i[4:-2]]
        if orig and all(orig[k]==r[k] for k in ('university_id','year','phase','track','campus')) and (r['scope'].startswith(orig['scope']) or i.startswith(('d6p-p28-526-3','d6p-p28-526-6'))):
            previous.setdefault(orig['id'],[]).append(i)
        ns=campus_names(orig or r)
        if ns:labels[i]='·'.join(ns)
        scope_id=r.get('supersedes') if r.get('supersedes') in SCOPES else i
        if scope_id in SCOPES:
            track,units=SCOPES[scope_id]
            assert r['year']==2028
            for unit in units.split():
                key=r['university_id'],r['phase'],clean(track or r['track']),clean(unit)
                rows={a for a in plans().get(key,()) if a[0]==r['campus']}
                if len({a[1] for a in rows})==1:
                    for _,mid,tid,t,name,h in rows:
                        routes.append([i,clean(name),mid,tid,t,name,h])
        for title in verified(r):
            routes.append([i,clean(title),None,None,None,title,None])
    for row in old:
        for key in previous.get(row[0],[]):
            routes.append([key]+row[1:])
    def applies(row):
        if row[0].startswith('d6p-p28-526-3'):
            return (clean(row[5])==clean('체육교육과'))==row[0].endswith('-pe')
        if not row[0].startswith('d6p-p28-526-6'):
            return True
        sport=clean(row[5]) in {clean('스포츠경영학과'),clean('국제스포츠학부운동처방재활전공')}
        return sport==row[0].endswith('-sports')
    return [list(a) for a in sorted(set(map(tuple,routes)),key=str) if applies(a)],labels
