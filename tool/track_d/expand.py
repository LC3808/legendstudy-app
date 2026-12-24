"""Build a separate, append-only delta. The original four files stay pinned."""
from pathlib import Path
import json
import os
from collections import defaultdict,Counter
from build import ROOT,digest
from rules import rules, field, KHU
from audit import PREVIOUS, rows

SRC=Path('supabase/candidates/app96_d2')
DATA=Path('data/track_d')
REV='d-20261224.2'
OUT=ROOT/'TrackD_20261224/app96_d2'
BEFORE=OUT.parent/'app96_d'


def references():
    # KHU 2026 guide pp.28–30,104–107: the only 700 point component is
    # the quantitative school transcript. Never add the 300 review points.
    meta=json.loads(Path('data/track_c/official26_khu.json').read_text())
    path=PREVIOUS.parent/'official26/rows.json'
    assert digest(path)==meta['rows_sha256'] and digest(path.parent/'khu.pdf')==meta['source']['sha256']
    raw=json.loads(path.read_text())
    source=meta['source']
    groups=defaultdict(list)
    for unit in rows('projection.sql'):
        if unit['year']!=2026 or unit['university_id']!=KHU:
            continue
        for route in unit['dto']['routes']:
            assert route['unit']==unit['name'] and route['campus']==unit['campus']
            assert route['admission_year']==2026 and route['university_id']==KHU
            early=route['phase']=='수시'
            if early:
                assert route['track']=='학생부교과(지역균형전형)'
                if unit['name'] in ('산업디자인학과','시각디자인학과','환경조경디자인학과','의류디자인학과','디지털콘텐츠학과','도예학과'):
                    continue
                humanities='국어국문학과 영어영문학과 응용영어통번역학과 사학과 철학과 프랑스어학과 스페인어학과 러시아어학과 중국어학과 일본어학과 한국어학과 정치외교학과 행정학과 사회학과 경제학과 무역학과 미디어학과 국제학과 아동가족학과 주거환경학과 의상학과'.split()
                group='human' if unit['name'] in humanities else ('med' if unit['name']=='약학과' else 'science')
                rid='khu-2026-'+group
                keys={'환산점수50%컷':('score','50% 컷','점'),'환산점수70%컷':('score','70% 컷','점')}
                population='최종등록자'
            else:
                rid='khu-2026-indicators'
                keys={'영어등급평균':('english','영어 등급 평균','등급'),
                      '국어백분위평균':('ko','국어 백분위 평균','백분위'),
                      '수학백분위평균':('math','수학 백분위 평균','백분위')}
                population='최종등록자 상위80%'
            match,=[x for x in raw if x['phase']==route['phase'] and x['unit']==unit['name'] and
                    x['track'].replace('[','(').replace(']',')')==route['track']]
            assert match['revision']==source['sha256']
            metrics={m['metric']:m for m in match['metrics'] if m['status']=='reported'}
            if early:
                assert float(metrics['환산만점']['value'])==700
            entries=[]
            for name,(key,label,kind) in keys.items():
                if name not in metrics: continue
                m=metrics[name]
                assert m['population']==population
                entries.append(dict(key=key,label=label,value=float(m['value']),unit=kind))
            assert entries
            basis=f"2026 {unit['campus']} {unit['name']} · {route['track']} · {population}"
            groups[rid].append(dict(basis=basis,unit_id=unit['id'],route_id=route['id'],university_id=KHU,
                name=f"{unit['name']} ({unit['campus']}·{route['track']})",metrics=entries,revision=REV,
                source=source['url'],sha256=source['sha256'],page=m['pdf_page']))
    return groups


