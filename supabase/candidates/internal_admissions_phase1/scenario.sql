-- Isolated follow-up candidate. Install after admissions candidate.sql/catalog_seed.sql.
-- Typed Decision assumptions only; existing actual grade rows are never updated.
begin;
-- Reuse the Phase1 inactive head table; do not create a second scenario store.
-- Unexpected legacy rows require explicit mapping, never silent deletion/reinterpretation.
do $$begin
 if exists(select 1 from public.internal_grade_scenarios) then raise exception 'SCENARIO_LEGACY_ROWS_REQUIRE_MAPPING';end if;
end $$;
alter table public.internal_grade_scenarios
 add column catalog_id uuid not null references public.internal_admissions_rule_catalog(id),
 add column deleted boolean not null default false,
 alter column assumptions set default '{}'::jsonb,
 add constraint internal_grade_scenarios_retired_placeholder check(assumptions='{}'::jsonb);
create unique index internal_admissions_scenario_active on public.internal_grade_scenarios(user_id,catalog_id) where not deleted;
create index internal_admissions_scenario_catalog on public.internal_grade_scenarios(catalog_id);
create table public.internal_admissions_scenario_revisions (
 id uuid not null references public.internal_grade_scenarios(id) on delete cascade,revision integer not null,
 user_id uuid not null references auth.users(id) on delete cascade,
 catalog_snapshot jsonb not null,payload jsonb not null,baseline_revisions jsonb not null,
 recorded_at timestamptz not null default now(),primary key(id,revision)
);
create index internal_admissions_scenario_revision_owner on public.internal_admissions_scenario_revisions(user_id,id);
create table public.internal_admissions_scenario_requests (
 user_id uuid not null references auth.users(id) on delete cascade,request_id uuid not null,
 scenario_id uuid not null references public.internal_grade_scenarios(id) on delete cascade,
 signature text not null check(length(signature)=64),operation text not null check(operation in('save','remove')),
 result_revision integer not null,primary key(user_id,request_id)
);
create index internal_admissions_scenario_request_record on public.internal_admissions_scenario_requests(scenario_id);
do $$declare t text;begin foreach t in array array['internal_admissions_scenario_revisions','internal_admissions_scenario_requests'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('create policy own_read on public.%I for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()))',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
end loop;end $$;
create function public.internal_admissions_scenario_validate(p jsonb,c jsonb) returns void language plpgsql immutable set search_path='' as $$
declare s jsonb;cs jsonb;f jsonb;ctx jsonb;v jsonb;d jsonb;k text;x jsonb;n numeric;total numeric;rankmax int:=(c->>'rank_scale')::int;
begin
 if p is null or jsonb_typeof(p)<>'object' or octet_length(p::text)>65536 or not(p ?& array['title','scenario','csat']) or (p-array['title','scenario','csat'])<>'{}'::jsonb then raise exception 'SCENARIO_PAYLOAD';end if;
 if jsonb_typeof(p->'title') is distinct from 'string' or length(btrim(p->>'title')) not between 1 and 60 then raise exception 'SCENARIO_TITLE';end if;
 s:=nullif(p->'scenario','null'::jsonb);cs:=nullif(p->'csat','null'::jsonb);
 if s is null and cs is null then raise exception 'SCENARIO_EMPTY';end if;
 if s is not null then
  if jsonb_typeof(s)<>'object' or (s-array['next_semester','improve_course_ids'])<>'{}'::jsonb or s='{}'::jsonb then raise exception 'SCENARIO_PAYLOAD';end if;
  if s ? 'improve_course_ids' then
   if jsonb_typeof(s->'improve_course_ids')<>'array' or jsonb_array_length(s->'improve_course_ids') not between 1 and 500 then raise exception 'SCENARIO_COURSE_IDS';end if;
   for x in select value from jsonb_array_elements(s->'improve_course_ids') loop
    if jsonb_typeof(x)<>'string' or x#>>'{}' !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'SCENARIO_COURSE_IDS';end if;
   end loop;
   if (select count(*)<>count(distinct value) from jsonb_array_elements(s->'improve_course_ids')) then raise exception 'SCENARIO_COURSE_IDS';end if;
  end if;
  if s ? 'next_semester' then
   f:=s->'next_semester';ctx:=f->'context';
   if jsonb_typeof(f)<>'object' or not(f ?& array['context','courses']) or (f-array['context','courses'])<>'{}'::jsonb or jsonb_typeof(ctx) is distinct from 'object' or not(ctx ?& array['academic_year','grade','semester']) or (ctx-array['academic_year','grade','semester'])<>'{}'::jsonb then raise exception 'SCENARIO_CONTEXT';end if;
   foreach k in array array['academic_year','grade','semester'] loop
    if jsonb_typeof(ctx->k) is distinct from 'number' then raise exception 'SCENARIO_CONTEXT';end if;
    n:=(ctx->>k)::numeric;if n<>trunc(n) then raise exception 'SCENARIO_CONTEXT';end if;
   end loop;
   if (ctx->>'academic_year')::int not between 2025 and 2027 or (ctx->>'grade')::int not between 1 and 3 or (ctx->>'semester')::int not between 1 and 2 or (ctx->>'grade')::int=3 and (ctx->>'semester')::int=2 then raise exception 'SCENARIO_CONTEXT';end if;
   if jsonb_typeof(f->'courses') is distinct from 'array' or jsonb_array_length(f->'courses') not between 1 and 30 then raise exception 'SCENARIO_COURSES';end if;
   for v in select value from jsonb_array_elements(f->'courses') loop
    if jsonb_typeof(v)<>'object' or not(v ?& array['subject_name','subject_group','category','scheme','credits','rank_grade','achievement']) or (v-array['subject_name','subject_group','category','scheme','credits','rank_grade','achievement','achievement_distribution'])<>'{}'::jsonb then raise exception 'SCENARIO_COURSE_FIELDS';end if;
    foreach k in array array['subject_name','subject_group','category'] loop
     if jsonb_typeof(v->k) is distinct from 'string' or length(btrim(v->>k)) not between 1 and 100 then raise exception 'SCENARIO_COURSE_FIELDS';end if;
    end loop;
    if v->>'scheme' is distinct from 'rank'||rankmax::text then raise exception 'RULE_PROFILE_MISMATCH';end if;
    if jsonb_typeof(v->'rank_grade') is distinct from 'number' or (v->>'rank_grade')::numeric<>trunc((v->>'rank_grade')::numeric) or (v->>'rank_grade')::numeric not between 1 and rankmax then raise exception 'GRADE_RANGE';end if;
    if v->>'achievement' is null or v->>'achievement' not in('A','B','C','D','E') then raise exception 'ACHIEVEMENT_REQUIRED';end if;
    if jsonb_typeof(v->'credits') not in('number','string') or v->>'credits' !~ '^[0-9]{1,2}(\.[0-9]{1,2})?$' then raise exception 'NUMERIC_RANGE';end if;
    n:=(v->>'credits')::numeric;if n<=0 or n>30 then raise exception 'NUMERIC_RANGE';end if;
    if v ? 'achievement_distribution' then
     d:=v->'achievement_distribution';total:=0;
     if jsonb_typeof(d)<>'object' or (d-array['A','B','C','D','E'])<>'{}'::jsonb then raise exception 'DISTRIBUTION';end if;
     for k,x in select key,value from jsonb_each(d) loop
      if jsonb_typeof(x) not in('number','string') or x#>>'{}' !~ '^[0-9]{1,3}(\.[0-9]{1,2})?$' then raise exception 'DISTRIBUTION';end if;
      n:=(x#>>'{}')::numeric;if n<0 or n>100 then raise exception 'DISTRIBUTION';end if;total:=total+n;
     end loop;
     if total>101 then raise exception 'DISTRIBUTION';end if;
    end if;
   end loop;
  end if;
 end if;
 if cs is not null then
  if jsonb_typeof(cs)<>'object' or not(cs ?& array['source_kind','areas']) or (cs-array['source_kind','areas'])<>'{}'::jsonb or cs->>'source_kind' not in('mock','scenario') or cs->>'source_kind' is null then raise exception 'CSAT_SCENARIO_ONLY';end if;
  d:=cs->'areas';
  if jsonb_typeof(d) is distinct from 'object' or d='{}'::jsonb or (d-array['korean','math','english','social','science','history'])<>'{}'::jsonb then raise exception 'CSAT_AREA';end if;
  for k,x in select key,value from jsonb_each(d) loop
   if jsonb_typeof(x)<>'number' then raise exception 'CSAT_GRADE';end if;
   n:=(x#>>'{}')::numeric;if n<>trunc(n) or n not between 1 and 9 then raise exception 'CSAT_GRADE';end if;
  end loop;
 end if;
end $$;
create function public.internal_admissions_scenario_dto(p_id uuid,p_revision int) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('id',s.id,'revision',r.revision,'catalog_id',s.catalog_id,'catalog',r.catalog_snapshot,'payload',r.payload,'baseline_revisions',r.baseline_revisions,'created_at',s.created_at,'recorded_at',r.recorded_at)
 from public.internal_grade_scenarios s join public.internal_admissions_scenario_revisions r on r.id=s.id and r.revision=p_revision
 where s.id=p_id and s.user_id=auth.uid() and not s.deleted and public.account_service_allowed();
$$;
create function public.internal_admissions_scenario_list(p_catalog_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_catalog_id is null then raise exception 'INVALID_REQUEST';end if;
 return coalesce((select jsonb_agg(public.internal_admissions_scenario_dto(id,revision) order by created_at,id) from public.internal_grade_scenarios where user_id=auth.uid() and catalog_id=p_catalog_id and not deleted),'[]'::jsonb);
end $$;
create function public.internal_admissions_scenario_save(p_id uuid,p_expected int,p_request uuid,p_catalog_id uuid,p_payload jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();s public.internal_grade_scenarios%rowtype;q public.internal_admissions_scenario_requests%rowtype;
 c jsonb;baseline jsonb;rev int;sig text;ref_id text;
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_id is null or p_request is null or p_catalog_id is null or p_expected is null or p_expected<0 then raise exception 'INVALID_REQUEST';end if;
 sig:=encode(sha256(convert_to(jsonb_build_object('operation','save','id',p_id,'expected',p_expected,'catalog',p_catalog_id,'payload',p_payload)::text,'UTF8')),'hex');
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,43821));
 select * into q from public.internal_admissions_scenario_requests where user_id=u and request_id=p_request;
 if found then
  if q.signature<>sig then raise exception 'REQUEST_REUSED';end if;
  if exists(select 1 from public.internal_grade_scenarios where id=q.scenario_id and deleted) then raise exception 'RECORD_DELETED';end if;
  return public.internal_admissions_scenario_dto(q.scenario_id,q.result_revision);
 end if;
 select * into s from public.internal_grade_scenarios where id=p_id for update;
 if found then
  if s.user_id<>u or s.catalog_id<>p_catalog_id then raise exception 'REVISION_CONFLICT';end if;
  if s.deleted then raise exception 'RECORD_DELETED';end if;
  if s.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;rev:=s.revision+1;
 else
  if p_expected<>0 then raise exception 'REVISION_CONFLICT';end if;rev:=1;
 end if;
 select metadata into c from public.internal_admissions_rule_catalog where id=p_catalog_id and active;
 if not found then raise exception 'CATALOG_NOT_FOUND';end if;
 perform public.internal_admissions_scenario_validate(p_payload,c);
 if exists(select 1 from public.internal_grade_scenarios where user_id=u and catalog_id=p_catalog_id and not deleted and id<>p_id) then raise exception 'SCENARIO_ALREADY_EXISTS';end if;
 for ref_id in select jsonb_array_elements_text(coalesce(p_payload#>'{scenario,improve_course_ids}','[]'::jsonb)) loop
  if not exists(select 1 from public.internal_grade_records where id=ref_id::uuid and user_id=u and not deleted) then raise exception 'SCENARIO_COURSE_NOT_FOUND';end if;
 end loop;
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'revision',revision) order by id),'[]'::jsonb) into baseline from public.internal_grade_records where user_id=u and not deleted;
 insert into public.internal_grade_scenarios(id,user_id,catalog_id,revision) values(p_id,u,p_catalog_id,rev)
 on conflict(id) do update set revision=excluded.revision;
 insert into public.internal_admissions_scenario_revisions(id,revision,user_id,catalog_snapshot,payload,baseline_revisions) values(p_id,rev,u,c,p_payload,baseline);
 insert into public.internal_admissions_scenario_requests(user_id,request_id,scenario_id,signature,operation,result_revision) values(u,p_request,p_id,sig,'save',rev);
 return public.internal_admissions_scenario_dto(p_id,rev);
end $$;
create function public.internal_admissions_scenario_remove(p_id uuid,p_expected int,p_request uuid) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();s public.internal_grade_scenarios%rowtype;q public.internal_admissions_scenario_requests%rowtype;sig text;
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_id is null or p_request is null or p_expected is null or p_expected<1 then raise exception 'INVALID_REQUEST';end if;
 sig:=encode(sha256(convert_to(jsonb_build_object('operation','remove','id',p_id,'expected',p_expected)::text,'UTF8')),'hex');
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,43821));
 select * into q from public.internal_admissions_scenario_requests where user_id=u and request_id=p_request;
 if found then if q.signature<>sig then raise exception 'REQUEST_REUSED';end if;return;end if;
 select * into s from public.internal_grade_scenarios where id=p_id for update;
 if not found or s.user_id<>u then raise exception 'REVISION_CONFLICT';end if;
 if s.deleted then raise exception 'RECORD_DELETED';end if;
 if s.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 update public.internal_grade_scenarios set deleted=true,revision=revision+1 where id=p_id;
 delete from public.internal_admissions_scenario_revisions where id=p_id;
 insert into public.internal_admissions_scenario_requests(user_id,request_id,scenario_id,signature,operation,result_revision) values(u,p_request,p_id,sig,'remove',s.revision+1);
end $$;
create function public.internal_admissions_scenario_goal_erased() returns trigger language plpgsql security definer set search_path='' as $$begin
 if new.deleted and not old.deleted then
  update public.internal_grade_scenarios set deleted=true,revision=revision+1 where user_id=new.user_id and catalog_id=new.catalog_id and not deleted;
  delete from public.internal_admissions_scenario_revisions where id in(select id from public.internal_grade_scenarios where user_id=new.user_id and catalog_id=new.catalog_id and deleted);
 end if;return new;
end $$;
create trigger admissions_scenario_goal_erased after update of deleted on public.internal_admissions_goals for each row execute function public.internal_admissions_scenario_goal_erased();
revoke all on function public.internal_admissions_scenario_validate(jsonb,jsonb),public.internal_admissions_scenario_dto(uuid,int),public.internal_admissions_scenario_goal_erased(),public.internal_admissions_scenario_list(uuid),public.internal_admissions_scenario_save(uuid,int,uuid,uuid,jsonb),public.internal_admissions_scenario_remove(uuid,int,uuid) from public,anon,authenticated;
grant execute on function public.internal_admissions_scenario_list(uuid),public.internal_admissions_scenario_save(uuid,int,uuid,uuid,jsonb),public.internal_admissions_scenario_remove(uuid,int,uuid) to authenticated;
commit;
