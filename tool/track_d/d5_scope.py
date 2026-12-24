"""Join published recruitment scopes, not similar departments or guessed addresses."""
import json
import re
import subprocess
import sys
from collections import defaultdict
from functools import lru_cache
from pathlib import Path

from audit import rows
from rules import field

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'track_c'))
from catalog_seed import identity

GANGNEUNG = dict(title='강원대학교 강릉 2028학년도 대학입학전형 시행계획',
    url='https://admission.kangwon.ac.kr/admission/cmmn/download.do?dn=temp_1779943330342100.tmp&path=/DATA/gwnu/1606',
    sha256='1e8f3973d8e4ac3968cb5f869ed7c662733f689ddf691d8045627d5947237268',
    pages=[23,24,25,29,34,36], published='2026-04-30', revised=None, section='치의예과 다군 수능 및 이월')


def dentistry(base):
    for n in (8,9):
        r = base['p28-476-'+str(n)]
        yield dict(r, id='d5gn-'+str(n), supersedes=r['id'], revision='d-20261224.5',
            mode='d5gn', formula='gn_dental', source=GANGNEUNG, minimum_source=r['source'],
            fields=[field('ko','국어 백분위',0,100), field('math','수학 백분위',0,100),
                    field('english','영어 등급'),field('inq2','통합과학 백분위',0,100)] +
                   [f for f in r['fields'] if f['key']!='g_en'],
            complete=True, maximum=1000, total=1000, precision=1,
            weights=dict(ko=20, math=35, en=20, inq2=25), english=[100,96,92,88,80,72,64,56,0],
            note='강릉 치의예과 다군 · 수시 이월 인원과 지원 자격을 확인하세요. 수학·과학 가산점은 없어요. 최저 확인에는 등급이 필요해요.')


def clean(text):
    return ''.join(text.split())


def published_units(r):
    # Commas delimit complete official names. No substring / fuzzy matching.
    s = re.sub(r' · (?:2028 졸업 예정 |2027 이전 졸업 )?[59]등급제$|\([59]등급제\)$', '', r['scope']).removesuffix(' 중 해당 전형 모집단위')
    if r['id'].startswith('x27-cnue-') and s in ('초등교육','초등교육 수시 이월 시'):
        yield '초등교육학과'  # 2027 guide p.18, sole department
        return
    if r['id'].startswith('x27-pnu-') and '제외' not in s:
        for name in ('데이터사이언스학부','첨단융합학부','응용생명융합학부','약학부','치의예과',
                     '기계공학부','환경공학과','재료공학부','전기전자공학부','항공우주공학과',
                     '한문학과','무역학부','경제학부','관광컨벤션학과','공공정책학부'):
            if name in s.split('·'):
                yield name
    # CBNU plan pp.7,12 and TU Korea pp.4-6,14. Intersect with positive
    # places for this exact track. Neither inferred region nor college aliases.
    if r['id'].startswith('d4region-p28-cb-') or r['id']=='p28-648-3':
        selections={
            '인문계열 사범대학':'국어교육과 영어교육과 역사교육과 지리교육과 사회교육과 윤리교육과',
            '인문계열 사범대학 제외':'국어국문학과 영어영문학과 사학과 철학과 경영학부 경제학과 농업경제학과',
            '자연과학대학·공과대학·전자정보대학':'수학과 화학과 물리학과 전자공학과 컴퓨터공학과 기계공학부',
            '자연계열 사범대학':'물리교육과 수학교육과 화학교육과 생물교육과 지구과학교육과',
            '자연계열 농업생명환경대학·생활과학대학·자연과학자율전공계열':'식물자원학과 자연과학자율전공계열',
            '공학계열·경영학부 공시 모집단위 194명':'게임공학과 인공지능학과 기계공학과 신소재공학과 생명화학공학과',
        }
        if s in selections:
            for name in selections[s].split():
                if (r['university_id'],r['phase'],clean(r['track']),name) in plans():
                    yield name
            return
    if '제외' in s or '일부' in s or '해당자' in s:
        return
    for group in s.split(' / '):
        for item in group.split(':')[-1].split(','):
            item = re.sub(r'^(?:[가나다]군 |교육대학 )| 수시 이월 시$| 1단계\(.*\)$','',item.strip())
            for name in (item.split('·') if all(x.endswith(('학부','학과','예과')) for x in item.split('·')) else [item]):
                if ('·' in name or name.endswith('대학')) and ':' not in s:
                    continue
                if re.fullmatch(r'[가-힣A-Za-z0-9･·&-]+(?:과|학부|전공|대학|학군|학과군)(?:\([^()]+\))?',name):
                    yield name


