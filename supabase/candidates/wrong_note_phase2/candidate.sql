-- ISOLATED CANDIDATE ONLY. Owner approval required before any production install.
-- Read immutable answer snapshots; retain wrong answers on score deletion only.
-- No production installation, historical backfill, scoring trigger or score mutation.
begin;
create table public.wrong_note_review_events (
 user_id uuid not null references auth.users(id) on delete cascade,
 answer_key_version_id uuid not null,
 question_number smallint not null,
 revision integer not null check (revision>0),
 event_id uuid not null,
 state text not null check(state in ('to_review','reviewed','hidden')),
 recorded_at timestamptz not null default now(),
 primary key(user_id,answer_key_version_id,question_number,revision),
 unique(user_id,event_id),
 foreign key(answer_key_version_id,question_number) references public.exam_questions(answer_key_version_id,question_number) on delete cascade
);
alter table public.wrong_note_review_events enable row level security;
create policy wrong_note_review_owner on public.wrong_note_review_events for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()));
revoke all on public.wrong_note_review_events from public,anon,authenticated;
grant select on public.wrong_note_review_events to authenticated;
-- Preserve learning evidence only when its score is explicitly deleted.
create table public.wrong_note_preserved_answers (
 user_id uuid not null references auth.users(id) on delete cascade,
 attempt_id uuid not null, question_number smallint not null,
 answer_key_version_id uuid not null, submitted_answer integer,
 accepted_answers_snapshot integer[], points_snapshot numeric not null,
 submitted_at timestamptz not null, exam_subject_id uuid not null,
 paper_variant text not null, exam_id uuid, exam_title text, subject_label text,
 preserved_at timestamptz not null default now(),
 primary key(user_id,attempt_id,question_number)
);
alter table public.wrong_note_preserved_answers enable row level security;
create policy wrong_note_preserved_owner on public.wrong_note_preserved_answers for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()));
revoke all on public.wrong_note_preserved_answers from public,anon,authenticated;
grant select on public.wrong_note_preserved_answers to authenticated;
-- Minimal suppression marker, not a copy of answers or review history.
create table public.wrong_note_deletions (
 user_id uuid not null references auth.users(id) on delete cascade,
 answer_key_version_id uuid not null, question_number smallint not null,
 revision integer not null check(revision>0), event_id uuid not null,
 deleted_at timestamptz not null default clock_timestamp(),
 blocked_attempts uuid[] not null,
 primary key(user_id,answer_key_version_id,question_number), unique(user_id,event_id)
);
alter table public.wrong_note_deletions enable row level security;
create policy wrong_note_deletions_owner on public.wrong_note_deletions for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()));
revoke all on public.wrong_note_deletions from public,anon,authenticated;
grant select on public.wrong_note_deletions to authenticated;
-- Narrow column grant: existing owner/lifecycle RLS remains mandatory.
grant select(attempt_id,user_id,exam_id,exam_title,subject_label) on public.mock_exam_result_snapshots to authenticated;
create view public.wrong_note_source with (security_invoker=true) as
 with raw_source as (select t.user_id,a.attempt_id,a.question_number,a.answer_key_version_id,
 a.submitted_answer,a.accepted_answers_snapshot,a.points_snapshot,t.submitted_at,
 t.exam_subject_id,t.paper_variant,coalesce(s.exam_id,es.content_item_id) as exam_id,coalesce(s.exam_title,c.title) as exam_title,coalesce(s.subject_label,es.raw_subject_label) as subject_label,false as score_deleted
 from public.mock_exam_answers a join public.mock_exam_attempts t on t.id=a.attempt_id
 left join public.mock_exam_result_snapshots s on s.attempt_id=t.id and s.user_id=t.user_id
 left join public.exam_subjects es on es.id=t.exam_subject_id
 left join public.content_items c on c.id=es.content_item_id
 where not a.is_correct
 union all
 select p.user_id,p.attempt_id,p.question_number,p.answer_key_version_id,
 p.submitted_answer,p.accepted_answers_snapshot,p.points_snapshot,p.submitted_at,
 p.exam_subject_id,p.paper_variant,p.exam_id,p.exam_title,p.subject_label,true
 from public.wrong_note_preserved_answers p
 where not exists(select 1 from public.mock_exam_answers live where live.attempt_id=p.attempt_id and live.question_number=p.question_number))
 select a.* from raw_source a where not exists(
 select 1 from public.wrong_note_deletions d where d.user_id=a.user_id and d.answer_key_version_id=a.answer_key_version_id and d.question_number=a.question_number
 and (a.submitted_at<=d.deleted_at or a.attempt_id=any(d.blocked_attempts)));
