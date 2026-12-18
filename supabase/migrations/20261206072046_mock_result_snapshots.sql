-- Candidate only: Owner approval required. Existing submit/fetch/attempts stay unchanged.
begin;
create table public.mock_grade_reference_bindings (
 answer_key_version_id uuid not null references public.answer_key_versions(id) on delete restrict,
 version integer not null check(version>0),
 elective_key text not null default '',
 reference_ids uuid[] not null check(cardinality(reference_ids)=8),
 is_current boolean not null default false,
 created_at timestamptz not null default now(),
 primary key(answer_key_version_id,version)
);
create unique index mock_grade_binding_current on public.mock_grade_reference_bindings(answer_key_version_id) where is_current;
alter table public.mock_grade_reference_bindings enable row level security;
revoke all on public.mock_grade_reference_bindings from public,anon,authenticated,service_role;

create function public.mock_grade_binding_guard() returns trigger language plpgsql set search_path='' as $$
declare k public.answer_key_versions; r public.grade_cutoff_references; previous_low int:=1001; previous_high int:=1001;
 lo int; hi int; first_row public.grade_cutoff_references;
begin
 if tg_op='DELETE' then raise exception 'GRADE_BINDING_IMMUTABLE' using errcode='23514'; end if;
 if tg_op='UPDATE' and (to_jsonb(new)-'is_current') is distinct from (to_jsonb(old)-'is_current') then
  raise exception 'GRADE_BINDING_IMMUTABLE' using errcode='23514'; end if;
 select * into strict k from public.answer_key_versions where id=new.answer_key_version_id;
 -- Explicit reviewed mapping: the common canonical math/korean subject UUID is insufficient.
 if (new.elective_key='미적' and k.paper_variant !~ '^미적분( ·|$)')
 or(new.elective_key='기하' and k.paper_variant !~ '^기하( ·|$)')
 or(new.elective_key='확통' and k.paper_variant !~ '^확률과 통계( ·|$)')
 or(new.elective_key='언매' and k.paper_variant !~ '^언어와 매체( ·|$)')
 or(new.elective_key='화작' and k.paper_variant !~ '^화법과 작문( ·|$)')
 or new.elective_key not in('','미적','기하','확통','언매','화작')
 or(new.elective_key='' and k.paper_variant ~ '^(미적분|기하|확률과 통계|언어와 매체|화법과 작문)( ·|$)') then
 raise exception 'WRONG_ELECTIVE_BINDING' using errcode='23514';end if;
 for i in 1..8 loop
  select * into r from public.grade_cutoff_references where id=new.reference_ids[i];
  if not found or r.elective_key<>new.elective_key or r.grade<>i or r.content_item_id<>k.content_item_id or r.status<>'published' or r.verified_at is null
   or (r.exam_subject_id<>k.exam_subject_id and not exists(select 1 from public.exam_subjects a join public.exam_subjects b on b.subject_id=a.subject_id
     where a.id=k.exam_subject_id and b.id=r.exam_subject_id and a.subject_id is not null))
   then raise exception 'INVALID_GRADE_BINDING' using errcode='23514'; end if;
  lo:=coalesce(r.raw_score,r.raw_score_min); hi:=coalesce(r.raw_score,r.raw_score_max);
  if lo is null or hi is null or lo>hi or hi>k.max_score or lo>previous_low or hi>previous_high or (r.assessment_method='absolute' and (r.raw_certainty<>'confirmed' or lo<>hi)) then
   raise exception 'INVALID_GRADE_BOUNDARIES key=% grade=% low=% high=% certainty=%',k.id,i,lo,hi,r.raw_certainty using errcode='23514'; end if;
  if i=1 then first_row:=r;
  elsif (r.exam_subject_id,r.elective_key,r.revision,r.source_name,r.raw_source_url,r.assessment_method,r.raw_certainty)
    is distinct from (first_row.exam_subject_id,first_row.elective_key,first_row.revision,first_row.source_name,first_row.raw_source_url,first_row.assessment_method,first_row.raw_certainty) then
   raise exception 'MIXED_GRADE_SOURCE' using errcode='23514'; end if;
  previous_low:=lo; previous_high:=hi;
 end loop;
 return new;
