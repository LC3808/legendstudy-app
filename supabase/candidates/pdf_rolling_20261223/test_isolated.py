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
insert into source_posts select distinct sid::uuid,src,'available' from fixture where sid is not null on conflict(id) do update set source=excluded.source;
insert into resources select id,post,coalesce(sid::uuid,post),null,true,sk,kind,'pdf',file_url from fixture;
""")
        apply=command+['-f',str(root/'apply.sql')]
        run(apply)
        def allowed():
            return sql("set role anon; select count(*) from resources where public.resource_download_policy_v2(id)->>'state'='ALLOWED'").splitlines()[-1]
        assert allowed()=='2268'
        assert sql("select count(*) from resources where public.resource_download_target_v2(id)?'verified_pdf'")=='522'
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
        print('PASS 845 + 1423 / replay / expiry / rollback')
    finally:
        run([str(pg/'pg_ctl'), '-D', str(data), '-m', 'fast', '-w', 'stop'])