revoke all on public.wrong_note_source from public,anon;
grant select on public.wrong_note_source to authenticated;
create function public.list_own_wrong_notes(p_kind text default 'answered',p_after_key uuid default null,p_after_number integer default 0,p_limit integer default 50,p_exam uuid default null,p_subject text default null,p_attempt uuid default null,p_visibility text default 'active')
returns jsonb language plpgsql stable security invoker set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_visibility is null or p_visibility not in ('active','hidden') then raise exception 'INVALID_FILTER';end if;
 if p_kind not in ('answered','unanswered','all') or p_kind is null or p_limit not between 1 and 100 or p_limit is null then raise exception 'INVALID_FILTER';end if;
 with source as (
 select a.*,
 count(*) filter(where a.submitted_answer is not null) over(partition by a.answer_key_version_id,a.question_number) as answered_wrong_count,
 count(*) filter(where a.submitted_answer is null) over(partition by a.answer_key_version_id,a.question_number) as unanswered_count,
 row_number() over(partition by a.answer_key_version_id,a.question_number order by a.submitted_at desc,a.attempt_id desc) as rn
 from public.wrong_note_source a
 where a.user_id=auth.uid()
 and (p_exam is null or a.exam_id=p_exam)
 and (p_subject is null or a.subject_label=p_subject)
 and (p_attempt is null or a.attempt_id=p_attempt)
 and (p_after_key is null or (a.answer_key_version_id,a.question_number)>(p_after_key,p_after_number))
 ), chosen as (
 select x.*,case when e.recorded_at>=x.submitted_at and e.state='reviewed' then 'reviewed' else 'to_review' end as review_state,greatest(coalesce(e.revision,0),coalesce(d.revision,0)) as review_revision,(e.state='hidden' and e.recorded_at>=x.submitted_at) as hidden
 from source x left join public.wrong_note_deletions d on d.user_id=x.user_id and d.answer_key_version_id=x.answer_key_version_id and d.question_number=x.question_number left join lateral(select state,revision,recorded_at from public.wrong_note_review_events e where e.user_id=auth.uid() and e.answer_key_version_id=x.answer_key_version_id and e.question_number=x.question_number order by revision desc limit 1)e on true
 where rn=1 and (case when p_visibility='hidden' then e.state='hidden' and e.recorded_at>=x.submitted_at else e.state is distinct from 'hidden' or x.submitted_at>e.recorded_at end) and (p_kind='all' or p_kind='answered' and answered_wrong_count>0 or p_kind='unanswered' and unanswered_count>0)
 order by answer_key_version_id,question_number limit p_limit
 ) select coalesce(jsonb_agg(jsonb_build_object(
 'key_id',answer_key_version_id,'number',question_number,'attempt_id',attempt_id,
 'exam_id',exam_id,'exam_subject_id',exam_subject_id,'exam_title',exam_title,'subject',subject_label,'variant',paper_variant,
 'submitted',submitted_answer,'accepted',accepted_answers_snapshot,'points',points_snapshot,
 'answered_wrong_count',answered_wrong_count,'unanswered_count',unanswered_count,
 'score_deleted',score_deleted,'hidden',coalesce(hidden,false),'review_state',review_state,'review_revision',review_revision,'submitted_at',submitted_at
 ) order by answer_key_version_id,question_number),'[]'::jsonb) into result from chosen;
 return result;
end;$$;
revoke all on function public.list_own_wrong_notes(text,uuid,integer,integer,uuid,text,uuid,text) from public,anon;
grant execute on function public.list_own_wrong_notes(text,uuid,integer,integer,uuid,text,uuid,text) to authenticated;
-- Definer needed solely for append-only event insert; client has no table write grant.
create function public.set_wrong_note_review_state(p_key uuid,p_number integer,p_event uuid,p_expected_revision integer,p_state text)
returns integer language plpgsql security definer set search_path='' as $$
declare uid uuid:=auth.uid(); current_revision integer; old public.wrong_note_review_events%rowtype; marker public.wrong_note_deletions%rowtype; blocked uuid[];
begin
 if uid is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_key is null or p_number is null or p_event is null or p_expected_revision is null or p_state is null or p_state not in ('to_review','reviewed','hidden','deleted') then raise exception 'INVALID_REVIEW';end if;
 perform pg_advisory_xact_lock(hashtextextended(uid::text,0));
 select * into marker from public.wrong_note_deletions where user_id=uid and event_id=p_event;
 if found then
  if p_state<>'deleted' or marker.answer_key_version_id<>p_key or marker.question_number<>p_number or marker.revision<>p_expected_revision+1 then raise exception 'IDEMPOTENCY_CONFLICT';end if;
  return marker.revision;
 end if;
 select * into old from public.wrong_note_review_events where user_id=uid and event_id=p_event;
 if found then
  if old.answer_key_version_id<>p_key or old.question_number<>p_number or old.state<>p_state or old.revision<>p_expected_revision+1 then raise exception 'IDEMPOTENCY_CONFLICT';end if;
  return old.revision;
 end if;
 if not exists(select 1 from public.wrong_note_source a where a.user_id=uid and a.answer_key_version_id=p_key and a.question_number=p_number) then raise exception 'WRONG_NOTE_NOT_FOUND' using errcode='42501';end if;
 select greatest(coalesce((select max(revision) from public.wrong_note_review_events where user_id=uid and answer_key_version_id=p_key and question_number=p_number),0),coalesce((select revision from public.wrong_note_deletions where user_id=uid and answer_key_version_id=p_key and question_number=p_number),0)) into current_revision;
 if current_revision<>p_expected_revision then raise exception 'REVIEW_CONFLICT' using errcode='40001';end if;
 if p_state='deleted' then
  select coalesce(array_agg(distinct attempt_id),'{}'::uuid[]) into blocked from public.wrong_note_source where user_id=uid and answer_key_version_id=p_key and question_number=p_number;
  insert into public.wrong_note_deletions(user_id,answer_key_version_id,question_number,revision,event_id,blocked_attempts)
  values(uid,p_key,p_number,current_revision+1,p_event,blocked)
  on conflict(user_id,answer_key_version_id,question_number) do update set revision=excluded.revision,event_id=excluded.event_id,deleted_at=clock_timestamp(),blocked_attempts=array(select distinct id from unnest(public.wrong_note_deletions.blocked_attempts||excluded.blocked_attempts) as a(id) order by id);
  delete from public.wrong_note_review_events where user_id=uid and answer_key_version_id=p_key and question_number=p_number;
  delete from public.wrong_note_preserved_answers where user_id=uid and answer_key_version_id=p_key and question_number=p_number;
  return current_revision+1;
 end if;
 insert into public.wrong_note_review_events(user_id,answer_key_version_id,question_number,revision,event_id,state) values(uid,p_key,p_number,current_revision+1,p_event,p_state);
 return current_revision+1;
