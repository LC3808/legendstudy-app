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
 revision integer not null, user_id uuid not null references auth.users(id) on delete cascade,
 context jsonb not null, values jsonb not null, recorded_at timestamptz not null default now(),
 primary key(id,revision)
);
create table public.internal_grade_requests (
 user_id uuid not null references auth.users(id) on delete cascade,request_id uuid not null,
 record_id uuid not null references public.internal_grade_records(id) on delete cascade,
 signature text not null,result_revision integer not null,primary key(user_id,request_id)
);
create table public.internal_grade_scenarios (
 id uuid primary key,user_id uuid not null references auth.users(id) on delete cascade,
 revision integer not null, assumptions jsonb not null,created_at timestamptz not null default now()
);
-- No duplicated metric table: derived RPC is the versioned metric projection.
do $$declare t text;begin foreach t in array array['internal_grade_records','internal_grade_revisions','internal_grade_requests','internal_grade_scenarios'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('create policy own_read on public.%I for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()))',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
end loop;end $$;
create function public.internal_grade_validate(c jsonb,v jsonb) returns void language plpgsql immutable set search_path='' as $$
declare k text;n numeric;scheme text:=v->>'scheme';begin
 if jsonb_typeof(c)<>'object' or jsonb_typeof(v)<>'object' then raise exception 'OBJECT_REQUIRED';end if;
 if not (c ?& array['entry_year','academic_year','grade','semester','school_office','school_code','curriculum']) then raise exception 'ACADEMIC_CONTEXT';end if;
 foreach k in array array['entry_year','academic_year','grade','semester'] loop
 n:=(c->>k)::numeric;if n is null or n<>trunc(n) or n::text in ('NaN','Infinity','-Infinity') then raise exception 'ACADEMIC_CONTEXT';end if;
 end loop;
 if (c->>'entry_year')::int not between 1900 and 2200 or (c->>'academic_year')::int not between 1900 and 2200 or (c->>'grade')::int not between 1 and 3 or (c->>'semester')::int not between 1 and 2 then raise exception 'ACADEMIC_CONTEXT';end if;
 foreach k in array array['school_office','school_code','curriculum'] loop if coalesce(length(trim(c->>k)),0) not between 1 and 64 then raise exception 'ACADEMIC_CONTEXT';end if;end loop;
 if coalesce(length(trim(v->>'subject_name')),0) not between 1 and 100 then raise exception 'SUBJECT_REQUIRED';end if;
 if scheme is null or scheme not in ('rank5','rank9','achievement') then raise exception 'SCHEME';end if;
 if c->>'curriculum' not in ('2015','2022') then raise exception 'UNSUPPORTED_CURRICULUM';end if;
 if ((c->>'entry_year')::int>=2025) is distinct from (c->>'curriculum'='2022') then raise exception 'COHORT_REVIEW_REQUIRED';end if;
 if scheme='rank5' and c->>'curriculum'<>'2022' or scheme='rank9' and c->>'curriculum'<>'2015' then raise exception 'SCHEME_CONTEXT';end if;
 if v->>'category'='career' and c->>'curriculum'='2015' and scheme<>'achievement' then raise exception 'CAREER_ACHIEVEMENT_ONLY';end if;
 if (c->>'curriculum'='2022' or scheme='achievement') and v->>'stddev' is not null then raise exception 'FIELD_NOT_APPLICABLE';end if;
 if v->>'rank_grade' is not null then n:=(v->>'rank_grade')::numeric;if scheme='achievement' or n<>trunc(n) or n<1 or n>(case when scheme='rank5' then 5 else 9 end) then raise exception 'GRADE_RANGE';end if;end if;
 foreach k in array array['credits','units','raw_score','maximum_score','mean','stddev'] loop
 if v->>k is not null then n:=(v->>k)::numeric;if n::text in ('NaN','Infinity','-Infinity') or n<0 or n>100000 or n<>round(n,2) or (k in ('credits','units','maximum_score') and n=0) then raise exception 'NUMERIC_RANGE';end if;end if;
 end loop;
 if v->>'credits' is not null and v->>'units' is not null then raise exception 'WEIGHT_AMBIGUOUS';end if;
 if (v->>'raw_score')::numeric>(v->>'maximum_score')::numeric then raise exception 'SCORE_RANGE';end if;
 if v->>'enrollment_count' is not null then n:=(v->>'enrollment_count')::numeric;if n<>trunc(n) or n not between 1 and 100000 then raise exception 'ENROLLMENT_RANGE';end if;end if;
 if v->>'achievement' is not null and v->>'achievement' not in ('A','B','C','D','E','P') then raise exception 'ACHIEVEMENT';end if;
 if v->'achievement_distribution' is not null and v->'achievement_distribution'<>'null'::jsonb then
 if jsonb_typeof(v->'achievement_distribution')<>'object' then raise exception 'DISTRIBUTION';end if;
 n:=0;for k in select jsonb_object_keys(v->'achievement_distribution') loop
 if k not in ('A','B','C','D','E') or jsonb_typeof(v->'achievement_distribution'->k) is distinct from 'number' then raise exception 'DISTRIBUTION';end if;
 if (v->'achievement_distribution'->>k)::numeric not between 0 and 100 then raise exception 'DISTRIBUTION';end if;
 n:=n+(v->'achievement_distribution'->>k)::numeric;end loop;
 if n is null or n<>100 then raise exception 'DISTRIBUTION_TOTAL';end if;end if;
 if length(c::text)>4096 or length(v::text)>8192 then raise exception 'INPUT_TOO_LARGE';end if;
end $$;
create function public.internal_grade_save(p_id uuid,p_expected integer,p_request uuid,p_context jsonb,p_values jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();r public.internal_grade_records;receipt public.internal_grade_requests;sig text;result jsonb;begin
 if u is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_id is null or p_request is null or p_expected is null or p_expected<0 then raise exception 'INVALID_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 sig:=md5(jsonb_build_array('save',p_id,p_expected,p_context,p_values)::text);
 select * into receipt from public.internal_grade_requests where user_id=u and request_id=p_request;
 if found then
 if receipt.signature<>sig then raise exception 'REQUEST_REUSED';end if;
 select jsonb_build_object('id',id,'revision',revision,'context',context,'values',values) into result from public.internal_grade_revisions where id=receipt.record_id and revision=receipt.result_revision and user_id=u;
 if result is null then raise exception 'RECORD_DELETED';end if;return result;end if;
 perform public.internal_grade_validate(p_context,p_values);
 if not exists(select 1 from public.internal_assessment_scheme_revisions where scheme=p_values->>'scheme' and curriculum=p_context->>'curriculum' and revision=1) then raise exception 'SCHEME_UNAVAILABLE';end if;
 p_values:=p_values||jsonb_build_object('assessment_scheme_revision',1);
 select * into r from public.internal_grade_records where id=p_id for update;
 if found then if r.user_id<>u then raise exception 'NOT_FOUND' using errcode='42501';end if;if r.deleted or r.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 update public.internal_grade_records set revision=revision+1 where id=p_id;
 else if p_expected<>0 then raise exception 'REVISION_CONFLICT';end if;insert into public.internal_grade_records values(p_id,u,1,false);end if;
 insert into public.internal_grade_revisions values(p_id,p_expected+1,u,p_context,p_values,now());
 insert into public.internal_grade_requests values(u,p_request,p_id,sig,p_expected+1);
 return jsonb_build_object('id',p_id,'revision',p_expected+1,'context',p_context,'values',p_values);
end $$;
create function public.internal_grade_remove(p_id uuid,p_expected integer,p_request uuid) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();r public.internal_grade_records;receipt public.internal_grade_requests;sig text;begin
 if u is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_id is null or p_expected is null or p_request is null then raise exception 'INVALID_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));sig:=md5(jsonb_build_array('delete',p_id,p_expected)::text);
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
 expanded as(select values->>'scheme' scheme,g,values from current cross join lateral unnest(array['overall','grade:'||(context->>'grade'),'term:'||(context->>'academic_year')||':'||(context->>'grade')||':'||(context->>'semester'),'subject:'||coalesce(values->>'subject_group','미분류'),case when values->>'subject_group' in ('국어','영어','수학','사회','과학') then 'major' end]) g where g is not null),
 totals as(select scheme,g,count(*) n,count(*) filter(where values->>'rank_grade' is not null and coalesce(values->>'credits',values->>'units') is not null) eligible,sum((values->>'credits')::numeric) credits,sum((values->>'units')::numeric) units,
 round(sum((values->>'rank_grade')::numeric*coalesce((values->>'credits')::numeric,(values->>'units')::numeric))/nullif(sum(coalesce((values->>'credits')::numeric,(values->>'units')::numeric)) filter(where values->>'rank_grade' is not null),0),2) avg from expanded group by scheme,g)
 select coalesce(jsonb_agg(jsonb_build_object('scheme',scheme,'group',g,'count',n,'eligible_count',eligible,'missing_count',n-eligible,'credits',coalesce(credits,0),'units',coalesce(units,0),'average',avg,'method','weighted_rank_v1') order by scheme,g),'[]'::jsonb) from totals
$$;
revoke all on function public.internal_grade_validate(jsonb,jsonb) from public,anon,authenticated;
revoke all on function public.internal_grade_save(uuid,integer,uuid,jsonb,jsonb),public.internal_grade_remove(uuid,integer,uuid),public.internal_grade_list(),public.internal_grade_metrics() from public,anon;
grant execute on function public.internal_grade_save(uuid,integer,uuid,jsonb,jsonb),public.internal_grade_remove(uuid,integer,uuid),public.internal_grade_list(),public.internal_grade_metrics() to authenticated;
commit;
