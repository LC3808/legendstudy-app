"""Offline fixture builder. Extract only QA catalog functions and seed data from the reviewed pin."""
import sys
from pathlib import Path
import json
import re
from qa_install import prepare

def fixture(path, data):
    user = '00000000-0000-0000-0000-000000000096'
    sql = prepare(path.read_bytes(), user)
    print("""create schema auth;
create schema admissions_private;
create role anon;
create role authenticated;
create role service_role;
create function auth.uid() returns uuid language sql as $$select current_setting('test.subject',true)::uuid$$;
create table public.admissions_goals (id uuid primary key);
create table public.universities(id uuid primary key,name text,is_active boolean default true);
create table public.admission_schedule_events(university_id uuid, academic_year int,event_type text,event_date date);
create function public.internal_lab_capabilities() returns jsonb language sql as $$
 select '{"admissions_analysis":false}'::jsonb $$;""")
    ids = set()
    for line in data.read_text().splitlines():
        payload = json.loads(line.split('$data96$')[1])
        ids.update(x['university_id'] for x in payload)
    lines = [s for s in sql.splitlines() if s.startswith('insert into public.admission') and '$seed$' in s]
    for line in lines:
        ids.update(x['university_id'] for x in json.loads(line.split('$seed$')[1]) if 'university_id' in x)
    print('insert into public.universities(id,name) values '+','.join(
          f"('{k}','fixture')" for k in sorted(ids) if re.fullmatch('[0-9a-f-]{36}', k))+';')
    print(sql[sql.index('create table public.admission_university_info('):
              sql.index('grant execute on function public.admissions_search')])
    for line in lines:
        print(line)
    for name in ['calendar','goal_save','goal_delete','my_overview']:
        print(f"""create function public.admissions_{name}() returns void language plpgsql security definer as $$
 begin if auth.uid() is distinct from '{user}'::uuid then raise insufficient_privilege; end if; end$$;""")
    print('revoke execute on all functions in schema public from public,anon;')
    print('grant execute on all functions in schema public to authenticated;')

if __name__ == '__main__':
    fixture(Path(sys.argv[1]), Path(sys.argv[2]))