end;$$;
revoke all on function public.set_wrong_note_review_state(uuid,integer,uuid,integer,text) from public,anon;
grant execute on function public.set_wrong_note_review_state(uuid,integer,uuid,integer,text) to authenticated;
-- Score deletion and wrong-note removal are independent. No score changes.
create function public.wrong_note_preserve_deleted_attempt() returns trigger language plpgsql security definer set search_path='' as $$
begin
 -- Account erasure must never recreate retained child records.
 if not exists(select 1 from auth.users where id=old.user_id) or not account_private.allowed(old.user_id) then return old;end if;
 perform pg_advisory_xact_lock(hashtextextended(old.user_id::text,0));
 insert into public.wrong_note_preserved_answers(user_id,attempt_id,question_number,answer_key_version_id,submitted_answer,accepted_answers_snapshot,points_snapshot,submitted_at,exam_subject_id,paper_variant,exam_id,exam_title,subject_label)
 select old.user_id,a.attempt_id,a.question_number,a.answer_key_version_id,a.submitted_answer,a.accepted_answers_snapshot,a.points_snapshot,old.submitted_at,old.exam_subject_id,old.paper_variant,coalesce(s.exam_id,es.content_item_id),coalesce(s.exam_title,c.title),coalesce(s.subject_label,es.raw_subject_label)
 from public.mock_exam_answers a left join public.mock_exam_result_snapshots s on s.attempt_id=a.attempt_id and s.user_id=old.user_id
 left join public.exam_subjects es on es.id=old.exam_subject_id
 left join public.content_items c on c.id=es.content_item_id
 where a.attempt_id=old.id and not a.is_correct
 and not exists(select 1 from public.wrong_note_deletions d where d.user_id=old.user_id and d.answer_key_version_id=a.answer_key_version_id and d.question_number=a.question_number and (old.submitted_at<=d.deleted_at or old.id=any(d.blocked_attempts)))
 on conflict(user_id,attempt_id,question_number) do nothing;
 return old;
end;$$;
revoke all on function public.wrong_note_preserve_deleted_attempt() from public,anon,authenticated;
create trigger wrong_note_preserve before delete on public.mock_exam_attempts for each row execute function public.wrong_note_preserve_deleted_attempt();
create function public.wrong_note_filter_options(p_attempt uuid default null) returns jsonb
language plpgsql stable security invoker set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 select jsonb_build_object(
 'exams',coalesce((select jsonb_agg(x) from (select distinct exam_id as id,exam_title as title from public.wrong_note_source where user_id=auth.uid() and exam_id is not null and (p_attempt is null or attempt_id=p_attempt)) x),'[]'::jsonb),
 'subjects',coalesce((select jsonb_agg(subject_label order by subject_label) from (select distinct subject_label from public.wrong_note_source where user_id=auth.uid() and subject_label is not null and (p_attempt is null or attempt_id=p_attempt))x),'[]'::jsonb)) into result;
 return result;
end;$$;
revoke all on function public.wrong_note_filter_options(uuid) from public,anon;
grant execute on function public.wrong_note_filter_options(uuid) to authenticated;
commit;
