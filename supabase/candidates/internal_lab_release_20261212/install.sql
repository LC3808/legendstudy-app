-- GENERATED CANDIDATE: Owner execution only after separate approval.
-- No fixtures. Atomic installation; all feature access remains OFF.
begin;

-- Read-only catalogue checks. No student/auth rows are read.
do $$
begin
 if to_regnamespace('internal_lab_release') is not null then raise exception 'RELEASE_ALREADY_INSTALLED_USE_POSTFLIGHT'; end if;
 if exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and (c.relname like 'internal_grade_%' or c.relname like 'internal_admissions_%' or c.relname like 'school_exam_%' or c.relname='internal_assessment_scheme_revisions')) then raise exception 'UNEXPECTED_EXISTING_LAB_SCHEMA'; end if;
 if to_regprocedure('public.account_service_allowed()') is null or to_regprocedure('account_private.allowed(uuid)') is null or to_regprocedure('account_private.lock_subject(uuid)') is null or to_regprocedure('account_private.personal_write_gate()') is null then raise exception 'ACCOUNT_LIFECYCLE_DEPENDENCY_MISSING'; end if;
 if to_regclass('public.student_target_universities') is null or to_regclass('public.universities') is null or to_regclass('auth.users') is null or to_regclass('storage.objects') is null then raise exception 'EXISTING_DEPENDENCY_MISSING'; end if;
 if not exists(select 1 from pg_roles where rolname='anon') or not exists(select 1 from pg_roles where rolname='authenticated') then raise exception 'SUPABASE_ROLES_MISSING'; end if;
 if exists(select 1 from storage.buckets where id in ('school-exam-private','school-exam-public')) then raise exception 'SCHOOL_BUCKET_COLLISION'; end if;
 if not (select relrowsecurity from pg_class where oid='storage.objects'::regclass) then raise exception 'STORAGE_RLS_DISABLED'; end if;
 if not (select relrowsecurity from pg_class where oid='public.student_target_universities'::regclass) then raise exception 'TARGET_RLS_DISABLED'; end if;
end $$;


do $$begin if md5(pg_get_functiondef('account_private.allowed(uuid)'::regprocedure))<>'5bb28e0026f17746239e4369a772a5ce' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: account_private.allowed(uuid)';end if;end $$;

do $$begin if md5(pg_get_functiondef('account_private.lock_subject(uuid)'::regprocedure))<>'e48a7203c22b570c80e65ed51a7d20c9' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: account_private.lock_subject(uuid)';end if;end $$;

do $$begin if md5(pg_get_functiondef('account_private.personal_write_gate()'::regprocedure))<>'657945f59ed98429a189ac47d46c1a0d' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: account_private.personal_write_gate()';end if;end $$;

do $$begin if exists(select 1 from unnest(array['77fe30b2-f693-4612-a6d3-50e8be5c8f6c'::uuid,'9076637b-d827-5bb6-8e4e-954bd2a05805'::uuid,'a9e38cdc-9593-4c60-b8a6-698133f48518'::uuid,'bdae801b-e46e-449f-9211-0a440f8eb78d'::uuid,'ffad67a6-107f-47b7-a1cb-ab61687ffb9f'::uuid])u where not exists(select 1 from public.universities v where v.id=u)) then raise exception 'UNIVERSITY_CATALOG_DEPENDENCY_MISSING';end if;end $$;

-- SOURCE: supabase/candidates/internal_grades_phase1/candidate.sql
-- ISOLATED CANDIDATE. No production installation authorized.

create table public.internal_assessment_scheme_revisions (
 scheme text not null, curriculum text not null, revision integer not null,
 definition jsonb not null, source_url text not null, verification_state text not null default 'PILOT_REVIEW_REQUIRED',
 primary key(scheme,curriculum,revision)
);
insert into public.internal_assessment_scheme_revisions values
 ('rank5','2022',1,'{"rank_max":5,"stddev_allowed":false}', 'https://www.moe.go.kr/boardCnts/viewRenew.do?boardID=294&boardSeq=103113&lev=0&m=020402','PILOT_REVIEW_REQUIRED'),
 ('rank9','2015',1,'{"rank_max":9,"stddev_allowed":true}', 'https://star.moe.go.kr','PILOT_REVIEW_REQUIRED'),
 ('achievement','2015',1,'{"rank_max":null,"stddev_allowed":false}', 'https://star.moe.go.kr','PILOT_REVIEW_REQUIRED'),
 ('achievement','2022',1,'{"rank_max":null,"stddev_allowed":false}', 'https://star.moe.go.kr','PILOT_REVIEW_REQUIRED');
-- Revision 1 remains historical. Revision 2 records the supported field profiles;
-- source review status is not promoted by merely installing this candidate.
insert into public.internal_assessment_scheme_revisions
select scheme,curriculum,2,
 jsonb_build_object('rank_max',case scheme when 'rank5' then 5 when 'rank9' then 9 end,
 'effective_from_academic_year',case curriculum when '2022' then 2025 else 2018 end,
 'effective_through_academic_year',null,
 'credit_policy',jsonb_build_object('2025','original_policy_not_inferred','2026','common_and_elective_distinct_no_completion_inference'),
 'profiles',case scheme when 'rank5' then '["standard"]'::jsonb when 'rank9' then '["standard"]'::jsonb
 when 'achievement' then '["achievement_ae","achievement_ac"]'::jsonb when 'pass' then '["liberal_arts"]'::jsonb else '["outside_school"]'::jsonb end),
 'https://star.moe.go.kr/web/contents/m20103.do?id=108056&schM=view','PILOT_REVIEW_REQUIRED'