def expanded():
    before={r['id']:r for r in rules()}
    refs=references()
    src=json.loads(Path('data/track_c/official26_khu.json').read_text())['source']
    indicator=dict(id='khu-2026-indicators',year=2026,phase='정시',track='수능위주 · 지표별 입결 비교',
        scope='영어 등급 · 국어 및 수학 백분위',university='경희대학교',campus='서울·국제',
        mode='indicator',stage='statistics',university_id=KHU,school=False,complete=False,checks={},
        source=dict(url=src['url'],sha256=src['sha256'],title=src['source_title'],pages=[26,27,28,29]),
        note='2025년 시행 수능을 선택하고 발표된 모집단위에서 최종등록자 상위 80% 평균과 비교하세요. 등급은 작을수록, 백분위는 클수록 높아요.',
        fields=[field('english','영어 등급'),field('ko','국어 백분위',0,100),field('math','수학 백분위',0,100)])
    merged={}
    for key,entries in refs.items():
        r=dict(before.get(key,indicator),revision=REV)
        r['benchmarks']=sorted(entries,key=lambda x:x['name'])
        r['fields']=r['fields']+[field('department','2026학년도 입결 비교 모집단위 (선택)',options=[x['name'] for x in r['benchmarks']])]
        merged[key]=r
    for filename in ('expand27','expand28','special'):
        p=DATA/(filename+'.json')
        if not p.exists():continue
        for r in json.loads(p.read_text()):
            assert r['id'] not in merged and r['id'] not in before,r['id']
            r.update(revision=REV)
            r.setdefault('checks',{})
            r.setdefault('school',False)
            r.setdefault('complete',False)
            r.setdefault('fields',[])
            assert len({f['key'] for f in r['fields']})==len(r['fields'])
            assert len(r['source']['sha256'])==64
            merged[r['id']]=r
    return merged


def engine():
    old=Path('supabase/candidates/app96_d/02_install.sql.in').read_text()
    def definition(name):
        start=old.index('create function app96_private.'+name+'(')
        return old[start:old.index('end $$;',start)+7]+'\n'
    result=definition('d_result').replace('app96_private.d_result','app96_private.d2_result')
    result=result.replace("val<>trunc(val)","mod(val-(f->>'min')::numeric,coalesce((f->>'step')::numeric,1))<>0")
    result=result.replace("jsonb_build_object(k,val::int)","jsonb_build_object(k,trim_scale(val))")
    result=result[:result.index(' outp:=case')]+' outp:=app96_private.d2_points(r,v,lookup);\n'+result[result.index(' pts:='):]
    score=definition('score_d').replace('app96_private.score_d','app96_private.d2_score')
    score=score.replace('app96_private.admission_d','app96_private.d2_rules').replace('app96_private.d_result','app96_private.d2_result')
    score=score.replace("rule-'reference' order by","rule-'reference'-'benchmarks' order by").replace("r-'reference','actual'","r-'reference'-'benchmarks','actual'")
    score=score.replace("k in ('service','late','absences')","r->>'mode' in ('indicator','information') or (k not in ('ko','math','inq1','inq2','english','history') and left(k,2)<>'g_')")
    score=score.replace("rule-'reference'-'benchmarks'",'app96_private.d2_public_rule(rule)').replace("r-'reference'-'benchmarks'",'app96_private.d2_public_rule(r)')
    score=score.replace("array['exam_year','exam_kind']","array['exam_year','exam_kind','department']")
    score=score.replace('app96_private.d_exam(r,alt,lookup)','app96_private.d2_points(r,alt,lookup)')
    score=score.replace("app96_private.d_school(r,v||jsonb_build_object('courses',alt))","app96_private.d2_points(r,v||jsonb_build_object('courses',alt),lookup)")
    score=score.replace("return res||jsonb_build_object('actual',a,", """return res||jsonb_build_object('benchmarks',app96_private.d2_benchmarks(r,v,a,p_request->>'unit_id'),'actual',a,""")
    funcs="""create function app96_private.d2_public_rule(r jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select jsonb_object_agg(key,value) from jsonb_each(r) where key in
 ('id','university','university_id','campus','year','phase','stage','scope','track','mode','fields','note','source',
  'school','scale','revision','all_subjects','achievement_only','formula','inactive','complete','minimum_source')
$$;
"""
    points=''
    minimum=''
    for filename,mode in [('expand27','x27'),('expand28','x28'),('special','special')]:
        p=SRC/(filename+'.sql')
        if not p.exists():continue
        text=p.read_text()
        funcs+=text+'\n'
        if 'app96_private.'+mode+'(' in text:
            points+=f" when r->>'mode' like '{mode}%' then app96_private.{mode}(r,v)\n"
        if 'app96_private.'+mode+'_minimum(' in text:
            pred="r->>'id' like 'sp-%'" if mode=='special' else f"r->>'mode' like '{mode}%'"
            minimum+=f" when {pred} then app96_private.{mode}_minimum(r,v)\n"
    funcs+=definition('d_check').replace('app96_private.d_check','app96_private.d2_check').replace(
        "r->>'mode'='minimum'", "(r->>'mode'='minimum' and r->>'id' not like 'x27-%')").replace(
        "where r->>'mode'<>'minimum'", "where r->>'mode'<>'minimum' or r->>'id' like 'x27-%'").replace(
        "elsif r->>'scale'='9' then", "elsif r->>'scale'='9' and exists(select from jsonb_array_elements(r->'fields') f where f->>'key'='semester') then")
    result=result.replace('app96_private.d_check(', 'app96_private.d2_check(')
    funcs+=definition('d_minimum').replace('app96_private.d_minimum','app96_private.d2_combinations').replace(
        "when g->>'inquiry'='floor'", "when g->>'inquiry'='round' then round((a+b)/2) when g->>'inquiry'='floor'")
    funcs=funcs.replace("when a is null or b is null then null", "when r->>'id' like 'x27-%' and g->>'inquiry'='best' then least(a,b) when a is null or b is null then null")
    return funcs+"""create function app96_private.d2_points(r jsonb,v jsonb,lookup jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select case """+points+"""
 when r->>'mode' in ('indicator','information') then jsonb_build_object('parts','{}'::jsonb,'score',null,'missing','[]'::jsonb)
 when (r->>'school')::boolean then app96_private.d_school(r,v)
 else app96_private.d_exam(r,v,lookup) end
$$;
create function app96_private.d2_minimum(r jsonb,v jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select case """+minimum+"""
 else app96_private.d2_combinations(r,v) end
$$;
"""+(result+score).replace('app96_private.d_minimum(','app96_private.d2_minimum(')