end $$;
revoke all on function public.mock_grade_binding_guard() from public,anon,authenticated,service_role;
create trigger mock_grade_binding_guard before insert or update or delete on public.mock_grade_reference_bindings for each row execute function public.mock_grade_binding_guard();

create table public.mock_exam_result_snapshots (
 attempt_id uuid primary key references public.mock_exam_attempts(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 exam_id uuid not null references public.exams(content_item_id) on delete restrict,
 exam_subject_id uuid not null references public.exam_subjects(id) on delete restrict,
 answer_key_version_id uuid not null references public.answer_key_versions(id) on delete restrict,
 exam_title text not null, subject_label text not null,
 year smallint,academic_year smallint,exam_date date,grade_level smallint,subject_id uuid,
 paper_variant text not null,raw_score integer not null,max_score integer not null,
 grade_best smallint,grade_worst smallint,actual_grade smallint check(actual_grade is null),
 grade_kind text not null check(grade_kind in('confirmed','estimated','unavailable')),
 grade_basis jsonb not null,cutoff_revision text,
 submitted_at timestamptz not null,input_method text not null check(input_method='automatic'),
 attempt_number integer not null check(attempt_number>0),
 captured_at timestamptz not null default now(),
 metadata_origin text not null check(metadata_origin in('submission','backfill_current_registry')),
 check(raw_score between 0 and max_score),
 check((grade_kind='unavailable' and grade_best is null and grade_worst is null)
  or(grade_kind<>'unavailable' and grade_best between 1 and 9 and grade_worst between grade_best and 9))
);
create index mock_result_owner_cursor on public.mock_exam_result_snapshots(user_id,submitted_at desc,attempt_id desc);
create index mock_result_owner_filters on public.mock_exam_result_snapshots(user_id,year,grade_level,subject_id,submitted_at desc,attempt_id desc);
create unique index mock_result_attempt_sequence on public.mock_exam_result_snapshots(user_id,exam_subject_id,paper_variant,attempt_number);
alter table public.mock_exam_result_snapshots enable row level security;
revoke all on public.mock_exam_result_snapshots from public,anon,authenticated,service_role;
create policy mock_result_owner_read on public.mock_exam_result_snapshots for select to authenticated
 using(user_id=(select auth.uid()) and (select public.account_service_allowed()));

create function public.mock_result_snapshot_guard() returns trigger language plpgsql set search_path='' as $$
begin raise exception 'RESULT_SNAPSHOT_IMMUTABLE' using errcode='23514'; end $$;
revoke all on function public.mock_result_snapshot_guard() from public,anon,authenticated,service_role;
create trigger mock_result_snapshot_immutable before update on public.mock_exam_result_snapshots for each row execute function public.mock_result_snapshot_guard();

-- Internal writer: never exposed to API roles. Can also run approved per-attempt backfill.
create function public.capture_mock_result(p_attempt_id uuid,p_origin text default 'submission') returns void
 language plpgsql security definer set search_path='' as $$
declare a public.mock_exam_attempts;k public.answer_key_versions;e public.exams;s public.exam_subjects;
 g public.grade_cutoff_versions;b public.mock_grade_reference_bindings;r public.grade_cutoff_references;
 title_value text; label_value text; low_grade int:=9;high_grade int:=9;kind text:='unavailable';basis jsonb:='{}';rev text;seq int;
begin
 select * into strict a from public.mock_exam_attempts where id=p_attempt_id;
 perform pg_advisory_xact_lock(hashtextextended('mock-result:'||a.user_id::text||':'||a.exam_subject_id::text||':'||a.paper_variant,0));
 if exists(select 1 from public.mock_exam_result_snapshots where attempt_id=a.id) then return;end if;
 select * into strict k from public.answer_key_versions where id=a.answer_key_version_id;
 select * into strict s from public.exam_subjects where id=a.exam_subject_id;
 select * into strict e from public.exams where content_item_id=k.content_item_id;
 select title into strict title_value from public.content_items where id=k.content_item_id;
 select coalesce(s.raw_subject_label,name,'과목 미확인') into label_value from public.subjects where id=s.subject_id;
 label_value:=coalesce(label_value,s.raw_subject_label,'과목 미확인');
 if a.grade_cutoff_version_id is not null then
  select * into strict g from public.grade_cutoff_versions where id=a.grade_cutoff_version_id;
  low_grade:=a.grade;high_grade:=a.grade;kind:=a.grade_status;rev:=g.id::text;
  basis:=jsonb_build_object('method',g.basis,'version',g.version,'source_name',g.source_name,'source_url',g.source_url,'verified_at',g.verified_at,'minimum_scores',g.minimum_scores);
 else
  select * into b from public.mock_grade_reference_bindings where answer_key_version_id=a.answer_key_version_id and is_current;
  if found then
   basis:=jsonb_build_object('method','same-exam-raw-v1','references','[]'::jsonb);
   for i in 1..8 loop
    select * into strict r from public.grade_cutoff_references where id=b.reference_ids[i];
    -- Superseded evidence remains a valid pinned source; explicitly withdrawn evidence does not.
    if r.status<>'published' then basis:='{}';kind:='unavailable';exit;end if;
    if low_grade=9 and a.raw_score>=coalesce(r.raw_score,r.raw_score_min) then low_grade:=i;end if;
    if high_grade=9 and a.raw_score>=coalesce(r.raw_score,r.raw_score_max) then high_grade:=i;end if;
    kind:=case when r.assessment_method='absolute' and r.raw_certainty='confirmed' then 'confirmed' else 'estimated' end;
    basis:=jsonb_set(basis,'{references}',(basis->'references')||jsonb_build_array(jsonb_build_object(
     'id',r.id,'grade',r.grade,'minimum',coalesce(r.raw_score,r.raw_score_min),'maximum',coalesce(r.raw_score,r.raw_score_max),
     'source_name',r.source_name,'source_url',r.raw_source_url,'source_digest',r.source_digest,'verified_at',r.verified_at,'revision',r.revision)));
   end loop;
   if kind<>'unavailable' then rev:=b.answer_key_version_id::text||':'||b.version::text;end if;
  end if;
 end if;
 if p_origin='backfill_current_registry' then
  select count(*) into seq from public.mock_exam_attempts x where x.user_id=a.user_id and x.exam_subject_id=a.exam_subject_id and x.paper_variant=a.paper_variant and (x.submitted_at,x.id)<=(a.submitted_at,a.id);
 else
  select greatest((select count(*) from public.mock_exam_attempts x where x.user_id=a.user_id and x.exam_subject_id=a.exam_subject_id and x.paper_variant=a.paper_variant),coalesce(max(attempt_number),0)+1) into seq
   from public.mock_exam_result_snapshots where user_id=a.user_id and exam_subject_id=a.exam_subject_id and paper_variant=a.paper_variant;
 end if;
 insert into public.mock_exam_result_snapshots(attempt_id,user_id,exam_id,exam_subject_id,answer_key_version_id,exam_title,subject_label,year,academic_year,exam_date,grade_level,subject_id,paper_variant,raw_score,max_score,grade_best,grade_worst,grade_kind,grade_basis,cutoff_revision,submitted_at,input_method,attempt_number,metadata_origin)
 values(a.id,a.user_id,k.content_item_id,a.exam_subject_id,a.answer_key_version_id,title_value,label_value,e.year,e.academic_year,e.exam_date,e.grade_level,s.subject_id,a.paper_variant,a.raw_score,a.max_score,
 case when kind='unavailable' then null else low_grade end,case when kind='unavailable' then null else high_grade end,kind,basis,rev,a.submitted_at,'automatic',seq,p_origin);
end $$;
revoke all on function public.capture_mock_result(uuid,text) from public,anon,authenticated,service_role;
create function public.capture_mock_result_trigger() returns trigger language plpgsql security definer set search_path='' as $$
begin perform public.capture_mock_result(new.id,'submission');return null;end $$;
revoke all on function public.capture_mock_result_trigger() from public,anon,authenticated,service_role;
create trigger mock_result_capture after insert on public.mock_exam_attempts for each row execute function public.capture_mock_result_trigger();
-- Installation alone is not activation; reviewed bindings must succeed first.
alter table public.mock_exam_attempts disable trigger mock_result_capture;

create function public.list_own_mock_results(p_limit integer default 20,p_before_at timestamptz default null,p_before_id uuid default null,
 p_year integer default null,p_grade_level integer default null,p_subject_id uuid default null,p_attempt_id uuid default null)
 returns jsonb language plpgsql stable security definer set search_path='' as $$
declare owner_id uuid:=auth.uid();out_rows jsonb;
begin
 if owner_id is null or not account_private.allowed(owner_id) then raise exception 'LOGIN_REQUIRED' using errcode='42501';end if;
 if p_limit is null or p_limit not between 1 and 50 or (p_before_at is null)<>(p_before_id is null)
 or (p_before_at is not null and not isfinite(p_before_at))
 or (p_year is not null and p_year not between 1900 and 2200) or (p_grade_level is not null and p_grade_level not between 1 and 3) then
 raise exception 'INVALID_RESULT_FILTER' using errcode='22023';end if;
 select coalesce(jsonb_agg(to_jsonb(q)-'user_id' order by q.submitted_at desc,q.attempt_id desc),'[]'::jsonb) into out_rows
 from (select r.* from public.mock_exam_result_snapshots r where r.user_id=owner_id
 and(p_before_at is null or (r.submitted_at,r.attempt_id)<(p_before_at,p_before_id))
 and(p_year is null or r.year=p_year) and(p_grade_level is null or r.grade_level=p_grade_level)
 and(p_subject_id is null or r.subject_id=p_subject_id) and(p_attempt_id is null or r.attempt_id=p_attempt_id)
 order by r.submitted_at desc,r.attempt_id desc limit p_limit)q;
 return out_rows;
end $$;
revoke all on function public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid) from public,anon,authenticated,service_role;
grant execute on function public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid) to authenticated;