from (values ('rank5','2022'),('rank9','2015'),('achievement','2015'),('achievement','2022'),('pass','2015'),('pass','2022'),('ungraded','2015'),('ungraded','2022')) t(scheme,curriculum);
alter table public.internal_assessment_scheme_revisions enable row level security;
create policy scheme_read on public.internal_assessment_scheme_revisions for select to authenticated using(public.account_service_allowed());
revoke all on public.internal_assessment_scheme_revisions from public,anon,authenticated;
grant select on public.internal_assessment_scheme_revisions to authenticated;
create table public.internal_grade_records (
 id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade,
 revision integer not null check(revision>0), deleted boolean not null default false
);
create table public.internal_grade_revisions (
 id uuid not null references public.internal_grade_records(id) on delete cascade,
 revision integer not null check(revision>0), user_id uuid not null references auth.users(id) on delete cascade,
 context jsonb not null check(jsonb_typeof(context)='object'), values jsonb not null check(jsonb_typeof(values)='object'), recorded_at timestamptz not null default now(),
 primary key(id,revision)
);
create table public.internal_grade_requests (
 user_id uuid not null references auth.users(id) on delete cascade,request_id uuid not null,
 record_id uuid not null references public.internal_grade_records(id) on delete cascade,
 signature text not null,result_revision integer not null check(result_revision>0),primary key(user_id,request_id)
);
create table public.internal_grade_scenarios (
 id uuid primary key,user_id uuid not null references auth.users(id) on delete cascade,
 revision integer not null check(revision>0), assumptions jsonb not null check(jsonb_typeof(assumptions)='object'),created_at timestamptz not null default now()
);
-- Owner predicates and FK erasure paths need leading-key indexes. Tiny synthetic
-- fixtures prove index presence/correctness, not production latency or selectivity.
create index internal_grade_records_owner_idx on public.internal_grade_records(user_id,deleted,id);
create index internal_grade_revisions_owner_idx on public.internal_grade_revisions(user_id,id,revision);
create index internal_grade_requests_record_idx on public.internal_grade_requests(record_id);
create index internal_grade_scenarios_owner_idx on public.internal_grade_scenarios(user_id);
-- No duplicated metric table: derived RPC is the versioned metric projection.
do $$declare t text;begin foreach t in array array['internal_grade_records','internal_grade_revisions','internal_grade_requests','internal_grade_scenarios'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('create policy own_read on public.%I for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()))',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
end loop;end $$;
-- A pure validator; catalog selection/owner-linked replacement graph are checked in save.
create function public.internal_grade_validate(c jsonb,v jsonb) returns void language plpgsql immutable set search_path='' as $$
declare k text;n numeric;o jsonb;total numeric:=0;bins integer:=0;scheme text:=v->>'scheme';
 profile text:=coalesce(v->>'course_profile',case v->>'scheme' when 'achievement' then 'achievement_ae' when 'pass' then 'liberal_arts' when 'ungraded' then 'outside_school' else 'standard' end);
 completion text:=coalesce(v->>'completion_status','unknown');rc jsonb:=coalesce(nullif(v->'recording_context','null'::jsonb),'{}'::jsonb);
 delivery text:=coalesce(rc->>'delivery','regular');doc text:=coalesce(rc->>'document_kind','internal_report');
 evidence text:=nullif(trim(rc->>'exception_evidence'),'');
 begin
 if jsonb_typeof(c) is distinct from 'object' or jsonb_typeof(v) is distinct from 'object' then raise exception 'OBJECT_REQUIRED';end if;
 if not (c ?& array['entry_year','academic_year','grade','semester','school_office','school_code','curriculum']) then raise exception 'ACADEMIC_CONTEXT';end if;
 foreach k in array array['entry_year','academic_year','grade','semester'] loop
 if jsonb_typeof(c->k) is distinct from 'number' then raise exception 'ACADEMIC_CONTEXT';end if;
 n:=(c->>k)::numeric;if n<>trunc(n) then raise exception 'ACADEMIC_CONTEXT';end if;
 end loop;
 if (c->>'entry_year')::numeric not between 1900 and 2200 or (c->>'academic_year')::numeric not between 1900 and 2200 or (c->>'grade')::numeric not between 1 and 3 or (c->>'semester')::numeric not between 1 and 2 then raise exception 'ACADEMIC_CONTEXT';end if;
 foreach k in array array['school_office','school_code','curriculum'] loop
 if jsonb_typeof(c->k) is distinct from 'string' or coalesce(length(trim(c->>k)),0) not between 1 and 64 then raise exception 'ACADEMIC_CONTEXT';end if;end loop;
 if jsonb_typeof(v->'subject_name') is distinct from 'string' or coalesce(length(trim(v->>'subject_name')),0) not between 1 and 100 then raise exception 'SUBJECT_REQUIRED';end if;
 if v->>'ocr_provenance' is not null then
 o:=v->'ocr_provenance';
 if jsonb_typeof(o)<>'object' or not(o ?& array['source_sha256','source_row','engine_version','user_confirmed']) or (o-array['source_sha256','source_row','engine_version','user_confirmed'])<>'{}'::jsonb then raise exception 'OCR_PROVENANCE';end if;
 if jsonb_typeof(o->'source_sha256') is distinct from 'string' or o->>'source_sha256' !~* '^[0-9a-f]{64}$' or jsonb_typeof(o->'source_row') is distinct from 'string' or length(trim(o->>'source_row')) not between 1 and 100 or jsonb_typeof(o->'engine_version') is distinct from 'string' or length(trim(o->>'engine_version')) not between 1 and 100 or o->'user_confirmed' is distinct from 'true'::jsonb then raise exception 'OCR_PROVENANCE';end if;
 end if;
 if scheme is null or scheme not in ('rank5','rank9','achievement','pass','ungraded') then raise exception 'SCHEME';end if;
 if (c->>'academic_year')::numeric<(c->>'entry_year')::numeric then raise exception 'ACADEMIC_CONTEXT';end if;
 if c->>'curriculum' not in ('2015','2022') then raise exception 'UNSUPPORTED_CURRICULUM';end if;
 if jsonb_typeof(rc) is distinct from 'object' or delivery not in ('regular','joint','online','outside') or doc not in ('student_record','internal_report') then raise exception 'RECORDING_CONTEXT';end if;
 if rc->>'record_academic_year' is not null and (jsonb_typeof(rc->'record_academic_year')<>'number' or (rc->>'record_academic_year')::numeric<>(c->>'academic_year')::numeric) then raise exception 'RECORDING_CONTEXT';end if;
 foreach k in array array['exception_evidence','notes'] loop
 if rc->>k is not null and (jsonb_typeof(rc->k)<>'string' or length(rc->>k)>1000) then raise exception 'RECORDING_CONTEXT';end if;end loop;
 if ((c->>'entry_year')::numeric::int>=2025) is distinct from (c->>'curriculum'='2022') and evidence is null then raise exception 'COHORT_REVIEW_REQUIRED';end if;
 if (c->>'academic_year')::numeric::int<(case c->>'curriculum' when '2022' then 2025 else 2018 end) then raise exception 'RECORDING_YEAR_UNSUPPORTED';end if;
 if scheme='rank5' and c->>'curriculum'<>'2022' or scheme='rank9' and c->>'curriculum'<>'2015' then raise exception 'SCHEME_CONTEXT';end if;
 if not ((scheme in ('rank5','rank9') and profile='standard') or (scheme='achievement' and profile in ('achievement_ae','achievement_ac')) or (scheme='pass' and profile='liberal_arts') or (scheme='ungraded' and profile='outside_school')) then raise exception 'COURSE_PROFILE';end if;
 if v->>'category'='career' and c->>'curriculum'='2015' and scheme<>'achievement' then raise exception 'CAREER_ACHIEVEMENT_ONLY';end if;
 if (profile='achievement_ae' and c->>'curriculum'='2022' or delivery in ('joint','online')) and evidence is null then raise exception 'EXCEPTION_EVIDENCE_REQUIRED';end if;
 if delivery in ('joint','online') and scheme in ('rank5','rank9') then raise exception 'DELIVERY_RANK_NOT_RECORDED';end if;
 if delivery='outside' and profile<>'outside_school' or profile='outside_school' and delivery<>'outside' then raise exception 'COURSE_PROFILE';end if;
 if completion not in ('unknown','completed','not_taken','not_completed','retaken','substituted') then raise exception 'COMPLETION_STATUS';end if;
 if completion in ('retaken','substituted') and v->>'replaces_course_key' is null then raise exception 'REPLACEMENT_REQUIRED';end if;
 if v->>'replaces_course_key' is not null and completion not in ('retaken','substituted') then raise exception 'REPLACEMENT_STATUS';end if;
 if v->>'replaces_course_key' is not null and (jsonb_typeof(v->'replaces_course_key')<>'string' or v->>'replaces_course_key' !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') then raise exception 'REPLACEMENT_KEY';end if;
 if v->>'completion_mark' is not null and (scheme<>'pass' or v->>'completion_mark'<>'P' or completion in ('not_taken','not_completed')) then raise exception 'COMPLETION_MARK';end if;
 if (c->>'curriculum'='2022' or profile<>'standard') and v->>'stddev' is not null then raise exception 'FIELD_NOT_APPLICABLE';end if;
 if v->>'rank_grade' is not null then
 if jsonb_typeof(v->'rank_grade')<>'number' then raise exception 'GRADE_RANGE';end if;
 n:=(v->>'rank_grade')::numeric;if scheme not in ('rank5','rank9') or n<>trunc(n) or n<1 or n>(case when scheme='rank5' then 5 else 9 end) then raise exception 'GRADE_RANGE';end if;end if;
 foreach k in array array['credits','units','earned_credits','raw_score','maximum_score','mean','stddev'] loop
 if v->>k is not null then
 if jsonb_typeof(v->k)<>'number' then raise exception 'NUMERIC_RANGE';end if;
 n:=(v->>k)::numeric;if n<0 or n>100000 or n<>round(n,2) or (k in ('credits','units','maximum_score') and n=0) then raise exception 'NUMERIC_RANGE';end if;end if;end loop;
 if v->>'credits' is not null and v->>'units' is not null then raise exception 'WEIGHT_AMBIGUOUS';end if;
 if (v->>'earned_credits')::numeric>(v->>'credits')::numeric then raise exception 'EARNED_CREDITS_RANGE';end if;
 if (v->>'raw_score')::numeric>(v->>'maximum_score')::numeric then raise exception 'SCORE_RANGE';end if;
 if v->>'enrollment_count' is not null then
 if jsonb_typeof(v->'enrollment_count')<>'number' then raise exception 'ENROLLMENT_RANGE';end if;
 n:=(v->>'enrollment_count')::numeric;if n<>trunc(n) or n not between 1 and 100000 then raise exception 'ENROLLMENT_RANGE';end if;
 if c->>'curriculum'='2022' and n<=5 and scheme='rank5' and v->>'rank_grade' is null and evidence is null then raise exception 'EXCEPTION_EVIDENCE_REQUIRED';end if;end if;
 if v->>'achievement' is not null and (v->>'achievement' not in ('A','B','C','D','E') or profile='achievement_ac' and v->>'achievement' not in ('A','B','C')) then raise exception 'ACHIEVEMENT';end if;
 if profile in ('achievement_ac','liberal_arts','outside_school') then
 foreach k in array array['raw_score','maximum_score','mean','stddev','enrollment_count','rank_grade','achievement_distribution'] loop
 if v->>k is not null then raise exception 'FIELD_NOT_APPLICABLE';end if;end loop;
 end if;
 if profile in ('liberal_arts','outside_school') and v->>'achievement' is not null then raise exception 'FIELD_NOT_APPLICABLE';end if;
 if completion='not_taken' or completion='not_completed' and doc='student_record' then
 foreach k in array array['credits','units','earned_credits','raw_score','maximum_score','mean','stddev','enrollment_count','rank_grade','achievement','achievement_distribution','completion_mark'] loop
 if v->>k is not null then raise exception 'COMPLETION_FIELDS_NOT_RECORDED';end if;end loop;end if;
 if v->'achievement_distribution' is not null and v->'achievement_distribution'<>'null'::jsonb then
 if jsonb_typeof(v->'achievement_distribution')<>'object' then raise exception 'DISTRIBUTION';end if;
 for k in select jsonb_object_keys(v->'achievement_distribution') loop
 if k not in ('A','B','C','D','E') or jsonb_typeof(v->'achievement_distribution'->k) is distinct from 'number' then raise exception 'DISTRIBUTION';end if;
 n:=(v->'achievement_distribution'->>k)::numeric;
 if n not between 0 and 100 or n<>round(n,case when c->>'curriculum'='2022' then 1 else 2 end) then raise exception 'DISTRIBUTION';end if;
 total:=total+n;bins:=bins+1;end loop;
 if bins=0 then raise exception 'DISTRIBUTION';end if;
 if c->>'curriculum'='2022' then
 if bins=5 and abs(total-100)>0.25 or bins<5 and total>100.25 then raise exception 'DISTRIBUTION_TOTAL';end if;
 else if total<>100 then raise exception 'DISTRIBUTION_TOTAL';end if;end if;end if;
 if length(c::text)>4096 or length(v::text)>8192 then raise exception 'INPUT_TOO_LARGE';end if;
end $$;
create function public.internal_grade_save(p_id uuid,p_expected integer,p_request uuid,p_context jsonb,p_values jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();r public.internal_grade_records;receipt public.internal_grade_requests;sig text;result jsonb;old_context jsonb;target uuid;begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_id is null or p_request is null or p_expected is null or p_expected<0 then raise exception 'INVALID_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 if exists(select 1 from public.internal_grade_command_requests where user_id=u and request_id=p_request) then raise exception 'REQUEST_REUSED';end if;
 sig:=md5(jsonb_build_array('save',p_id,p_expected,p_context,p_values)::text);
 select * into receipt from public.internal_grade_requests where user_id=u and request_id=p_request;
 if found then
 if receipt.signature<>sig then raise exception 'REQUEST_REUSED';end if;
 select jsonb_build_object('id',id,'revision',revision,'context',context,'values',values) into result from public.internal_grade_revisions where id=receipt.record_id and revision=receipt.result_revision and user_id=u;
 if result is null then raise exception 'RECORD_DELETED';end if;return result;end if;
 perform public.internal_grade_validate(p_context,p_values);
 p_context:=p_context||jsonb_build_object('entry_year',(p_context->>'entry_year')::numeric::integer,'academic_year',(p_context->>'academic_year')::numeric::integer,'grade',(p_context->>'grade')::numeric::integer,'semester',(p_context->>'semester')::numeric::integer);
 if p_values->>'ocr_provenance' is not null then
 p_values:=jsonb_set(p_values,'{ocr_provenance}',(p_values->'ocr_provenance')||jsonb_build_object('source_sha256',lower(p_values->'ocr_provenance'->>'source_sha256'),'source_row',trim(p_values->'ocr_provenance'->>'source_row')));
 if exists(select 1 from public.internal_grade_records t join public.internal_grade_revisions tv on tv.id=t.id and tv.revision=t.revision where t.user_id=u and not t.deleted and t.id<>p_id and lower(tv.values->'ocr_provenance'->>'source_sha256')=p_values->'ocr_provenance'->>'source_sha256' and trim(tv.values->'ocr_provenance'->>'source_row')=p_values->'ocr_provenance'->>'source_row') then raise exception 'OCR_SOURCE_DUPLICATE';end if;
 end if;
 if not exists(select 1 from public.internal_assessment_scheme_revisions where scheme=p_values->>'scheme' and curriculum=p_context->>'curriculum' and revision=2) then raise exception 'SCHEME_UNAVAILABLE';end if;
 p_values:=p_values||jsonb_build_object('assessment_scheme_revision',2,
 'course_profile',coalesce(p_values->>'course_profile',case p_values->>'scheme' when 'achievement' then 'achievement_ae' when 'pass' then 'liberal_arts' when 'ungraded' then 'outside_school' else 'standard' end),
 'completion_status',coalesce(p_values->>'completion_status','unknown'),
 'recording_context',jsonb_build_object('document_kind','internal_report','delivery','regular','record_academic_year',p_context->'academic_year')||coalesce(nullif(p_values->'recording_context','null'::jsonb),'{}'::jsonb)||jsonb_build_object('document_kind',coalesce(p_values->'recording_context'->>'document_kind','internal_report'),'delivery',coalesce(p_values->'recording_context'->>'delivery','regular'),'record_academic_year',p_context->'academic_year'),
 'distribution_validation',case when p_values->>'achievement_distribution' is null then 'absent'
 when p_context->>'curriculum'='2022' and not (p_values->'achievement_distribution' ?& array['A','B','C','D','E']) then 'incomplete'
 when p_context->>'curriculum'='2022' then 'rounded_complete' else 'exact_total' end);
 if p_values->>'replaces_course_key' is not null then
 target:=(p_values->>'replaces_course_key')::uuid;
 p_values:=p_values||jsonb_build_object('replaces_course_key',target::text);
 if target=p_id or not exists(select 1 from public.internal_grade_records t join public.internal_grade_revisions tv on tv.id=t.id and tv.revision=t.revision where t.id=target and t.user_id=u and not t.deleted and tv.context->>'curriculum'=p_context->>'curriculum') then raise exception 'REPLACEMENT_SCOPE';end if;
 if exists(with recursive chain as (
 select target id union select (tv.values->>'replaces_course_key')::uuid from chain q join public.internal_grade_records t on t.id=q.id join public.internal_grade_revisions tv on tv.id=t.id and tv.revision=t.revision where tv.values->>'replaces_course_key' is not null
 ) select 1 from chain where id=p_id) then raise exception 'REPLACEMENT_CYCLE';end if;
 if exists(select 1 from public.internal_grade_records t join public.internal_grade_revisions tv on tv.id=t.id and tv.revision=t.revision where t.user_id=u and not t.deleted and t.id<>p_id and tv.values->>'replaces_course_key'=target::text) then raise exception 'REPLACEMENT_CONFLICT';end if;
 end if;
 -- A corrected target cannot silently invalidate an existing replacement scope.
 if exists(select 1 from public.internal_grade_records t join public.internal_grade_revisions tv on tv.id=t.id and tv.revision=t.revision where t.user_id=u and not t.deleted and t.id<>p_id and tv.values->>'replaces_course_key'=p_id::text and tv.context->>'curriculum'<>p_context->>'curriculum') then raise exception 'REPLACEMENT_SCOPE';end if;
 select * into r from public.internal_grade_records where id=p_id for update;
 if found then if r.user_id<>u then raise exception 'NOT_FOUND' using errcode='42501';end if;if r.deleted or r.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 select context into old_context from public.internal_grade_revisions where id=p_id and revision=r.revision;
 if (old_context->'academic_year',old_context->'grade',old_context->'semester') is distinct from (p_context->'academic_year',p_context->'grade',p_context->'semester') then raise exception 'TERM_IDENTITY_IMMUTABLE';end if;
 update public.internal_grade_records set revision=revision+1 where id=p_id;
 else if p_expected<>0 then raise exception 'REVISION_CONFLICT';end if;insert into public.internal_grade_records values(p_id,u,1,false);end if;
 insert into public.internal_grade_revisions values(p_id,p_expected+1,u,p_context,p_values,now());
 insert into public.internal_grade_requests values(u,p_request,p_id,sig,p_expected+1);
 return jsonb_build_object('id',p_id,'revision',p_expected+1,'context',p_context,'values',p_values);
end $$;
create function public.internal_grade_remove(p_id uuid,p_expected integer,p_request uuid) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();r public.internal_grade_records;receipt public.internal_grade_requests;sig text;begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_id is null or p_expected is null or p_expected<0 or p_request is null then raise exception 'INVALID_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 if exists(select 1 from public.internal_grade_command_requests where user_id=u and request_id=p_request) then raise exception 'REQUEST_REUSED';end if;sig:=md5(jsonb_build_array('delete',p_id,p_expected)::text);
 select * into receipt from public.internal_grade_requests where user_id=u and request_id=p_request;
 if found then if receipt.signature<>sig then raise exception 'REQUEST_REUSED';end if;return;end if;
 select * into r from public.internal_grade_records where id=p_id and user_id=u for update;
 if not found or r.deleted or r.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 delete from public.internal_grade_revisions where id=p_id;
 update public.internal_grade_records set revision=revision+1,deleted=true where id=p_id;
 insert into public.internal_grade_requests values(u,p_request,p_id,sig,p_expected+1);
end $$;
create function public.internal_grade_list() returns jsonb language sql stable security invoker set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',v.id,'revision',v.revision,'context',v.context,'values',v.values) order by v.context->>'academic_year',v.context->>'grade',v.context->>'semester',v.id),'[]'::jsonb)
 from public.internal_grade_revisions v join public.internal_grade_records r on r.id=v.id and r.revision=v.revision and not r.deleted
 where r.user_id=auth.uid() and public.account_service_allowed()
$$;
create function public.internal_grade_metrics() returns jsonb language sql stable security invoker set search_path='' as $$
 with current as(select v.* from public.internal_grade_revisions v join public.internal_grade_records r on r.id=v.id and r.revision=v.revision and not r.deleted where r.user_id=auth.uid() and public.account_service_allowed()),
 active as(select c.* from current c where coalesce(c.values->>'completion_status','unknown') not in ('not_taken','not_completed') and not exists(select 1 from current replacement where replacement.values->>'replaces_course_key'=c.id::text)),
 expanded as(select values->>'scheme' scheme,g,values from active cross join lateral unnest(array['overall','grade:'||(context->>'grade'),'term:'||(context->>'academic_year')||':'||(context->>'grade')||':'||(context->>'semester'),'subject:'||coalesce(values->>'subject_group','미분류'),case when values->>'subject_group' in ('국어','영어','수학','사회','과학') then 'major' end]) g where g is not null),
 totals as(select scheme,g,count(*) n,count(*) filter(where values->>'rank_grade' is not null and coalesce(values->>'credits',values->>'units') is not null) eligible,sum((values->>'credits')::numeric) credits,sum((values->>'units')::numeric) units,
 round(sum((values->>'rank_grade')::numeric*coalesce((values->>'credits')::numeric,(values->>'units')::numeric))/nullif(sum(coalesce((values->>'credits')::numeric,(values->>'units')::numeric)) filter(where values->>'rank_grade' is not null),0),2) avg from expanded group by scheme,g),
 ranked_terms as(select scheme,g,avg,eligible,n,
 row_number() over(partition by scheme order by split_part(g,':',2)::int desc,split_part(g,':',4)::int desc,split_part(g,':',3)::int desc) rn
 from totals where g like 'term:%' and scheme in ('rank5','rank9')),
 comparisons as(select scheme,jsonb_object_agg(rn::text,jsonb_build_object('academic_year',split_part(g,':',2)::int,'grade',split_part(g,':',3)::int,'semester',split_part(g,':',4)::int,'average',avg,'eligible_count',eligible,'missing_count',n-eligible)) terms from ranked_terms where rn<=2 group by scheme)
 select coalesce(jsonb_agg(jsonb_build_object('scheme',t.scheme,'group',g,'count',n,'eligible_count',eligible,'missing_count',n-eligible,'credits',coalesce(credits,0),'units',coalesce(units,0),'average',avg,'method','weighted_rank_v1')
 ||case when g='overall' then jsonb_build_object('latest_term',comparisons.terms->'1','prior_term',comparisons.terms->'2',
 'change',case when comparisons.terms->'1'->>'average' is not null and comparisons.terms->'2'->>'average' is not null and (comparisons.terms->'1'->>'missing_count')::int=0 and (comparisons.terms->'2'->>'missing_count')::int=0 then round((comparisons.terms->'1'->>'average')::numeric-(comparisons.terms->'2'->>'average')::numeric,2) end,
 'change_label','입력한 최근 두 학기 평균 차이') else '{}'::jsonb end order by t.scheme,g),'[]'::jsonb) from totals t left join comparisons on comparisons.scheme=t.scheme
$$;
revoke all on function public.internal_grade_validate(jsonb,jsonb) from public,anon,authenticated;
revoke all on function public.internal_grade_save(uuid,integer,uuid,jsonb,jsonb),public.internal_grade_remove(uuid,integer,uuid),public.internal_grade_list(),public.internal_grade_metrics() from public,anon;
grant execute on function public.internal_grade_save(uuid,integer,uuid,jsonb,jsonb),public.internal_grade_remove(uuid,integer,uuid),public.internal_grade_list(),public.internal_grade_metrics() to authenticated;
-- Atomic multi-course commands and one owner-scoped, unconfirmed working draft.
-- Receipts contain only hashes and result references, never grade/draft bodies.
create table public.internal_grade_command_requests (
 user_id uuid not null references auth.users(id) on delete cascade,
 request_id uuid not null, operation text not null check(operation in ('batch','draft_save','draft_remove')),
 signature text not null, result_manifest jsonb not null,
 primary key(user_id,request_id)
);
create table public.internal_grade_drafts (
 user_id uuid primary key references auth.users(id) on delete cascade,
 revision integer not null check(revision>0),
 payload jsonb check(payload is null or jsonb_typeof(payload)='object'),
 updated_at timestamptz not null default now()
);
do $$declare t text;begin foreach t in array array['internal_grade_command_requests','internal_grade_drafts'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('create policy own_read on public.%I for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()))',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
end loop;end $$;

create function public.internal_grade_save_batch(p_request uuid,p_items jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); receipt public.internal_grade_command_requests;sig text;
 item jsonb;answer jsonb;answers jsonb:='[]';manifest jsonb:='[]';row_result jsonb;child_request uuid;seen uuid[]:='{}';iid uuid;
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_request is null or jsonb_typeof(p_items) is distinct from 'array' then raise exception 'BATCH_ITEMS';end if;
 if jsonb_array_length(p_items) not between 1 and 100 then raise exception 'BATCH_SIZE';end if;
 if octet_length(p_items::text)>1048576 then raise exception 'INPUT_TOO_LARGE';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 sig:=encode(sha256(convert_to(jsonb_build_array('batch/v1',p_items)::text,'UTF8')),'hex');
 if exists(select 1 from public.internal_grade_requests where user_id=u and request_id=p_request) then raise exception 'REQUEST_REUSED';end if;
 select * into receipt from public.internal_grade_command_requests where user_id=u and request_id=p_request;
 if found then
 if receipt.operation<>'batch' or receipt.signature<>sig then raise exception 'REQUEST_REUSED';end if;
 for item in select value from jsonb_array_elements(receipt.result_manifest) loop
 select jsonb_build_object('id',id,'revision',revision,'context',context,'values',values) into row_result from public.internal_grade_revisions where id=(item->>'id')::uuid and revision=(item->>'revision')::integer and user_id=u;
 if row_result is null then raise exception 'RECORD_DELETED';end if;
 answers:=answers||jsonb_build_array(row_result);
 end loop;return answers;end if;
 -- Validate all item envelopes before performing any mutation.
 for item in select value from jsonb_array_elements(p_items) loop
 if jsonb_typeof(item) is distinct from 'object' or not(item ?& array['id','expected_revision','context','values']) or (item-array['id','expected_revision','context','values'])<>'{}'::jsonb then raise exception 'BATCH_ITEM';end if;
 if jsonb_typeof(item->'id') is distinct from 'string' or item->>'id' !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'BATCH_ITEM';end if;
 if jsonb_typeof(item->'expected_revision') is distinct from 'number' then raise exception 'BATCH_ITEM';end if;
 if (item->>'expected_revision')::numeric not between 0 and 2147483646 or (item->>'expected_revision')::numeric<>trunc((item->>'expected_revision')::numeric) then raise exception 'BATCH_ITEM';end if;
 iid:=(item->>'id')::uuid;
 if iid=any(seen) then raise exception 'BATCH_DUPLICATE_ID';end if;seen:=array_append(seen,iid);
 perform public.internal_grade_validate(item->'context',item->'values');
 -- Check the pre-mutation owner snapshot: a second parse may shift row labels.
 -- A new complete-file batch can contain many rows sharing the same new hash.
 if item->'values'->>'ocr_provenance' is not null
 and not exists(select 1 from public.internal_grade_records own where own.id=iid and own.user_id=u and not own.deleted)
 and exists(select 1 from public.internal_grade_records t join public.internal_grade_revisions tv on tv.id=t.id and tv.revision=t.revision where t.user_id=u and not t.deleted and lower(tv.values->'ocr_provenance'->>'source_sha256')=lower(item->'values'->'ocr_provenance'->>'source_sha256')) then raise exception 'OCR_SOURCE_DUPLICATE';end if;
 end loop;
 -- Existing save owns field semantics, CAS, ownership and immutable revisions.
 -- Input order is preserved. A new intra-batch replacement target precedes its dependent.
 for item in select value from jsonb_array_elements(p_items) loop
 child_request:=md5('internal_grade_batch/v1/'||u::text||'/'||p_request::text||'/'||(item->>'id')::uuid::text)::uuid;
 answer:=public.internal_grade_save((item->>'id')::uuid,(item->>'expected_revision')::numeric::integer,child_request,item->'context',item->'values');
 answers:=answers||jsonb_build_array(answer);
 manifest:=manifest||jsonb_build_array(jsonb_build_object('id',answer->'id','revision',answer->'revision'));
 end loop;
 insert into public.internal_grade_command_requests values(u,p_request,'batch',sig,manifest);
 return answers;
end $$;

create function public.internal_grade_draft_validate(p jsonb) returns void
language plpgsql immutable set search_path='' as $$
declare row jsonb; c jsonb;v jsonb;rc jsonb;o jsonb;k text;n numeric;seen uuid[]:='{}';iid uuid;
begin
 if jsonb_typeof(p) is distinct from 'object' or not(p ?& array['version','context','rows']) or (p-array['version','context','rows'])<>'{}'::jsonb or p->'version' is distinct from '1'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 if octet_length(p::text)>131072 then raise exception 'INPUT_TOO_LARGE';end if;
 c:=p->'context';
 if jsonb_typeof(c) is distinct from 'object' or (c-array['entry_year','academic_year','grade','semester','school_office','school_code','curriculum'])<>'{}'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 for k in select jsonb_object_keys(c) loop
 if c->>k is null then continue;end if;
 if k in ('entry_year','academic_year','grade','semester') then
 if jsonb_typeof(c->k)<>'number' then raise exception 'DRAFT_PAYLOAD';end if;
 n:=(c->>k)::numeric;if n<>trunc(n) or n not between 0 and 2200 then raise exception 'DRAFT_PAYLOAD';end if;
 else if jsonb_typeof(c->k)<>'string' or length(c->>k)>64 then raise exception 'DRAFT_PAYLOAD';end if;end if;
 end loop;
 if jsonb_typeof(p->'rows') is distinct from 'array' then raise exception 'DRAFT_PAYLOAD';end if;
 if jsonb_array_length(p->'rows')>100 then raise exception 'DRAFT_SIZE';end if;
 for row in select value from jsonb_array_elements(p->'rows') loop
 if jsonb_typeof(row) is distinct from 'object' or not(row ?& array['id','expected_revision','values']) or (row-array['id','expected_revision','values'])<>'{}'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 if jsonb_typeof(row->'id') is distinct from 'string' or row->>'id' !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'DRAFT_PAYLOAD';end if;
 iid:=(row->>'id')::uuid;if iid=any(seen) then raise exception 'BATCH_DUPLICATE_ID';end if;seen:=array_append(seen,iid);
 if jsonb_typeof(row->'expected_revision') is distinct from 'number' then raise exception 'DRAFT_PAYLOAD';end if;
 n:=(row->>'expected_revision')::numeric;if n<>trunc(n) or n not between 0 and 2147483646 then raise exception 'DRAFT_PAYLOAD';end if;
 v:=row->'values';
 if jsonb_typeof(v) is distinct from 'object' or (v-array['subject_name','subject_group','scheme','category','course_profile','completion_status','completion_mark','credits','units','earned_credits','raw_score','maximum_score','mean','stddev','rank_grade','enrollment_count','achievement','achievement_distribution','recording_context','replaces_course_key','ocr_provenance','assessment_scheme_revision','distribution_validation'])<>'{}'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 for k in select jsonb_object_keys(v) loop
 if v->>k is null then continue;end if;
 if k in ('credits','units','earned_credits','raw_score','maximum_score','mean','stddev','rank_grade','enrollment_count','assessment_scheme_revision') then
 if jsonb_typeof(v->k)<>'number' then raise exception 'DRAFT_PAYLOAD';end if;
 n:=(v->>k)::numeric;if n not between 0 and 100000 or n<>round(n,2) then raise exception 'DRAFT_PAYLOAD';end if;
 elsif k not in ('achievement_distribution','recording_context','ocr_provenance') then
 if jsonb_typeof(v->k)<>'string' or length(v->>k)>100 then raise exception 'DRAFT_PAYLOAD';end if;
 end if;
 end loop;
 if v->>'achievement_distribution' is not null then
 if jsonb_typeof(v->'achievement_distribution')<>'object' or (v->'achievement_distribution'-array['A','B','C','D','E'])<>'{}'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 for k in select jsonb_object_keys(v->'achievement_distribution') loop
 if v->'achievement_distribution'->>k is null then continue;end if;
 if jsonb_typeof(v->'achievement_distribution'->k)<>'number' then raise exception 'DRAFT_PAYLOAD';end if;
 n:=(v->'achievement_distribution'->>k)::numeric;if n not between 0 and 100 or n<>round(n,2) then raise exception 'DRAFT_PAYLOAD';end if;end loop;end if;
 if v->>'recording_context' is not null then
 rc:=v->'recording_context';
 if jsonb_typeof(rc)<>'object' or (rc-array['document_kind','delivery','record_academic_year','exception_evidence','notes'])<>'{}'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 for k in select jsonb_object_keys(rc) loop
 if rc->>k is null then continue;end if;
 if k='record_academic_year' then
 if jsonb_typeof(rc->k)<>'number' then raise exception 'DRAFT_PAYLOAD';end if;
 n:=(rc->>k)::numeric;if n<>trunc(n) or n not between 0 and 2200 then raise exception 'DRAFT_PAYLOAD';end if;
 else if jsonb_typeof(rc->k)<>'string' or length(rc->>k)>1000 then raise exception 'DRAFT_PAYLOAD';end if;end if;end loop;end if;
 if v->>'ocr_provenance' is not null then
 o:=v->'ocr_provenance';
 if jsonb_typeof(o)<>'object' or not(o ?& array['source_sha256','source_row','engine_version','user_confirmed']) or (o-array['source_sha256','source_row','engine_version','user_confirmed'])<>'{}'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 if jsonb_typeof(o->'source_sha256') is distinct from 'string' or o->>'source_sha256' !~* '^[0-9a-f]{64}$' or jsonb_typeof(o->'source_row') is distinct from 'string' or length(o->>'source_row') not between 1 and 100 or jsonb_typeof(o->'engine_version') is distinct from 'string' or length(o->>'engine_version') not between 1 and 100 or o->'user_confirmed' is distinct from 'true'::jsonb then raise exception 'DRAFT_PAYLOAD';end if;
 end if;
 end loop;
end $$;

create function public.internal_grade_draft_get() returns jsonb language sql stable security invoker set search_path='' as $$
 select coalesce((select jsonb_build_object('revision',revision,'payload',payload,'updated_at',updated_at) from public.internal_grade_drafts where user_id=auth.uid() and public.account_service_allowed()),jsonb_build_object('revision',0,'payload',null,'updated_at',null))
$$;

create function public.internal_grade_draft_save(p_request uuid,p_expected integer,p_payload jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();d public.internal_grade_drafts;receipt public.internal_grade_command_requests;sig text;
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_request is null or p_expected is null or p_expected not between 0 and 2147483646 then raise exception 'INVALID_REQUEST';end if;
 perform public.internal_grade_draft_validate(p_payload);
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 sig:=encode(sha256(convert_to(jsonb_build_array('draft_save/v1',p_expected,p_payload)::text,'UTF8')),'hex');
 if exists(select 1 from public.internal_grade_requests where user_id=u and request_id=p_request) then raise exception 'REQUEST_REUSED';end if;
 select * into receipt from public.internal_grade_command_requests where user_id=u and request_id=p_request;
 select * into d from public.internal_grade_drafts where user_id=u for update;
 if receipt.request_id is not null then
 if receipt.operation<>'draft_save' or receipt.signature<>sig then raise exception 'REQUEST_REUSED';end if;
 if d.payload is null then raise exception 'RECORD_DELETED';end if;
 if d.revision<>(receipt.result_manifest->>'revision')::integer then raise exception 'DRAFT_CHANGED';end if;
 return jsonb_build_object('revision',d.revision,'payload',d.payload,'updated_at',d.updated_at);end if;
 if coalesce(d.revision,0)<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 insert into public.internal_grade_drafts values(u,p_expected+1,p_payload,now()) on conflict(user_id) do update set revision=excluded.revision,payload=excluded.payload,updated_at=excluded.updated_at returning * into d;
 insert into public.internal_grade_command_requests values(u,p_request,'draft_save',sig,jsonb_build_object('revision',d.revision));
 return jsonb_build_object('revision',d.revision,'payload',d.payload,'updated_at',d.updated_at);
end $$;

create function public.internal_grade_draft_remove(p_request uuid,p_expected integer) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();d public.internal_grade_drafts;receipt public.internal_grade_command_requests;sig text;
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_request is null or p_expected is null or p_expected not between 0 and 2147483646 then raise exception 'INVALID_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 sig:=encode(sha256(convert_to(jsonb_build_array('draft_remove/v1',p_expected)::text,'UTF8')),'hex');
 if exists(select 1 from public.internal_grade_requests where user_id=u and request_id=p_request) then raise exception 'REQUEST_REUSED';end if;
 select * into receipt from public.internal_grade_command_requests where user_id=u and request_id=p_request;
 select * into d from public.internal_grade_drafts where user_id=u for update;
 if receipt.request_id is not null then
 if receipt.operation<>'draft_remove' or receipt.signature<>sig then raise exception 'REQUEST_REUSED';end if;
 -- A replay returns the delete result reference, never a subsequently created draft.
 return receipt.result_manifest;end if;
 if coalesce(d.revision,0)<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 insert into public.internal_grade_drafts values(u,p_expected+1,null,now()) on conflict(user_id) do update set revision=excluded.revision,payload=null,updated_at=excluded.updated_at returning * into d;
 insert into public.internal_grade_command_requests values(u,p_request,'draft_remove',sig,jsonb_build_object('revision',d.revision,'payload',null,'updated_at',d.updated_at));
 return jsonb_build_object('revision',d.revision,'payload',null,'updated_at',d.updated_at);
end $$;
revoke all on function public.internal_grade_draft_validate(jsonb) from public,anon,authenticated;
revoke all on function public.internal_grade_save_batch(uuid,jsonb),public.internal_grade_draft_get(),public.internal_grade_draft_save(uuid,integer,jsonb),public.internal_grade_draft_remove(uuid,integer) from public,anon;
grant execute on function public.internal_grade_save_batch(uuid,jsonb),public.internal_grade_draft_get(),public.internal_grade_draft_save(uuid,integer,jsonb),public.internal_grade_draft_remove(uuid,integer) to authenticated;


-- SOURCE: supabase/candidates/internal_admissions_phase1/candidate.sql
-- ISOLATED CANDIDATE; requires existing universities/student_target_universities and grade RPC.
-- No production installation is implied. Owner executes a separately reviewed migration.

create table public.internal_admissions_rule_catalog (
 id uuid primary key, university_id uuid not null references public.universities(id),
 metadata jsonb not null check(jsonb_typeof(metadata)='object' and metadata->>'id'=id::text and metadata->>'university_id'=university_id::text),
 active boolean not null default true, created_at timestamptz not null default now()
);
create table public.internal_admissions_goals (
 id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade,
 target_university_id uuid references public.student_target_universities(id) on delete set null,
 catalog_id uuid not null references public.internal_admissions_rule_catalog(id),
 revision integer not null check(revision>0), deleted boolean not null default false,
 created_at timestamptz not null default now()
);
create unique index internal_admissions_goal_active on public.internal_admissions_goals(user_id,catalog_id) where not deleted;
create index internal_admissions_goal_target on public.internal_admissions_goals(target_university_id);
create table public.internal_admissions_goal_revisions (
 id uuid not null references public.internal_admissions_goals(id) on delete cascade,
 revision integer not null, user_id uuid not null references auth.users(id) on delete cascade,
 target_university_id uuid not null, catalog_snapshot jsonb not null,
 recorded_at timestamptz not null default now(), primary key(id,revision)
);
create index internal_admissions_goal_revision_owner on public.internal_admissions_goal_revisions(user_id,id);
create table public.internal_admissions_goal_requests (
 user_id uuid not null references auth.users(id) on delete cascade, request_id uuid not null,
 goal_id uuid not null references public.internal_admissions_goals(id) on delete cascade,
 signature jsonb not null, result jsonb, primary key(user_id,request_id)
);
create index internal_admissions_goal_request_goal on public.internal_admissions_goal_requests(goal_id);
alter table public.internal_admissions_rule_catalog enable row level security;
create policy catalog_read on public.internal_admissions_rule_catalog for select to authenticated using(active and (select public.account_service_allowed()));
revoke all on public.internal_admissions_rule_catalog from public,anon,authenticated;
grant select on public.internal_admissions_rule_catalog to authenticated;
do $$declare t text;begin
 foreach t in array array['internal_admissions_goals','internal_admissions_goal_revisions','internal_admissions_goal_requests'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('create policy own_read on public.%I for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()))',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
 end loop;
end $$;
create function public.internal_admissions_catalog_immutable() returns trigger language plpgsql set search_path='' as $$begin
 if new.id<>old.id or new.university_id<>old.university_id or new.metadata<>old.metadata then raise exception 'CATALOG_IMMUTABLE_NEW_REVISION_REQUIRED';end if;
 return new;
end $$;
create trigger admissions_catalog_immutable before update on public.internal_admissions_rule_catalog for each row execute function public.internal_admissions_catalog_immutable();
create function public.internal_admissions_catalog() returns jsonb language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 return coalesce((select jsonb_agg(metadata order by id) from public.internal_admissions_rule_catalog where active),'[]'::jsonb);
end $$;
create function public.internal_admissions_goal_list() returns jsonb language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',g.id,'revision',g.revision,'target_university_id',g.target_university_id,'catalog_id',g.catalog_id,'catalog',r.catalog_snapshot) order by g.created_at,g.id)
 from public.internal_admissions_goals g join public.internal_admissions_goal_revisions r on r.id=g.id and r.revision=g.revision
 where g.user_id=auth.uid() and not g.deleted and g.target_university_id is not null),'[]'::jsonb);
end $$;
create function public.internal_admissions_goal_save(p_id uuid,p_expected integer,p_request uuid,p_catalog_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();g public.internal_admissions_goals%rowtype;q public.internal_admissions_goal_requests%rowtype;
 c public.internal_admissions_rule_catalog%rowtype;target uuid;rev integer;result jsonb;
 sig jsonb:=jsonb_build_object('operation','save','id',p_id,'expected',p_expected,'catalog_id',p_catalog_id);
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_id is null or p_request is null or p_catalog_id is null or p_expected is null or p_expected<0 then raise exception 'INVALID_REQUEST';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,43821));
 select * into q from public.internal_admissions_goal_requests where user_id=u and request_id=p_request;
 if found then
  if q.signature<>sig then raise exception 'REQUEST_REUSED';end if;
  if exists(select 1 from public.internal_admissions_goals where id=q.goal_id and (deleted or target_university_id is null)) then raise exception 'RECORD_DELETED';end if;
  return q.result;
 end if;
 select * into g from public.internal_admissions_goals where id=p_id for update;
 if found then
  if g.user_id<>u then raise exception 'REVISION_CONFLICT';end if;
  if g.deleted or g.target_university_id is null then raise exception 'RECORD_DELETED';end if;
  if g.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
  rev:=g.revision+1;
 else
  if p_expected<>0 then raise exception 'REVISION_CONFLICT';end if;
  rev:=1;
 end if;
 select * into c from public.internal_admissions_rule_catalog where id=p_catalog_id and active;
 if not found then raise exception 'CATALOG_NOT_FOUND';end if;
 if exists(select 1 from public.internal_admissions_goals where user_id=u and catalog_id=p_catalog_id and not deleted and id<>p_id) then raise exception 'GOAL_ALREADY_EXISTS';end if;
 lock table public.student_target_universities in share row exclusive mode;
 select id into target from public.student_target_universities where user_id=u and university_id=c.university_id and status='interested' order by created_at,id limit 1 for update;
 if target is null then
  if exists(select 1 from public.student_target_universities where user_id=u and university_id=c.university_id and admission_year is null and lower(btrim(coalesce(intended_division,'')))='') then raise exception 'INTEREST_IDENTITY_CONFLICT';end if;
  if (select count(distinct university_id) from public.student_target_universities where user_id=u and status='interested')>=5 then raise exception 'INTEREST_LIMIT';end if;
  insert into public.student_target_universities(id,user_id,university_id,status,source)
  values(gen_random_uuid(),u,c.university_id,'interested','my') returning id into target;
 end if;
 insert into public.internal_admissions_goals(id,user_id,target_university_id,catalog_id,revision) values(p_id,u,target,p_catalog_id,rev)
 on conflict(id) do update set target_university_id=excluded.target_university_id,catalog_id=excluded.catalog_id,revision=excluded.revision;
 insert into public.internal_admissions_goal_revisions(id,revision,user_id,target_university_id,catalog_snapshot) values(p_id,rev,u,target,c.metadata);
 result:=jsonb_build_object('id',p_id,'revision',rev,'target_university_id',target,'catalog_id',p_catalog_id,'catalog',c.metadata);
 insert into public.internal_admissions_goal_requests(user_id,request_id,goal_id,signature,result) values(u,p_request,p_id,sig,result);
 return result;
end $$;
create function public.internal_admissions_goal_remove(p_id uuid,p_expected integer,p_request uuid) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();g public.internal_admissions_goals%rowtype;q public.internal_admissions_goal_requests%rowtype;
 sig jsonb:=jsonb_build_object('operation','remove','id',p_id,'expected',p_expected);
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_id is null or p_request is null or p_expected is null or p_expected<1 then raise exception 'INVALID_REQUEST';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,43821));
 select * into q from public.internal_admissions_goal_requests where user_id=u and request_id=p_request;
 if found then
  if q.signature<>sig then raise exception 'REQUEST_REUSED';end if;return;
 end if;
 select * into g from public.internal_admissions_goals where id=p_id for update;
 if not found or g.user_id<>u then raise exception 'REVISION_CONFLICT';end if;
 if g.deleted or g.target_university_id is null then raise exception 'RECORD_DELETED';end if;
 if g.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 update public.internal_admissions_goals set deleted=true,revision=revision+1 where id=p_id;
 delete from public.internal_admissions_goal_revisions where id=p_id;
 update public.internal_admissions_goal_requests set result=null where goal_id=p_id;
 insert into public.internal_admissions_goal_requests(user_id,request_id,goal_id,signature,result) values(u,p_request,p_id,sig,null);
 -- Existing general university interest intentionally remains.
end $$;
-- Deleting a parent interest erases child goal snapshots but keeps an opaque tombstone
-- to prevent a delayed save replay from resurrecting the deleted decision.
create function public.internal_admissions_interest_erased() returns trigger language plpgsql security definer set search_path='' as $$begin
 update public.internal_admissions_goals set deleted=true,revision=revision+1 where target_university_id=old.id or (user_id=old.user_id and target_university_id is null and not deleted);
 delete from public.internal_admissions_goal_revisions where id in(select id from public.internal_admissions_goals where user_id=old.user_id and deleted);
 update public.internal_admissions_goal_requests set result=null where goal_id in(select id from public.internal_admissions_goals where user_id=old.user_id and deleted);
 return old;
end $$;
create trigger admissions_interest_erased after delete on public.student_target_universities for each row execute function public.internal_admissions_interest_erased();
revoke all on function public.internal_admissions_catalog(),public.internal_admissions_goal_list(),public.internal_admissions_goal_save(uuid,integer,uuid,uuid),public.internal_admissions_goal_remove(uuid,integer,uuid),public.internal_admissions_catalog_immutable(),public.internal_admissions_interest_erased() from public,anon,authenticated;
grant execute on function public.internal_admissions_catalog(),public.internal_admissions_goal_list(),public.internal_admissions_goal_save(uuid,integer,uuid,uuid),public.internal_admissions_goal_remove(uuid,integer,uuid) to authenticated;


-- SOURCE: supabase/candidates/internal_admissions_phase1/catalog_seed.sql
-- Official public document metadata only. This is not a production deployment.
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('90eb8d9d-b692-5cd1-8b22-d963e0802312','9076637b-d827-5bb6-8e4e-954bd2a05805','{"id": "90eb8d9d-b692-5cd1-8b22-d963e0802312", "key": "yonsei-seoul-2028-korean", "university_id": "9076637b-d827-5bb6-8e4e-954bd2a05805", "university_name": "연세대학교", "campus": "서울", "unit": "국어국문학과", "track": "학생부교과 추천형", "admission_year": 2028, "curriculum": "2022", "rank_scale": 5, "availability": "partial_component", "primary_component_id": "grade_a", "source": {"url": "https://www2.yonsei.ac.kr/entrance/plan/2028_plan.pdf", "title": "2028학년도 연세대학교 서울캠퍼스 입학전형 시행계획", "published_on": "2026-04", "revision": "rechecked-20261212", "sha256": "2bc7f42304374cba302285866697d9416f507e3d6a0d8dbf25a5274f8429b524", "asset_id": "0233ec9f-f7bd-5ee7-bc43-0bb49c71557d", "stage": "plan", "checked_on": "2026-12-12", "pdf_pages": [9, 15, 16], "final_guideline": false, "archived_relative": "yonsei-2028/2bc7f42304374cba302285866697d9416f507e3d6a0d8dbf25a5274f8429b524.pdf"}, "rule_revision": "track-a-20261212-v1", "scheme_revision_id": "167a9135-61e1-5a9f-a9be-268c92e7bf95"}'::jsonb);
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('9d4a37af-703e-5ee8-9241-d68540bfbb0d','9076637b-d827-5bb6-8e4e-954bd2a05805','{"id": "9d4a37af-703e-5ee8-9241-d68540bfbb0d", "key": "yonsei-mirae-2028-humanities", "university_id": "9076637b-d827-5bb6-8e4e-954bd2a05805", "university_name": "연세대학교", "campus": "미래", "unit": "자율융합계열(인문)", "track": "교과우수자(일반형)", "admission_year": 2028, "curriculum": "2022", "rank_scale": 5, "availability": "partial_component", "primary_component_id": "curricular", "source": {"url": "https://admission.yonsei.ac.kr/mirae/admission/data/2028_M_Plan.pdf", "title": "2028학년도 연세대학교 미래캠퍼스 입학전형 시행계획", "published_on": "2026-04", "revision": "20260331-plan-rechecked-20261212", "sha256": "4161400373b34e636d015deb2a3a1d585c23c9034771d5da156562b0e6dd0aa4", "asset_id": "6b757a14-6f38-5403-87ec-7cebc7593080", "stage": "plan", "checked_on": "2026-12-12", "pdf_pages": [11, 12], "final_guideline": false, "archived_relative": "yonsei-mirae-2028/4161400373b34e636d015deb2a3a1d585c23c9034771d5da156562b0e6dd0aa4.pdf"}, "rule_revision": "track-a-20261212-v1", "scheme_revision_id": "167a9135-61e1-5a9f-a9be-268c92e7bf95"}'::jsonb);
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('2c88f1f2-cde2-584a-8317-92be2fc74765','ffad67a6-107f-47b7-a1cb-ab61687ffb9f','{"id": "2c88f1f2-cde2-584a-8317-92be2fc74765", "key": "cau-seoul-2028-korean", "university_id": "ffad67a6-107f-47b7-a1cb-ab61687ffb9f", "university_name": "중앙대학교", "campus": "서울", "unit": "국어국문학과", "track": "학생부교과 지역균형", "admission_year": 2028, "curriculum": "2022", "rank_scale": 5, "availability": "csat_only", "primary_component_id": null, "source": {"url": "https://admission.cau.ac.kr/file/download.do?ofn=%EC%A4%91%EC%95%99%EB%8C%80%ED%95%99%EA%B5%90_2028%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%EC%8B%9C%ED%96%89%EA%B3%84%ED%9A%8D.pdf&sfn=20260818022402832_47171d4916a141a5a426c247d13ab456.pdf", "title": "2028학년도 중앙대학교 서울캠퍼스 입학전형 시행계획", "published_on": "2026-04-30", "revision": "notice-correction-20260713-file-20260818", "sha256": "35c125a6889ae50b1a9f87cef50b7e08b3618f2e7e4457fa41e2e58d934bc452", "asset_id": "9e4074ff-5b9c-594a-8feb-4612570a6a3a", "stage": "plan", "checked_on": "2026-12-12", "pdf_pages": [11, 15, 48], "final_guideline": false, "archived_relative": "cau-2028-current-plan/35c125a6889ae50b1a9f87cef50b7e08b3618f2e7e4457fa41e2e58d934bc452.pdf"}, "rule_revision": "track-a-20261212-v1", "scheme_revision_id": "167a9135-61e1-5a9f-a9be-268c92e7bf95"}'::jsonb);
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('eeb09f94-d719-5987-a1ca-9151067464ab','77fe30b2-f693-4612-a6d3-50e8be5c8f6c','{"id": "eeb09f94-d719-5987-a1ca-9151067464ab", "key": "konkuk-glocal-2028-business", "university_id": "77fe30b2-f693-4612-a6d3-50e8be5c8f6c", "university_name": "건국대학교", "campus": "GLOCAL", "unit": "경영학과", "track": "학생부교과 교과우수", "admission_year": 2028, "curriculum": "2022", "rank_scale": 5, "availability": "partial_component", "primary_component_id": "curricular", "component_max": "1000", "component_notice": "출결 가산점 반영 전 교과 점수예요. 전형 총점은 제공하지 않아요.", "csat_policy": "not_required", "source": {"url": "https://enter.kku.ac.kr/upload_data/mojib/20260429144549_68.pdf", "title": "2028학년도 건국대학교 GLOCAL캠퍼스 대학입학전형 시행계획", "published_on": "2026-04", "revision": "202604-plan-rechecked-20261212", "sha256": "b508dcbbcd2c36de2d5d4189b5ca31957dcfb5229cebe5a2ad4875c3bc3aa0d5", "asset_id": "ec7e5480-f9db-52c4-b06a-1602720514aa", "stage": "plan", "checked_on": "2026-12-12", "pdf_pages": [2, 4, 5, 40, 41], "final_guideline": false, "archived_relative": "konkuk-glocal-2028/b508dcbbcd2c36de2d5d4189b5ca31957dcfb5229cebe5a2ad4875c3bc3aa0d5.pdf"}, "rule_revision": "track-a-20261212-v2", "scheme_revision_id": "167a9135-61e1-5a9f-a9be-268c92e7bf95"}'::jsonb);
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('74327593-6ffd-5a81-97fd-19182e6dd3fd','a9e38cdc-9593-4c60-b8a6-698133f48518','{"id": "74327593-6ffd-5a81-97fd-19182e6dd3fd", "key": "gachon-2028-oriental-medicine-excellent", "university_id": "a9e38cdc-9593-4c60-b8a6-698133f48518", "university_name": "가천대학교", "campus": null, "scope_level": "university", "campus_display_label": "캠퍼스 미확인", "unit": "한의예과", "track": "학생부우수자", "admission_year": 2028, "curriculum": "2022", "rank_scale": 5, "availability": "partial_component", "primary_component_id": "curricular", "component_max": "100", "component_notice": "국어·수학·영어·과학의 등급 환산 평균이에요. 사회 교과와 학교폭력 감점·최종 총점은 포함하지 않아요.", "source": {"url": "https://www.adiga.kr/cmm/com/file/fileDown.do?fileId=00000000000000253105&fileSn=1&menuId=PCUVTINF2000&downLogYn=Y&unvCd=0000063&searchSyr=2028", "title": "2028학년도 가천대학교 대학입학전형 시행계획", "published_on": "2026-04-30", "revision": "university-plan-via-adiga-rechecked-20261212", "sha256": "a735d32da78778326a5e1eb3945f3078f2faaa9948738f10c11d034cac815bea", "asset_id": "36ca3efa-4926-58b0-bffd-78b4acb64bb5", "stage": "plan", "checked_on": "2026-12-12", "pdf_pages": [5, 6, 9, 12, 31], "final_guideline": false, "archived_relative": "gachon-2028-university-plan-adiga/a735d32da78778326a5e1eb3945f3078f2faaa9948738f10c11d034cac815bea.pdf"}, "rule_revision": "track-a-20261212-gachon-original-v1", "scheme_revision_id": "167a9135-61e1-5a9f-a9be-268c92e7bf95"}'::jsonb);
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('db5e5bfd-0cd7-54d2-a127-f6f7ab3c96c1','a9e38cdc-9593-4c60-b8a6-698133f48518','{"id": "db5e5bfd-0cd7-54d2-a127-f6f7ab3c96c1", "key": "gachon-2028-oriental-medicine-rural", "university_id": "a9e38cdc-9593-4c60-b8a6-698133f48518", "university_name": "가천대학교", "campus": null, "scope_level": "university", "campus_display_label": "캠퍼스 미확인", "unit": "한의예과", "track": "농어촌(교과)", "admission_year": 2028, "curriculum": "2022", "rank_scale": 5, "availability": "partial_component", "primary_component_id": "curricular", "component_max": "100", "component_notice": "국어·수학·영어·과학의 등급 환산 평균이에요. 사회 교과와 학교폭력 감점·최종 총점은 포함하지 않아요.", "source": {"url": "https://www.adiga.kr/cmm/com/file/fileDown.do?fileId=00000000000000253105&fileSn=1&menuId=PCUVTINF2000&downLogYn=Y&unvCd=0000063&searchSyr=2028", "title": "2028학년도 가천대학교 대학입학전형 시행계획", "published_on": "2026-04-30", "revision": "university-plan-via-adiga-rechecked-20261212", "sha256": "a735d32da78778326a5e1eb3945f3078f2faaa9948738f10c11d034cac815bea", "asset_id": "36ca3efa-4926-58b0-bffd-78b4acb64bb5", "stage": "plan", "checked_on": "2026-12-12", "pdf_pages": [5, 6, 9, 12, 31], "final_guideline": false, "archived_relative": "gachon-2028-university-plan-adiga/a735d32da78778326a5e1eb3945f3078f2faaa9948738f10c11d034cac815bea.pdf"}, "rule_revision": "track-a-20261212-gachon-original-v1", "scheme_revision_id": "167a9135-61e1-5a9f-a9be-268c92e7bf95"}'::jsonb);
insert into public.internal_admissions_rule_catalog(id,university_id,metadata) values('2ab8ab4f-173f-5b1f-84b2-12428e4e772a','bdae801b-e46e-449f-9211-0a440f8eb78d','{"id": "2ab8ab4f-173f-5b1f-84b2-12428e4e772a", "key": "dankook-jukjeon-2027-korean", "university_id": "bdae801b-e46e-449f-9211-0a440f8eb78d", "university_name": "단국대학교", "campus": "죽전", "unit": "국어국문학과", "track": "학생부교과 지역균형선발", "admission_year": 2027, "curriculum": "2015", "rank_scale": 9, "availability": "partial_component", "primary_component_id": "curricular", "component_max": "95", "component_rounding": "official_half_up_3_after_95_percent", "component_notice": "2024년 입학 재학생의 교과 95% 성분이에요. 출결 5%·학교폭력 감점·최종 총점은 포함하지 않아요.", "required_entry_year": 2024, "next_semester_supported": false, "source": {"url": "https://ipsi.dankook.ac.kr/bbs/filedown.php?bbsid=juk_paper&file_seq=6869", "title": "2027학년도 단국대학교 수시 모집요강", "published_on": "2026-05-29", "revision": "current-6869-rechecked-20261212", "sha256": "98d37a12f58ddc8d0d901a6284e0fee0a4ec275d383b4c7a7ebcb5aa347719cb", "asset_id": "b7eb80f1-9568-5c7e-837d-2501e65e4d9e", "stage": "final", "checked_on": "2026-12-12", "pdf_pages": [44, 82], "final_guideline": true, "archived_relative": "dankook-2027-pdf/98d37a12f58ddc8d0d901a6284e0fee0a4ec275d383b4c7a7ebcb5aa347719cb.pdf"}, "rule_revision": "track-a-20261212-dankook-v1", "scheme_revision_id": "5057e0ea-cdf8-597d-9783-21c20406e41b"}'::jsonb);


-- SOURCE: supabase/candidates/internal_admissions_phase1/scenario.sql
-- Isolated follow-up candidate. Install after admissions candidate.sql/catalog_seed.sql.
-- Typed Decision assumptions only; existing actual grade rows are never updated.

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


-- SOURCE: supabase/candidates/school_exams_phase1/candidate.sql
-- ISOLATED CANDIDATE ONLY: never a production migration.

-- Isolated-only guard replaced by explicit atomic release/OFF contract.
create table public.school_exam_uploads (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 request_id uuid not null, request_payload jsonb not null, metadata jsonb not null,
 material_role text not null check(material_role in ('question','answer','explanation')),
 revision integer not null default 1, supersedes uuid references public.school_exam_uploads(id) on delete set null,
 status text not null default 'uploading' check(status in ('uploading','quarantined','review_pending','approved','withdrawn')),
 rights_approved boolean not null default false, technical_approved boolean not null default false,
 synthetic boolean not null default false, created_at timestamptz not null default now(),
 unique(owner_id,request_id), check(jsonb_typeof(metadata)='object'),check(revision>0)
);
create table public.school_exam_assets (
 id uuid primary key default gen_random_uuid(), upload_id uuid not null references public.school_exam_uploads(id) on delete cascade,
 ordinal integer not null check(ordinal between 0 and 39), source_sha256 text not null check(source_sha256~'^[a-f0-9]{64}$'),
 mime text not null check(mime in ('image/jpeg','image/png','application/pdf')), byte_size integer not null check(byte_size between 1 and 20971520), page_count integer not null check(page_count between 1 and 40),
 private_path text not null unique, validated boolean not null default false,
 public_path text unique, public_sha256 text check(public_sha256~'^[a-f0-9]{64}$'),
 public_mime text check(public_mime in ('image/jpeg','image/png','application/pdf')),
 public_page_count integer check(public_page_count between 1 and 40),
 unique(upload_id,ordinal),unique(upload_id,source_sha256)
);
create table public.school_exam_erasure_jobs (
 bucket text not null, path text not null, requested_at timestamptz not null default now(),
 completed_at timestamptz, primary key(bucket,path)
);
alter table public.school_exam_erasure_jobs enable row level security;
revoke all on public.school_exam_erasure_jobs from public,anon,authenticated;
create function public.school_exam_queue_erasure()returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.school_exam_erasure_jobs(bucket,path)values('school-exam-private',old.private_path) on conflict do nothing;
 if old.public_path is not null then insert into public.school_exam_erasure_jobs(bucket,path)values('school-exam-public',old.public_path)on conflict do nothing;end if;
 return old;
end $$;
revoke all on function public.school_exam_queue_erasure()from public;
create trigger school_exam_asset_erasure before delete on public.school_exam_assets for each row execute function public.school_exam_queue_erasure();
create table public.school_exam_contribution_events (
 id uuid primary key default gen_random_uuid(), upload_id uuid not null references public.school_exam_uploads(id) on delete cascade,
 actor_id uuid references auth.users(id) on delete set null, event_type text not null, revision integer not null, recorded_at timestamptz not null default now(),
 unique(upload_id,event_type,revision)
);
alter table public.school_exam_uploads enable row level security;
alter table public.school_exam_assets enable row level security;
alter table public.school_exam_contribution_events enable row level security;
-- All client writes use bounded RPCs; raw source metadata never granted publicly.
revoke all on public.school_exam_uploads,public.school_exam_assets,public.school_exam_contribution_events from public,anon,authenticated;
create policy school_upload_owner on public.school_exam_uploads for select to authenticated using(owner_id=auth.uid() and public.account_service_allowed());
create policy school_asset_owner on public.school_exam_assets for select to authenticated using(exists(select 1 from public.school_exam_uploads u where u.id=upload_id and u.owner_id=auth.uid()) and public.account_service_allowed());
create policy school_contribution_owner on public.school_exam_contribution_events for select to authenticated using(actor_id=auth.uid() and public.account_service_allowed());
create index school_exam_search_idx on public.school_exam_uploads ((metadata->>'office_code'),(metadata->>'school_code'),(metadata->>'academic_year'),(metadata->>'grade'),(metadata->>'semester'));
create function public.school_exam_begin_upload(p_request uuid,p_metadata jsonb,p_role text,p_files jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u public.school_exam_uploads; f jsonb; paths jsonb; payload jsonb:=jsonb_build_object('metadata',p_metadata,'role',p_role,'files',p_files); v_id uuid:=gen_random_uuid(); old public.school_exam_uploads;
begin
 if auth.uid() is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED';end if;
 perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text||p_request::text,0));
 select * into u from public.school_exam_uploads where owner_id=auth.uid() and request_id=p_request;
 if found then
  if u.request_payload<>payload then raise exception 'IDEMPOTENCY_CONFLICT';end if;
 else
  if p_metadata is null or octet_length(p_metadata::text)>12000 or not(p_metadata ?& array['academic_year','grade','semester']) or p_request is null or jsonb_typeof(p_files) is distinct from 'array' or jsonb_array_length(p_files) not between 1 and 40 or p_role not in ('question','answer','explanation') then raise exception 'INVALID_INPUT';end if;
  if exists(select 1 from unnest(array['office_code','school_code','school_name','exam_name','subject','curriculum','exam_type']) k where length(trim(coalesce(p_metadata->>k,''))) not between 1 and 200) then raise exception 'INVALID_METADATA';end if;
  if coalesce((p_metadata->>'academic_year')::int,0) not between 2000 and 2200 or coalesce((p_metadata->>'grade')::int,0) not between 1 and 3 or coalesce((p_metadata->>'semester')::int,0) not between 1 and 2 or p_metadata->>'exam_type' not in ('midterm','final','performance','other') then raise exception 'INVALID_METADATA';end if;
  if (select sum((e->>'page_count')::int)>40 or sum((e->>'size')::bigint)>83886080 from jsonb_array_elements(p_files)e) then raise exception 'LIMIT';end if;
  if p_metadata ? 'supersedes' then
   select * into old from public.school_exam_uploads where id=(p_metadata->>'supersedes')::uuid and owner_id=auth.uid() for update;
   if not found or old.status='withdrawn' or old.revision is distinct from (p_metadata->>'expected_revision')::int then raise exception 'REVISION_CONFLICT';end if;
   if exists(select 1 from public.school_exam_uploads where supersedes=old.id)then raise exception 'REVISION_CONFLICT';end if;
  end if;
  insert into public.school_exam_uploads(id,owner_id,request_id,request_payload,metadata,material_role,supersedes,revision)values(v_id,auth.uid(),p_request,payload,p_metadata,p_role,old.id,coalesce(old.revision+1,1))returning * into u;
  for f in select * from jsonb_array_elements(p_files)loop
   insert into public.school_exam_assets(upload_id,ordinal,source_sha256,mime,byte_size,page_count,private_path)values(u.id,(f->>'ordinal')::int,f->>'hash',f->>'mime',(f->>'size')::int,(f->>'page_count')::int,auth.uid()::text||'/'||u.id::text||'/'||(f->>'hash'));
  end loop;
  insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(u.id,auth.uid(),'submitted',u.revision);
 end if;
 select jsonb_agg(private_path order by ordinal)into paths from public.school_exam_assets where upload_id=u.id;
 return jsonb_build_object('id',u.id,'paths',paths,'complete',u.status<>'uploading');
end $$;
create function public.school_exam_finish_upload(p_request uuid)returns void language plpgsql security definer set search_path='' as $$
declare u public.school_exam_uploads;
begin
 if auth.uid() is null or not public.account_service_allowed()then raise exception 'AUTH_REQUIRED';end if;
 select * into u from public.school_exam_uploads where owner_id=auth.uid() and request_id=p_request for update;
 if not found or u.status='withdrawn'then raise exception 'NOT_FOUND';end if;
 if exists(select 1 from public.school_exam_assets a where a.upload_id=u.id and not exists(select 1 from storage.objects o where o.bucket_id='school-exam-private' and o.name=a.private_path))then raise exception 'UPLOAD_INCOMPLETE';end if;
 -- Untrusted client hashes/page count are not technical approval. Trusted byte validator must attest.
 update public.school_exam_uploads set status='quarantined' where id=u.id and status='uploading';
end $$;
create function public.school_exam_search(p_filters jsonb default '{}',p_own boolean default false)returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if p_filters is null or jsonb_typeof(p_filters)<>'object' or exists(select 1 from jsonb_object_keys(p_filters)k where k not in ('office_code','school_code','school_name','academic_year','grade','semester','exam_type','subject')) then raise exception 'INVALID_FILTER';end if;
 if p_own and (auth.uid() is null or not public.account_service_allowed())then raise exception 'AUTH_REQUIRED';end if;
 return(select coalesce(jsonb_agg(x.row),'[]')from(select (select jsonb_object_agg(k,u.metadata->k) from unnest(array['office_code','school_code','school_name','academic_year','grade','semester','exam_type','exam_name','subject','curriculum','publisher','textbook','scope','exam_date'])k)||jsonb_build_object('id',u.id,'revision',u.revision,'status',u.status,'synthetic',u.synthetic,'material_role',u.material_role,'can_withdraw',p_own)row from public.school_exam_uploads u where
 (case when p_own then u.owner_id=auth.uid() else u.status='approved' and u.rights_approved and u.technical_approved and exists(select 1 from public.school_exam_assets a where a.upload_id=u.id and a.validated and a.public_path is not null and a.public_sha256 is not null and a.public_mime is not null and a.public_page_count is not null) end)
 and not exists(select 1 from jsonb_each_text(p_filters)f where f.value is not null and f.value<>'' and (case when f.key in ('school_name','subject') then position(lower(f.value) in lower(coalesce(u.metadata->>f.key,'')))=0 else (u.metadata->>f.key)is distinct from f.value end)) order by u.created_at desc,u.id limit 50)x);
end $$;
create function public.school_exam_files(p_id uuid)returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u public.school_exam_uploads; own boolean;
begin
 select * into u from public.school_exam_uploads where id=p_id;
 own:=u.owner_id=auth.uid() and public.account_service_allowed();
 if not found or u.status='withdrawn' or not(coalesce(own,false) or (u.status='approved' and u.technical_approved and u.rights_approved))then raise exception 'FORBIDDEN';end if;
 return(select coalesce(jsonb_agg(jsonb_build_object('bucket',case when own then 'school-exam-private'else 'school-exam-public'end,'path',case when own then private_path else public_path end,'sha256',case when own then source_sha256 else public_sha256 end,'mime',case when own then mime else public_mime end,'page_count',case when own then page_count else public_page_count end,'material_role',u.material_role)order by ordinal),'[]')from public.school_exam_assets where upload_id=p_id and (own or (validated and public_path is not null and public_sha256 is not null and public_mime is not null and public_page_count is not null)));
end $$;
create function public.school_exam_withdraw(p_id uuid,p_revision int)returns void language plpgsql security definer set search_path='' as $$
declare u public.school_exam_uploads;
begin
 if auth.uid() is null or not public.account_service_allowed()then raise exception 'AUTH_REQUIRED';end if;
 select * into u from public.school_exam_uploads where id=p_id and owner_id=auth.uid() for update;
 if not found then raise exception 'NOT_FOUND';end if;
 if u.status='withdrawn'then return;end if;
 if u.revision is distinct from p_revision then raise exception 'REVISION_CONFLICT';end if;
 update public.school_exam_uploads set status='withdrawn',rights_approved=false,revision=revision+1 where id=p_id;
 insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(p_id,auth.uid(),'withdrawn',u.revision+1);
 insert into public.school_exam_erasure_jobs(bucket,path) select 'school-exam-private',private_path from public.school_exam_assets where upload_id=p_id on conflict do nothing;
 insert into public.school_exam_erasure_jobs(bucket,path) select 'school-exam-public',public_path from public.school_exam_assets where upload_id=p_id and public_path is not null on conflict do nothing;
end $$;
revoke all on function public.school_exam_begin_upload(uuid,jsonb,text,jsonb),public.school_exam_finish_upload(uuid),public.school_exam_withdraw(uuid,int),public.school_exam_search(jsonb,boolean),public.school_exam_files(uuid) from public;
grant execute on function public.school_exam_begin_upload(uuid,jsonb,text,jsonb),public.school_exam_finish_upload(uuid),public.school_exam_withdraw(uuid,int) to authenticated;
grant execute on function public.school_exam_search(jsonb,boolean),public.school_exam_files(uuid) to authenticated,anon;
-- Private buckets even for reviewed derivatives: withdrawals are checked per download.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)values('school-exam-private','school-exam-private',false,20971520,array['image/jpeg','image/png','application/pdf']),('school-exam-public','school-exam-public',false,20971520,array['image/jpeg','image/png','application/pdf']);
create function public.school_exam_object_allowed(p_path text,p_write boolean,p_public boolean)returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.school_exam_assets a join public.school_exam_uploads u on u.id=a.upload_id where
 case when p_public then not p_write and a.public_path=p_path and a.validated and a.public_sha256 is not null and a.public_mime is not null and a.public_page_count is not null and u.status='approved' and u.technical_approved and u.rights_approved
 else a.private_path=p_path and u.owner_id=auth.uid() and public.account_service_allowed() and (case when p_write then u.status='uploading' else u.status<>'withdrawn' end) end)
$$;
revoke all on function public.school_exam_object_allowed(text,boolean,boolean)from public;
grant execute on function public.school_exam_object_allowed(text,boolean,boolean)to anon,authenticated;
create policy school_source_insert on storage.objects for insert to authenticated with check(bucket_id='school-exam-private' and public.school_exam_object_allowed(name,true,false));
create policy school_source_read on storage.objects for select to authenticated using(bucket_id='school-exam-private' and public.school_exam_object_allowed(name,false,false));
create policy school_derivative_read on storage.objects for select to anon,authenticated using(bucket_id='school-exam-public' and public.school_exam_object_allowed(name,false,true));


-- SOURCE: supabase/candidates/internal_lab_release_20261212/runtime_controls.sql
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


-- Initial-install / OFF-state verification; metadata only, no student rows.
do $$
declare r record;
begin
 if exists(select 1 from internal_lab_release.features where enabled) then raise exception 'EXPECTED_ALL_FEATURES_OFF';end if;
 if (select count(*) from internal_lab_release.features)<>5 then raise exception 'CAPABILITY_MANIFEST_MISMATCH';end if;
 for r in select p.oid,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and internal_lab_release.feature_for(p.proname) is not null and p.proname<>'school_exam_object_allowed' loop
  if has_function_privilege('anon',r.oid,'EXECUTE') or has_function_privilege('authenticated',r.oid,'EXECUTE') then raise exception 'OFF_RPC_STILL_EXECUTABLE: %',r.proname;end if;
 end loop;
 for r in select c.oid,c.relname,c.relrowsecurity from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and internal_lab_release.feature_for(c.relname) is not null loop
  if not r.relrowsecurity then raise exception 'LAB_RLS_MISSING: %',r.relname;end if;
  if has_table_privilege('authenticated',r.oid,'SELECT,INSERT,UPDATE,DELETE') or has_table_privilege('anon',r.oid,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'OFF_TABLE_STILL_ACCESSIBLE: %',r.relname;end if;
 end loop;
 if (select count(*) from storage.buckets where id in ('school-exam-private','school-exam-public') and not public and file_size_limit=20971520)<>2 then raise exception 'PRIVATE_BUCKET_INVARIANT';end if;
 if not exists(select 1 from pg_policy where polname='internal_lab_storage_release_gate' and not polpermissive and polrelid='storage.objects'::regclass) then raise exception 'STORAGE_RESTRICTIVE_GATE_MISSING';end if;
end $$;
select public.internal_lab_capabilities();


commit;
