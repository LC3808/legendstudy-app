-- Candidate only. Apply after mock_result_snapshots; never changes source attempt totals.
begin;
create table public.mock_grade_feature_control(singleton boolean primary key default true check(singleton),policy_enabled boolean not null default false,decimal_enabled boolean not null default false);
insert into public.mock_grade_feature_control(singleton) values(true);
alter table public.mock_grade_feature_control enable row level security;
revoke all on public.mock_grade_feature_control from public,anon,authenticated,service_role;
-- Allow preserving a separately verified report grade; no report-entry writer is added.
alter table public.mock_exam_result_snapshots drop constraint mock_exam_result_snapshots_actual_grade_check;
alter table public.mock_exam_result_snapshots add constraint mock_exam_result_snapshots_actual_grade_check check(actual_grade between 1 and 9);
create table public.mock_grade_policies (
 id uuid primary key,answer_key_version_id uuid not null references public.answer_key_versions(id) on delete restrict,
 version integer not null check(version>0),evidence_tier text not null check(evidence_tier in('A','B','C','D')),
 grade_count integer not null check(grade_count between 2 and 9),
 lower_bounds numeric[] not null,upper_bounds numeric[] not null,
 method_version text not null,model_version text,confidence jsonb,source jsonb not null,
 scope jsonb not null,verified_at timestamptz not null,
 status text not null default 'draft' check(status in('draft','published','withdrawn')),is_current boolean not null default false,
 created_at timestamptz not null default now(),
 unique(answer_key_version_id,evidence_tier,version),
 check(not is_current or status='published'),
 check(cardinality(lower_bounds)=grade_count-1 and cardinality(upper_bounds)=grade_count-1),
 check((evidence_tier='D')=(model_version is not null)),
 check(jsonb_typeof(source)='object' and jsonb_typeof(scope)='object')
);
create unique index mock_grade_policy_current on public.mock_grade_policies(answer_key_version_id,evidence_tier) where is_current;
alter table public.mock_grade_policies enable row level security;
revoke all on public.mock_grade_policies from public,anon,authenticated,service_role;

create function public.guard_mock_grade_policy() returns trigger language plpgsql set search_path='' as $$
declare k public.answer_key_versions;e public.exams;s public.exam_subjects;expected jsonb;
begin
 if tg_op='DELETE' then raise exception 'GRADE_POLICY_IMMUTABLE';end if;
 if tg_op='UPDATE' and old.status in('published','withdrawn') and ((to_jsonb(new)-'status'-'is_current') is distinct from(to_jsonb(old)-'status'-'is_current') or new.status='draft') then raise exception 'GRADE_POLICY_IMMUTABLE';end if;
 select * into strict k from public.answer_key_versions where id=new.answer_key_version_id;
 select * into strict e from public.exams where content_item_id=k.content_item_id;
 select * into strict s from public.exam_subjects where id=k.exam_subject_id;
 expected:=jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,'paper_variant',k.paper_variant,'max_score',k.max_score);
 if new.scope is distinct from expected then raise exception 'GRADE_POLICY_SCOPE_MISMATCH';end if;
 for i in 1..new.grade_count-1 loop
  if new.lower_bounds[i] is null or new.upper_bounds[i] is null or new.lower_bounds[i]<0 or new.upper_bounds[i]>k.max_score
   or new.lower_bounds[i]>new.upper_bounds[i] or (i>1 and(new.lower_bounds[i]>new.lower_bounds[i-1] or new.upper_bounds[i]>new.upper_bounds[i-1]))
   or scale(new.lower_bounds[i])>3 or scale(new.upper_bounds[i])>3 then raise exception 'INVALID_POLICY_BOUNDARIES';end if;
 end loop;
 if new.evidence_tier in('A','B') and new.lower_bounds<>new.upper_bounds then raise exception 'OFFICIAL_POLICY_REQUIRES_EXACT_BOUNDARIES';end if;
 if new.source->>'url' is null or new.source->>'url' !~ '^https://' or new.source->>'sha256' !~ '^[0-9a-f]{64}$' or new.source->>'sha256' is null then raise exception 'POLICY_SOURCE_REQUIRED';end if;
 if new.evidence_tier='D' and (new.confidence is null or coalesce((new.source->>'backtest_passed')::boolean,false)=false) then raise exception 'MODEL_VALIDATION_REQUIRED';end if;
 return new;
end $$;
revoke all on function public.guard_mock_grade_policy() from public,anon,authenticated,service_role;
create trigger mock_grade_policy_guard before insert or update or delete on public.mock_grade_policies for each row execute function public.guard_mock_grade_policy();