def build(dest):
    os.umask(0o077)
    assert digest(BEFORE/'SHA256SUMS')=='9c9377d217a7b0e56ad8e71205f59e176e582238b7abc4a15cacd1825f6d7b41'
    assert digest(BEFORE/'02_install.sql')=='33a7f382faa69835bc7de2cc08b4ba32a575abf1dc5494c75ef78b6c0f41c9c1'
    dest.mkdir(parents=True,exist_ok=True,mode=0o700)
    additions=expanded()
    data=json.dumps(list(additions.values()),ensure_ascii=False,sort_keys=True,separators=(',',':'),allow_nan=False)
    assert '$extra$' not in data
    pre=(SRC/'01_preflight.sql').read_text()
    post=(SRC/'03_postflight.sql').read_text().replace('@COUNT@',str(len(additions)))
    sql='begin;\n'+pre+"""
create table app96_private.d2_added(id text primary key, rule jsonb not null);
alter table app96_private.d2_added enable row level security;
revoke all on app96_private.d2_added from public,anon,authenticated;
insert into app96_private.d2_added select x->>'id',x from jsonb_array_elements($extra$"""+data+"""$extra$) x;
create view app96_private.d2_rules as
 select d.* from app96_private.admission_d d where not exists(select from app96_private.d2_added a where a.id=d.id)
 union all select id,rule,null::jsonb from app96_private.d2_added;
revoke all on app96_private.d2_rules from public,anon,authenticated;
"""+(SRC/'catalog.sql').read_text()+engine()+(SRC/'follow.sql').read_text()+post+'commit;\n'
    files={'01_preflight.sql':pre,'02_install.sql':sql,'03_postflight.sql':post,
           '04_withdraw.sql':(SRC/'04_withdraw.sql').read_text()}
    for name,content in files.items():
        (dest/name).write_text(content)
    m=dest/'SHA256SUMS'
    m.write_text(''.join(f'{digest(dest/name)}  {name}\n' for name in files))
    print(len(additions),digest(m))


if __name__=='__main__':
    build(OUT)
