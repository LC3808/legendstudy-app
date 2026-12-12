-- Included in the SAME transaction as all domain candidates. Owner/operator only.
create schema internal_lab_release;
revoke all on schema internal_lab_release from public,anon,authenticated;
create table internal_lab_release.features(name text primary key, enabled boolean not null default false,
 required_checks text[] not null, updated_at timestamptz not null default now());
insert into internal_lab_release.features(name,required_checks) values
 ('grades',array['auth_jwt','owner_isolation','account_erasure','app_web','assessment_profiles']),
 ('targets',array['auth_jwt','owner_isolation','account_erasure','app_web','target_catalog']),
 ('school_exams',array['auth_jwt','owner_isolation','account_erasure','app_web','storage_auth','storage_purge','trusted_byte_validation','rights_review']),
 ('personal_insights',array['auth_jwt','owner_isolation','app_web','existing_insight_readers']),
 ('admissions_analysis',array['auth_jwt','owner_isolation','app_web','analysis_gateway','verified_rules']);
-- Evidence is scoped per feature: a grades check cannot silently attest school
-- Storage, target ownership, or a different APP/WEB route.
update internal_lab_release.features f set required_checks=(select array_agg(f.name||'.'||c) from unnest(f.required_checks)c);
create table internal_lab_release.evidence(check_name text primary key,status text not null default 'NOT_TESTED'
 check(status in ('NOT_TESTED','PASS_ISOLATED','PASS_REAL','FAIL')),reference text,verified_at timestamptz);
insert into internal_lab_release.evidence(check_name) select distinct unnest(required_checks) from internal_lab_release.features;
create table internal_lab_release.acl_snapshot(feature text not null references internal_lab_release.features(name),kind text not null,
 identity text not null,role_name text not null,privilege text not null,primary key(kind,identity,role_name,privilege));
alter table internal_lab_release.features enable row level security;
alter table internal_lab_release.evidence enable row level security;
alter table internal_lab_release.acl_snapshot enable row level security;
revoke all on all tables in schema internal_lab_release from public,anon,authenticated;
create function internal_lab_release.feature_for(n text)returns text language sql immutable set search_path='' as $$
 select case when n like 'school_exam_%' then 'school_exams'
 when n like 'internal_admissions_%' or n='internal_grade_scenarios' then 'targets'
 when n like 'internal_grade_%' or n='internal_assessment_scheme_revisions' then 'grades' end
$$;
-- Public availability, never user identity, cohorts, flags evidence or personal data.
create function public.internal_lab_capabilities()returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_object_agg(name,enabled),'{}')||jsonb_build_object('revision','20261212.1','peer_comparison',false,'ai_generation',false)
 from internal_lab_release.features
$$;
revoke all on function public.internal_lab_capabilities() from public;
grant execute on function public.internal_lab_capabilities() to anon,authenticated;
-- Patch the verified new RPCs at ENTRY before any record locks. Same lock as live
-- lifecycle deletion; retain each function's existing definer/invoker attributes.
do $patch$
declare r record;body text;definition text;patched integer:=0;
begin
 for r in select p.oid,p.proname,p.prosrc from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and p.proname=any(array['internal_grade_save','internal_grade_remove','internal_grade_save_batch','internal_grade_draft_save','internal_grade_draft_remove','internal_admissions_goal_save','internal_admissions_goal_remove','internal_admissions_scenario_save','internal_admissions_scenario_remove','school_exam_begin_upload','school_exam_finish_upload','school_exam_withdraw']) loop
  body:=regexp_replace(r.prosrc,'\mbegin\M',E'begin\n perform account_private.lock_subject(auth.uid());','i');
  if body=r.prosrc then raise exception 'LIFECYCLE_PATCH_UNSUPPORTED: %',r.proname;end if;
  definition:=replace(pg_get_functiondef(r.oid),r.prosrc,body);
  execute definition;patched:=patched+1;
 end loop;
 if patched<>12 then raise exception 'LIFECYCLE_RPC_COUNT_CHANGED: %',patched;end if;
 for r in select c.oid,c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace
 where n.nspname='public' and c.relkind='r' and internal_lab_release.feature_for(c.relname) is not null
 and exists(select 1 from pg_attribute a where a.attrelid=c.oid and a.attname in ('user_id','owner_id') and not a.attisdropped) loop
  execute format('create trigger internal_lab_account_write_gate before insert on public.%I for each row execute function account_private.personal_write_gate()',r.relname);
 end loop;
end $patch$;
-- A helper appearing in Storage policies must stay executable even while OFF:
-- raising permission errors here could disrupt unrelated bucket queries. Return
-- false before its original predicate, retaining download ownership predicates.
do $storage$
declare p oid:='public.school_exam_object_allowed(text,boolean,boolean)'::regprocedure;oldbody text;newbody text;
begin
 select prosrc into oldbody from pg_proc where oid=p;
 newbody:=regexp_replace(oldbody,'\mselect\M',E'select coalesce((select enabled from internal_lab_release.features where name=''school_exams''),false) and','i');
 if oldbody=newbody then raise exception 'STORAGE_HELPER_PATCH_UNSUPPORTED';end if;
 execute replace(pg_get_functiondef(p),oldbody,newbody);