create table public.mock_grade_derivations (
 id uuid primary key default gen_random_uuid(),attempt_id uuid not null references public.mock_exam_attempts(id) on delete cascade,
 revision integer not null check(revision>0),policy_id uuid references public.mock_grade_policies(id) on delete restrict,
 evidence_tier text not null check(evidence_tier in('A','B','C','D','E')),
 grade_kind text not null check(grade_kind in('confirmed','estimated','unavailable')),
 grade_best smallint,grade_worst smallint,grade_count integer not null check(grade_count between 2 and 9),
 basis jsonb not null,input_fingerprint text not null,calculated_at timestamptz not null default now(),
 reason text not null check(reason in('initial','recalculation','backfill')),
 unique(attempt_id,revision),
 check((grade_kind='unavailable' and grade_best is null and grade_worst is null)or(grade_kind<>'unavailable' and grade_best between 1 and grade_count and grade_worst between grade_best and grade_count))
);
create index mock_grade_derivation_latest on public.mock_grade_derivations(attempt_id,revision desc);
alter table public.mock_grade_derivations enable row level security;
revoke all on public.mock_grade_derivations from public,anon,authenticated,service_role;
create function public.guard_mock_grade_derivation() returns trigger language plpgsql set search_path='' as $$begin raise exception 'GRADE_DERIVATION_IMMUTABLE';end$$;
revoke all on function public.guard_mock_grade_derivation() from public,anon,authenticated,service_role;
create trigger mock_grade_derivation_immutable before update on public.mock_grade_derivations for each row execute function public.guard_mock_grade_derivation();

-- Preserve every policy activation/withdrawal transition without mutating historical evidence.
create table public.mock_grade_policy_events(id bigint generated always as identity primary key,policy_id uuid not null references public.mock_grade_policies(id),old_status text,new_status text not null,old_current boolean,new_current boolean not null,changed_at timestamptz not null default now(),executor text not null default session_user);
alter table public.mock_grade_policy_events enable row level security;
revoke all on public.mock_grade_policy_events from public,anon,authenticated,service_role;
create trigger mock_grade_policy_event_immutable before update or delete on public.mock_grade_policy_events for each row execute function public.guard_mock_grade_derivation();
create function public.capture_mock_grade_policy_event() returns trigger language plpgsql security definer set search_path='' as $$begin
 if tg_op='INSERT' or (new.status,new.is_current) is distinct from (old.status,old.is_current) then
 insert into public.mock_grade_policy_events(policy_id,old_status,new_status,old_current,new_current) values(new.id,case when tg_op='UPDATE' then old.status end,new.status,case when tg_op='UPDATE' then old.is_current end,new.is_current);end if;return null;end$$;
revoke all on function public.capture_mock_grade_policy_event() from public,anon,authenticated,service_role;
create trigger mock_grade_policy_event after insert or update on public.mock_grade_policies for each row execute function public.capture_mock_grade_policy_event();

