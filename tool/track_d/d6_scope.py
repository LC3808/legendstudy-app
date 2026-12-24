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
    # Adiga IV-1 exact streams, excluding exceptions with two different weights.
    yield from {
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
    'p28-jj-relative':(None,'국어국문학과 영어영문학과 사학과 철학과 경제학과'),
    'p28-jj-fusion':(None,'국어국문학과 영어영문학과 사학과 철학과 경제학과'),
}


def paths(base,rules):
    # D5 lookups included special-case labels keyed by the original rule ID.
    # Carry them over only if campus, track, year, phase and scope still agree.
    old,_=mappings(base)
    routes,unused=mappings(rules)
    labels={}
    previous={}
    for i,r in rules.items():
        orig=base.get(r.get('supersedes')) if i not in base else None
        if i.startswith(('d6s-557-9-', 'd6s-558-3-')):
            orig=base['p28-'+i[4:-2]]
        if orig and all(orig[k]==r[k] for k in ('university_id','year','phase','track','campus')) and r['scope'].startswith(orig['scope']):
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
    return [list(a) for a in sorted(set(map(tuple,routes)),key=str)],labels