create function public.own_mock_result_filters() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare owner_id uuid:=auth.uid();result jsonb;
begin
 if owner_id is null or not account_private.allowed(owner_id) then raise exception 'LOGIN_REQUIRED' using errcode='42501';end if;
 select jsonb_build_object(
  'years',coalesce((select jsonb_agg(y.year order by y.year desc) from(select distinct year from public.mock_exam_result_snapshots where user_id=owner_id and year is not null)y),'[]'::jsonb),
  'grade_levels',coalesce((select jsonb_agg(g.grade_level order by g.grade_level) from(select distinct grade_level from public.mock_exam_result_snapshots where user_id=owner_id and grade_level is not null)g),'[]'::jsonb),
  'subjects',coalesce((select jsonb_agg(jsonb_build_object('id',x.subject_id,'label',x.label) order by x.label,x.subject_id) from(
   select r.subject_id,coalesce(s.name,min(r.subject_label)) label from public.mock_exam_result_snapshots r left join public.subjects s on s.id=r.subject_id where r.user_id=owner_id and r.subject_id is not null group by r.subject_id,s.name)x),'[]'::jsonb)) into result;
 return result;
end $$;
revoke all on function public.own_mock_result_filters() from public,anon,authenticated,service_role;
grant execute on function public.own_mock_result_filters() to authenticated;
commit;