-- Read-only, privileged preview. No page-entry recalculation and no writes in dry-run.
create function public.preview_mock_grade(p_attempt_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare s public.mock_exam_result_snapshots;p public.mock_grade_policies;tier text:='E';kind text:='unavailable';
 best int;worst int;cnt int:=9;basis jsonb:='{}';policy uuid;legacy_priority int:=5;
begin
 select * into s from public.mock_exam_result_snapshots where attempt_id=p_attempt_id;
 if not found then raise exception 'RESULT_SNAPSHOT_REQUIRED';end if;
 if s.grade_kind<>'unavailable' then
  tier:=case when s.grade_kind='confirmed' then case when (s.grade_basis->>'assessment_method'='absolute' or s.grade_basis->>'method'='raw_absolute' or (jsonb_array_length(coalesce(s.grade_basis->'references','[]'))=8 and not exists(select 1 from jsonb_array_elements(s.grade_basis->'references') x left join public.grade_cutoff_references r on r.id=(x->>'id')::uuid where r.assessment_method is distinct from 'absolute' or r.raw_certainty is distinct from 'confirmed'))) then 'A' else 'B' end else 'C' end;legacy_priority:=ascii(tier)-ascii('A')+1;
  kind:=s.grade_kind;best:=s.grade_best;worst:=s.grade_worst;
  basis:=s.grade_basis||jsonb_build_object('method',case tier when 'A' then 'official_absolute' when 'B' then 'official_raw' else 'external_estimate' end,'evidence_tier',tier,'grade_count',9,'method_version','legacy-pinned-v1','cutoff_version',s.cutoff_revision);
 end if;
 select * into p from public.mock_grade_policies where answer_key_version_id=s.answer_key_version_id and status='published' and is_current order by evidence_tier,version desc limit 1;
 if found and ascii(p.evidence_tier)-ascii('A')+1<=legacy_priority then
  tier:=p.evidence_tier;cnt:=p.grade_count;best:=cnt;worst:=cnt;policy:=p.id;
  for i in 1..cnt-1 loop
   if best=cnt and s.raw_score>=p.lower_bounds[i] then best:=i;end if;
   if worst=cnt and s.raw_score>=p.upper_bounds[i] then worst:=i;end if;
  end loop;
  kind:=case when tier in('A','B') then 'confirmed' else 'estimated' end;
  basis:=jsonb_build_object('method',case tier when 'A' then 'official_absolute' when 'B' then 'official_raw' when 'C' then 'external_estimate' else 'internal_estimate' end,
   'evidence_tier',tier,'assessment_method',case when tier='A' then 'absolute' else 'relative' end,'grade_count',cnt,
   'method_version',p.method_version,'cutoff_version',p.version,'model_version',p.model_version,'confidence',p.confidence,
   'source',p.source,'scope',p.scope,'lower_bounds',p.lower_bounds,'upper_bounds',p.upper_bounds,'verified_at',p.verified_at);
 end if;
 if tier='E' then basis:=jsonb_build_object('method','unavailable','evidence_tier','E','grade_count',9,'reason','No verified applicable policy or validated estimation model');end if;
 return jsonb_build_object('policy_id',policy,'evidence_tier',tier,'grade_kind',kind,'grade_best',best,'grade_worst',worst,'grade_count',cnt,'grade_basis',basis);
end $$;
revoke all on function public.preview_mock_grade(uuid) from public,anon,authenticated,service_role;

create function public.recalculate_mock_grade(p_attempt_id uuid,p_reason text default 'recalculation') returns uuid language plpgsql security definer set search_path='' as $$
declare proposed jsonb;fingerprint text;prior public.mock_grade_derivations;next_id uuid;
begin
 if not (select policy_enabled from public.mock_grade_feature_control where singleton) then return null;end if;
 perform pg_advisory_xact_lock(hashtextextended('mock-grade:'||p_attempt_id::text,0));
 proposed:=public.preview_mock_grade(p_attempt_id);fingerprint:=md5(proposed::text);
 select * into prior from public.mock_grade_derivations where attempt_id=p_attempt_id order by revision desc limit 1;
 if prior.input_fingerprint=fingerprint then return prior.id;end if;
 insert into public.mock_grade_derivations(attempt_id,revision,policy_id,evidence_tier,grade_kind,grade_best,grade_worst,grade_count,basis,input_fingerprint,reason)
 values(p_attempt_id,coalesce(prior.revision,0)+1,(proposed->>'policy_id')::uuid,proposed->>'evidence_tier',proposed->>'grade_kind',
 (proposed->>'grade_best')::smallint,(proposed->>'grade_worst')::smallint,(proposed->>'grade_count')::int,proposed->'grade_basis',fingerprint,p_reason) returning id into next_id;
 return next_id;
end $$;
revoke all on function public.recalculate_mock_grade(uuid,text) from public,anon,authenticated,service_role;
create function public.capture_mock_grade_derivation() returns trigger language plpgsql security definer set search_path='' as $$begin perform public.recalculate_mock_grade(new.attempt_id,'initial');return null;end$$;
revoke all on function public.capture_mock_grade_derivation() from public,anon,authenticated,service_role;
create trigger mock_grade_capture after insert on public.mock_exam_result_snapshots for each row execute function public.capture_mock_grade_derivation();

create or replace function public.list_own_mock_results(p_limit integer default 20,p_before_at timestamptz default null,p_before_id uuid default null,
 p_year integer default null,p_grade_level integer default null,p_subject_id uuid default null,p_attempt_id uuid default null)
 returns jsonb language plpgsql stable security definer set search_path='' as $$
declare owner_id uuid:=auth.uid();out_rows jsonb;
begin
 if owner_id is null or not account_private.allowed(owner_id) then raise exception 'LOGIN_REQUIRED' using errcode='42501';end if;
 if p_limit is null or p_limit not between 1 and 50 or (p_before_at is null)<>(p_before_id is null)
 or(p_before_at is not null and not isfinite(p_before_at)) or(p_year is not null and p_year not between 1900 and 2200) or(p_grade_level is not null and p_grade_level not between 1 and 3) then raise exception 'INVALID_RESULT_FILTER' using errcode='22023';end if;
 select coalesce(jsonb_agg(q.result order by q.submitted_at desc,q.attempt_id desc),'[]'::jsonb) into out_rows
 from(select r.submitted_at,r.attempt_id,(to_jsonb(r)-'user_id')||case when d.id is null then '{}'::jsonb else jsonb_build_object(
  'grade_best',d.grade_best,'grade_worst',d.grade_worst,'grade_kind',d.grade_kind,'grade_basis',d.basis,
  'cutoff_revision',coalesce(d.policy_id::text,r.cutoff_revision),'grade_count',d.grade_count,'grade_calculated_at',d.calculated_at,'grade_derivation_version',d.revision) end result
  from public.mock_exam_result_snapshots r left join lateral(select * from public.mock_grade_derivations x where x.attempt_id=r.attempt_id and (select policy_enabled from public.mock_grade_feature_control where singleton) order by x.revision desc limit 1)d on true
  where r.user_id=owner_id and(p_before_at is null or(r.submitted_at,r.attempt_id)<(p_before_at,p_before_id))
  and(p_year is null or r.year=p_year) and(p_grade_level is null or r.grade_level=p_grade_level) and(p_subject_id is null or r.subject_id=p_subject_id) and(p_attempt_id is null or r.attempt_id=p_attempt_id)
  order by r.submitted_at desc,r.attempt_id desc limit p_limit)q;
 return out_rows;
end $$;
revoke all on function public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid) from public,anon,authenticated,service_role;
grant execute on function public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid) to authenticated;
commit;