def campus_names(r):
    label = r['campus']
    if r['university']=='강원대학교' and label=='제3캠퍼스' and r['year']==2028 and r['scope'].split(' · ')[0].endswith('치의예과'):
        return ['강릉']
    if r['university']=='강원대학교' and label=='본교' and r['source']['sha256']=='61c542430f68670397b52474fd08dc9413a044d5c2f5d7eead72cdfb56106d9b':
        return ['춘천']
    if r['year']==2028:
        # Official 2028 plans, not region names. Page references are PDF indices.
        if r.get('supersedes') in ('p28-479-10','p28-479-11'):
            return ['수원' if r['supersedes']=='p28-479-10' else '서울']
        if r['id'] in ('p28-557-9','p28-558-3'):
            return ['천안']  # Sangmyung, Cheonan plan pp.1,11-12.
        if r['id'] in ('p28-660-6','p28-661-3','p28-661-4','p28-661-5'):
            return ['서울']  # Hongik pp.7-8.
        if r['id'] in ('p28-661-6','p28-661-7'):
            return ['세종']  # Hongik p.35.
    if label=='삼척(도계)':
        return ['도계']
    if label in ('본교','제2캠퍼스','제3캠퍼스') or r['stage'] in ('draft','faq') or r['mode']=='indicator':
        return []
    return label.split('·')


@lru_cache(None)
def plans():
    source = subprocess.check_output(['git','show','eb62cf6c:data/internal_admissions/institutional_quotas_2028.json'])
    records=defaultdict(set)
    for row in json.loads(source)['records']:
        if row['value']=='0':
            continue
        uid = row['university_id']
        label = clean(row['campus_as_published'])
        unit = identity(uid,2028,None,' '.join(row['region_as_published'].split()),label,row['unit'])
        records[uid,row['phase'][:2],clean(row['track']),clean(row['unit'])].add(
            (label,unit,row['id'],row['track'],row['unit'],row['source_sha256']))
    for item in rows('data.sql'):
        if item['kind']!='plan':
            continue
        p = item['payload']
        u,_,label,phase,_,_,track=p['group']
        if p['places']>0:
            records[u,phase[:2],clean(track),clean(p['unit'])].add(
                (clean(label),p['unit_id'],p['track_id'],track,p['unit'],p['revision']))
    return records


def mappings(merged):
    required={t['id'] for t in json.loads((Path(__file__).resolve().parents[2]/'data/track_d/required.json').read_text())}
    routes, sites = [], {}
    for rid,r in sorted(merged.items()):
        uid=r['university_id']
        if r['university_id'] not in required or r['mode']=='indicator' or r.get('inactive') or r['stage'] in ('faq','draft'):
            continue
        names=campus_names(r)
        for name in names:
            sites[uid,name]=identity(uid,name)
        for unit in sorted(set(published_units(r))):
            matches=plans().get((uid,r['phase'],clean(r['track']),clean(unit)),set()) if r['year']==2028 else set()
            if len({x[1] for x in matches})>1:
                matches=set()
            # Institutional labels are not campus aliases. Require agreement whenever both are labels.
            matches={m for m in matches if names or m[0]==r['campus']}
            if len(names)>1:
                continue
            for _,mid,tid,track,official,sha in sorted(matches) or [(None,None,None,None,unit,None)]:
                routes.append([rid,clean(official),mid,tid,track,official,sha])
    return routes,[[uid,label,id] for (uid,label),id in sorted(sites.items())]
