"""Only for a disposable clone of d4_fixture after installation."""
from pathlib import Path

catalog = Path('supabase/candidates/track_c/catalog.sql').read_text()
print(r"""\set ON_ERROR_STOP on
do $$begin if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null then raise exception 'local only'; end if; end $$;
alter table public.universities add column slug text;
create table public.essay_exams(university_id uuid,is_active boolean);
alter table public.admission_campuses add column region text;
alter table public.admission_units add column region text,add column field text,add column scope_label text;
alter table public.admission_tracks add column verification_status text,add column url text,add column kind text;
create table if not exists public.student_applications(university_id uuid);
alter table public.student_target_universities add column if not exists university_id uuid;
create table if not exists public.internal_admissions_rule_catalog(university_id uuid);
insert into public.universities(id,name,slug,is_active) values
 ('eba1d65c-5bb6-5454-afd4-82a18c57262a','서울여자대학교','swu',false),
 ('881976e7-8e3d-53e3-8bd8-4ebe5d3a0445','한국항공대학교','kau',false)
 on conflict(id) do update set name=excluded.name,slug=excluded.slug,is_active=false;
insert into public.essay_exams select id,false from public.universities cross join lateral
 generate_series(1,case slug when 'swu' then 11 when 'kau' then 15 end) n;
set qa.allowed='true';
set qa.owner='00000000-0000-0000-0000-000000000001';
insert into app96_private.qa(owner_id) values(auth.uid());""")
print(catalog[catalog.index('create table'):catalog.index('create table public.admission_campuses')])
print(catalog[catalog.index('create function public.admissions_catalog_rows'):catalog.index('create function public.admissions_search')])
for name in ('search','university_detail','public_outcomes'):
    rpc='public.admissions_'+name
    query=catalog.split('create function '+rpc+'(',1)[1].split('$$;',1)[0]
    header,body=query.split('as $$',1)
    print(f"""drop function {rpc}();
create function {rpc}({header.replace('language sql','language plpgsql')}as $$
begin
 if auth.uid() is distinct from '00000000-0000-0000-0000-000000000001'::uuid then raise insufficient_privilege; end if;
 return ({body});
end$$;
revoke all on function {rpc} from public,anon;
grant execute on function {rpc} to authenticated;""")
print(r"""
create function pg_temp.verify_catalog(enabled boolean) returns void language plpgsql as $$
declare u record; x jsonb; g uuid; rows jsonb;
begin
 assert (select count(*) from public.essay_exams where not is_active)=26;
 for u in select * from public.universities where slug in ('swu','kau') loop
  g:=gen_random_uuid();
  assert (jsonb_array_length(public.admissions_search(u.name,2028,false))>0)=enabled;
  assert (public.admissions_university_detail(u.id,2028)->>'university_id' is not distinct from u.id::text)=enabled;
  rows:=public.admissions_score(jsonb_build_object('university_id',u.id,'year',2028))->'rules';
  assert jsonb_array_length(rows)=(case when u.slug='swu' then 1 else 3 end);
  for x in select * from jsonb_array_elements(rows) loop
    assert (x?'inactive')<>enabled;
    assert x->>'mode'='x28minimum';
  end loop;
  begin
    perform public.admissions_goal_save(g,0,u.id,2028,null,null,null,'{}');
    assert enabled;
  exception when raise_exception then if enabled or sqlerrm<>'INVALID_SCOPE' then raise;end if;end;
  assert public.admissions_public_outcomes(gen_random_uuid(),2028)#>>'{comparison,reason}'='NO_VERIFIED_MATCH';
 end loop;
end$$;
\i :verify
select pg_temp.verify_catalog(false);
\i :activate
\i :verify
select pg_temp.verify_catalog(true);
""")