end $storage$;
-- Restrictive policy also closes future accidental permissive-policy OR bypass.
create policy internal_lab_storage_release_gate on storage.objects as restrictive for all to anon,authenticated
 using(bucket_id not in ('school-exam-private','school-exam-public') or (public.internal_lab_capabilities()->'school_exams'='true'::jsonb))
 with check(bucket_id not in ('school-exam-private','school-exam-public') or (public.internal_lab_capabilities()->'school_exams'='true'::jsonb));
-- Capture only allowlisted public RPCs and authenticated SELECT. Hosted default
-- ACLs auto-grant all three API roles; blindly copying those would restore hidden
-- helpers/anon mutators. PUBLIC and service_role are never restored.
insert into internal_lab_release.acl_snapshot
 select internal_lab_release.feature_for(p.proname),'FUNCTION',format('%I.%I(%s)',n.nspname,p.proname,pg_get_function_identity_arguments(p.oid)),r.rolname,a.privilege_type
 from pg_proc p join pg_namespace n on n.oid=p.pronamespace cross join lateral aclexplode(p.proacl)a join pg_roles r on r.oid=a.grantee
 where n.nspname='public' and internal_lab_release.feature_for(p.proname) is not null
 and a.privilege_type='EXECUTE' and (
 (r.rolname='authenticated' and p.proname=any(array['internal_grade_save','internal_grade_remove','internal_grade_list','internal_grade_metrics','internal_grade_save_batch','internal_grade_draft_get','internal_grade_draft_save','internal_grade_draft_remove','internal_admissions_catalog','internal_admissions_goal_list','internal_admissions_goal_save','internal_admissions_goal_remove','internal_admissions_scenario_list','internal_admissions_scenario_save','internal_admissions_scenario_remove','school_exam_begin_upload','school_exam_finish_upload','school_exam_withdraw','school_exam_search','school_exam_files']))
 or (r.rolname='anon' and p.proname in ('school_exam_search','school_exam_files')));
insert into internal_lab_release.acl_snapshot
 select internal_lab_release.feature_for(c.relname),'TABLE',format('%I.%I',n.nspname,c.relname),r.rolname,a.privilege_type
 from pg_class c join pg_namespace n on n.oid=c.relnamespace cross join lateral aclexplode(c.relacl)a join pg_roles r on r.oid=a.grantee
 where n.nspname='public' and c.relkind='r' and internal_lab_release.feature_for(c.relname) is not null and r.rolname='authenticated' and a.privilege_type='SELECT';
-- These operations preserve every domain row, revision, receipt and source hash.
create function internal_lab_release.set_feature(p_name text,p_enabled boolean)returns void language plpgsql security definer set search_path='' as $$
declare f internal_lab_release.features;r record;
begin
 perform pg_advisory_xact_lock(20261212,1);
 if p_enabled is null then raise exception 'FEATURE_STATE_REQUIRED';end if;
 select * into f from internal_lab_release.features where name=p_name for update;
 if not found then raise exception 'UNSUPPORTED_FEATURE';end if;
 if p_enabled then
  if exists(select 1 from unnest(f.required_checks)c left join internal_lab_release.evidence e on e.check_name=c where e.status is distinct from 'PASS_REAL' or nullif(btrim(e.reference),'') is null or e.verified_at is null) then raise exception 'REAL_VERIFICATION_REQUIRED: %',p_name;end if;
  if p_name in ('targets','personal_insights','admissions_analysis') and not (select enabled from internal_lab_release.features where name='grades') then raise exception 'GRADES_DEPENDENCY_OFF';end if;
  if p_name='admissions_analysis' and not (select enabled from internal_lab_release.features where name='targets') then raise exception 'TARGETS_DEPENDENCY_OFF';end if;
 else
  if p_name='grades' then
   perform internal_lab_release.set_feature('admissions_analysis',false);
   perform internal_lab_release.set_feature('personal_insights',false);
   perform internal_lab_release.set_feature('targets',false);
  elsif p_name='targets' then perform internal_lab_release.set_feature('admissions_analysis',false);end if;
 end if;
 for r in select * from internal_lab_release.acl_snapshot where feature=p_name loop
  if p_enabled then execute format('grant %s on %s %s to %I',r.privilege,r.kind,r.identity,r.role_name);
  else execute format('revoke %s on %s %s from %I',r.privilege,r.kind,r.identity,r.role_name);end if;
 end loop;
 update internal_lab_release.features set enabled=p_enabled,updated_at=clock_timestamp() where name=p_name;
end $$;
-- Remove PUBLIC/default grants on all new domain objects, including private helper
-- functions. Trigger invocation remains valid without caller EXECUTE privileges.
do $off$
declare r record;
begin
 for r in select p.oid::regprocedure::text identity,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and internal_lab_release.feature_for(p.proname) is not null loop
  execute format('revoke all on function %s from public',r.identity);
  if r.proname<>'school_exam_object_allowed' then execute format('revoke all on function %s from anon,authenticated',r.identity);end if;
  if exists(select 1 from pg_roles where rolname='service_role') then execute format('revoke all on function %s from service_role',r.identity);end if;
 end loop;
 for r in select c.oid::regclass::text identity from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and internal_lab_release.feature_for(c.relname) is not null loop
  execute format('revoke all on table %s from public,anon,authenticated',r.identity);
  if exists(select 1 from pg_roles where rolname='service_role') then execute format('revoke all on table %s from service_role',r.identity);end if;
 end loop;
end $off$;
revoke all on all functions in schema internal_lab_release from public,anon,authenticated;
