-- ISOLATED CANDIDATE. No production installation authorized.
begin;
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

commit;
