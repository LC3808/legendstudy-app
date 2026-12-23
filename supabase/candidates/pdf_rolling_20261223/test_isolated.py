"""Disposable local PostgreSQL only. Never accepts a remote connection URL."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parent
pg = Path('/opt/homebrew/opt/postgresql@17/bin')
with tempfile.TemporaryDirectory(prefix='legend-pdf-') as temp:
    data = Path(temp) / 'data'
    def run(args, **kwargs):
        result = subprocess.run(args, capture_output=True, text=True, **kwargs)
        if result.returncode:
            raise RuntimeError(result.stderr)
        return result
    run([str(pg/'initdb'), '-D', str(data), '-A', 'trust', '--no-locale', '-E', 'UTF8'])
    run([str(pg/'pg_ctl'), '-D', str(data), '-l', str(Path(temp)/'server.log'), '-o', f"-k {temp} -p 55439 -c listen_addresses=''", '-w', 'start'])
    command = [str(pg/'psql'), '-h', temp, '-p', '55439', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1', '-At']
    def sql(query):
        return run(command, input=query).stdout.strip()
    try:
        for filename in ['baseline-fixture.sql','baseline-apply.sql','fixture-resources.sql']:
            run(command+['-f', str(root.parent/'pdf_activation_20261113'/filename)])
        run(command+['-f',str(root.parent/'pdf_activation_20261113'/'apply.sql')])
        sql("""alter table exams add column year int,add column grade_level int,add column exam_date date;
        alter table resources add column resource_type text,add column file_extension text,add column file_url text;
        create temp table fixture(y int,g int,m int,t text,post uuid,id uuid,kind text,title text,url text,sk text,digest text,sid text,src text,file_url text);
        copy fixture from stdin csv header;
""" + (root/'verified.csv').read_text() + """\\.
insert into source_posts select distinct post,'legendstudy','available' from fixture on conflict do nothing;
insert into content_items select distinct post,post,true,'exam',url from fixture on conflict do nothing;
insert into exams select distinct post,t,y,g,null::date from fixture where not exists(select from exams where content_item_id=post);
update exams set year=y,grade_level=g from fixture where content_item_id=post;
alter table source_posts add column external_post_id text, add column url text, add column title text;
alter table resources add column source_url text, add column title text, add column mime_type text, add column link_kind text, add column link_status text, add column display_order int;
alter table exam_subjects add column content_item_id uuid;
insert into exam_subjects values ('6eca0afb-8ee0-5c9b-acba-aef9108beb1e',true,'a970aa45-0bc5-5a24-9dca-c78f8f3d4037'),('9bb078ef-97b1-5b01-b175-a0a53e251648',true,'68b84ef6-0d12-54dc-9dd6-9aea50f58a79');
delete from fixture where sk in ('ebs-26791412-question','ebs-27037323-answer_explanation');
insert into source_posts select distinct sid::uuid,src,'available' from fixture where sid is not null on conflict(id) do update set source=excluded.source;
insert into resources select id,post,coalesce(sid::uuid,post),null,true,
case sk when '06KG3/dJMcahRGyZj' then 'wReeb/dJMcaiXkCYz'
when 'yEyVJ/dJMcahRGyZh' then '06KG3/dJMcahRGyZj'
when 'nfEnQ/dJMcahc5YAy' then 'yEyVJ/dJMcahRGyZh'
when 'wReeb/dJMcaiXkCYz' then 'nfEnQ/dJMcahc5YAy' else sk end,kind,'pdf',file_url,'https://example.invalid/'||id from fixture;
""")
        apply=command+['-f',str(root/'apply.sql')]
        run(apply)
        def allowed():
            return sql("set role anon; select count(*) from resources where public.resource_download_policy_v2(id)->>'state'='ALLOWED'").splitlines()[-1]
        assert allowed()=='2270'
        assert sql("select count(*) from resources where public.resource_download_target_v2(id)?'verified_pdf'")=='524'
        assert sql("set role anon; select count(*) from resources where public.resource_download_policy_v2(id)?'verified_pdf'").splitlines()[-1]=='0'
        assert sql("set role anon; select count(*) from resources where public.resource_download_policy(id)->>'state'='ALLOWED'").splitlines()[-1]=='845'
        assert sql("select has_function_privilege('authenticated','public.resource_download_target_v2(uuid)','execute')")=='f'
        sql("update resources set file_url='https://example.invalid' where file_url is not null")
        assert allowed()=='1746'
        assert subprocess.run(apply,capture_output=True).returncode
        sql("update exams set year=extract(year from current_date)-3")
        assert allowed()=='845'
        run(command+['-f',str(root/'rollback.sql')])
        sql("update exams set year=extract(year from current_date)")
        assert allowed()=='845'
        print('PASS 845 + 1425 / replay / expiry / rollback')
    finally:
        run([str(pg/'pg_ctl'), '-D', str(data), '-m', 'fast', '-w', 'stop'])
