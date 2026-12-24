"""Print a synthetic PG17 socket fixture before APP96, D1, D2 and D3.
Uses pinned question keys. Stubs stand in for unrelated legacy APIs, not for installers.
"""
import re
from pathlib import Path
from audit import PREVIOUS, rows
from journey_fixture import items, setup  # use fixture functions, not the journey installer

print(r"\set ON_ERROR_STOP on")
print("do $$begin if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only'; end if; if not exists(select from pg_roles where rolname='service_role') then create role service_role nologin;end if;end$$;")
for step in setup(items, lambda: ['-- STOP HERE']):
    if step == '-- STOP HERE':
        break
    if 'create schema app96_private' in step or 'create table app96_private.grade_goal' in step:
        continue
    print(step.replace('create role authenticated;', '').replace('create role anon;', ''))
sources = Path('tool/track_d/journey_sources.sql').read_text()
print(sources[:sources.index('create table admissions_private')] + sources[sources.index('create table public.universities'):])
print("""alter table auth.users add column deleted_at timestamptz;
alter table public.admission_units add column campus_state text, add column history_group uuid, alter column is_active set default true;
create table public.admissions_history(id uuid primary key,unit_id uuid,year int,dto jsonb,is_active boolean default true,revision int default 1);
create table public.admission_schedule_events(university_id uuid, academic_year int,event_type text,event_date date);
alter table public.admission_campuses enable row level security;
alter table public.admission_units enable row level security;
alter table public.admissions_history enable row level security;
create table public.admissions_goals(user_id uuid,id uuid,revision int,university_id uuid,year int,campus_id uuid,
 unit_id uuid,manual_unit text,track_ids uuid[],deleted boolean default false,primary key(user_id,id));
create function public.internal_lab_capabilities() returns jsonb language sql as $$select '{"admissions_analysis":false}'::jsonb$$;
insert into auth.users(id) values ('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');""")
for name in ('list_own_wrong_notes','set_wrong_note_review_state','scoring_mixed_v3_decimal','account_deletion_request'):
    print(f'create function public.{name}() returns void language plpgsql as $$begin return;end$$;')
for name in ('search','university_detail','unit_detail','public_outcomes','calendar','goal_save','goal_delete','my_overview'):
    print(f"""create function public.admissions_{name}() returns void language plpgsql security definer as $$
 begin if auth.uid() is distinct from '00000000-0000-0000-0000-000000000001'::uuid then raise insufficient_privilege; end if; end$$;
 revoke all on function public.admissions_{name}() from public,anon;
 grant execute on function public.admissions_{name}() to authenticated;""")
for uid in sorted({x['university_id'] for x in rows('data.sql')}):
    print(f"insert into public.universities values('{uid}','fixture',true);")
for table in re.findall(r"'(public\.[a-z_]+)'",(PREVIOUS/'preserve.sql').read_text().split(']::regclass')[0]):
    print(f"""do $$begin if to_regclass('{table}') is null then
 create table {table}(sentinel int); insert into {table} values (96); end if;end$$;""")
