"""Test against scoring DDL exported using schema.sql. No production writes."""
import csv
import os
import subprocess
import tempfile
from pathlib import Path
from render import render
from verify import ROOT, build

def setup(file):
    with open(file) as f:
        ddl=list(csv.DictReader(f))
    tables={'answer_key_versions','exam_questions','grade_cutoff_versions','mock_grade_policies','exam_subjects'}
    funcs=['scoring_text','scoring_source_url','scoring_cutoffs_valid','scoring_typed_question_valid',
           'scoring_key_questions','scoring_question_guard','scoring_publication_guard','scoring_mcq5',
           'scoring_mixed_v2','scoring_mixed_v3_decimal','scoring_dispatch','guard_mock_grade_policy']
    yield """create table content_items(id uuid primary key,is_active boolean,content_type text,merged_into_content_item_id uuid,title text);
    create table exams(content_item_id uuid primary key,year int,grade_level int,exam_month int,exam_type text,exam_date date,curriculum_version text,academic_year int);
    create table subjects(id uuid,name text,is_active bool,taxonomy_version text,code text,category text);"""
    manual=ROOT.parents[1]/'supabase/candidates/app93_manual_scores'
    fixture=(manual/'isolated_test.sql').read_text()
    yield fixture[:fixture.index('create table public.content_items')]
    yield fixture[fixture.index('create table public.mock_grade_feature_control'):fixture.index('create table public.mock_grade_policies')]
    yield from (r['def'] for r in ddl if r['typ']=='table' and r['name'] in tables)
    for name in funcs:
        yield next(r['def'] for r in ddl if r['typ']=='func' and r['name']==name)
    yield from (r['def'] for r in ddl if r['typ']=='constraint' and r['name'] in tables)
    yield from (r['def'] for r in ddl if r['typ']=='trigger' and (r['name'].startswith('scoring_') or r['name']=='mock_grade_policy_guard'))
    yield 'create role service_role;'
    yield (ROOT/'legacy_fixture.sql').read_text()
    yield 'create view mock_exam_scoring_availability_v3 with (security_invoker=true) as '+next(r['def'] for r in ddl if r['typ']=='view' and r['name'].endswith('_v3'))
    yield """create temp table registry(y int,ay text,g int,m int,t text,d text,eid uuid,sid uuid,label text,grades int,keys int,current_keys int);
copy registry from stdin csv header;
""" + ''.join(line for line in (ROOT/'registry.csv').read_text().splitlines(True) if line.startswith('year,') or '2015'<=line[:4]<='2020') + """\\.
insert into content_items select distinct eid,true,'exam' from registry;
update content_items set title='fixture';
insert into exams select distinct eid,y,g,m,t,null::date,null,nullif(ay,'NULL')::int from registry;
insert into subjects values(gen_random_uuid(),'수학',true,'v1','math','공통');
insert into exam_subjects(id,content_item_id,is_active,raw_subject_label,source_subject_key) select sid,eid,true,label,sid::text from registry;"""

    yield (manual/'install.sql').read_text()
    yield (manual/'csat_forms.sql').read_text()
    yield "insert into mock_grade_feature_control values(true,true);"

def run(file):
    pg=Path(os.environ.get('PGBIN','/opt/homebrew/opt/postgresql@17/bin'))
    with tempfile.TemporaryDirectory() as temp:
        data=Path(temp)/'data'
        subprocess.run([pg/'initdb','-D',data,'-A','trust','--no-locale','-E','UTF8'],check=True,stdout=subprocess.DEVNULL)
        ctl=[pg/'pg_ctl','-D',data,'-w']
        subprocess.run(ctl+['-l',temp+'/log','-o',f"-k {temp} -p 55485 -c listen_addresses=''","start"],check=True)
        def sql(text,fail=None):
            r=subprocess.run([pg/'psql','-X','-h',temp,'-p','55485','-d','postgres','-v','ON_ERROR_STOP=1','-qAt'],input=text,text=True,capture_output=True)
            if fail:
                assert r.returncode and fail in r.stderr,r.stderr[:500]
            elif r.returncode:
                raise RuntimeError(r.stderr[:700])
            return r.stdout.strip()
        try:
            sql('\n'.join(setup(file)))
            sql((ROOT/'legacy_rows.sql').read_text())
            sql(render('catalog'))
            print(sql((ROOT/'catalog_check.sql').read_text()))
            count="select count(*) from mock_exam_scoring_availability_v4 where availability='scoring_available'"
            print(sql(render()))
            assert sql(count)=='1948'
            sql(render('apply'),'legacy APP')
            apply="set legendstudy.legacy_catalog_ready='yes';"+render('apply')
            sql(apply)
            print(sql((ROOT/'catalog_check.sql').read_text()))
            assert sql(count)==str(1948+len(build()[0]))
            assert len(sql((ROOT/'postcheck.sql').read_text()).splitlines())==18
            assert sql(count.replace('_v4','_v3'))=='1948'
            assert sql(count.replace('_v4',''))=='1925'
            assert sql(count+" and paper_variant not like '%짝수형'")=='3952'
            sql(apply,'existing versions')
            print(sql((ROOT/'manual_test.sql').read_text()))
            saved=sql('select count(*) from manual_mock_scores')
            sql(render('withdraw'))
            print(sql((ROOT/'catalog_check.sql').read_text()))
            assert sql(count)=='1948'
            assert saved==sql('select count(*) from manual_mock_scores') and int(saved)>0
            print('PASS trial, full and blank scores, legacy gate, publication, replay, withdrawal')
        finally:
            subprocess.run(ctl+['-m','fast','stop'],check=True)

if __name__=='__main__':
    import sys
    run(sys.argv[1])
