-- ISOLATED CANDIDATE ONLY. Owner approval required before any production install.
-- Read existing immutable answer snapshots; no backfill, trigger on scoring, or score mutation.
begin;
create table public.wrong_note_review_events (
 user_id uuid not null references auth.users(id) on delete cascade,
 answer_key_version_id uuid not null,
 question_number smallint not null,
 revision integer not null check (revision>0),
 event_id uuid not null,
 state text not null check(state in ('to_review','reviewed')),
 recorded_at timestamptz not null default now(),
 primary key(user_id,answer_key_version_id,question_number,revision),
 unique(user_id,event_id),
 foreign key(answer_key_version_id,question_number) references public.exam_questions(answer_key_version_id,question_number) on delete cascade
);
alter table public.wrong_note_review_events enable row level security;
create policy wrong_note_review_owner on public.wrong_note_review_events for select to authenticated using(user_id=(select auth.uid()));
revoke all on public.wrong_note_review_events from public,anon,authenticated;
grant select on public.wrong_note_review_events to authenticated;
create function public.list_own_wrong_notes(p_kind text default 'answered',p_after_key uuid default null,p_after_number integer default 0,p_limit integer default 50)
returns jsonb language plpgsql stable security invoker set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_kind not in ('answered','unanswered','all') or p_kind is null or p_limit not between 1 and 100 or p_limit is null then raise exception 'INVALID_FILTER';end if;
 with source as (
 select a.*, t.user_id,t.submitted_at,t.exam_subject_id,t.paper_variant,
 s.exam_id,s.exam_title,s.subject_label,
 count(*) filter(where a.submitted_answer is not null) over(partition by a.answer_key_version_id,a.question_number) as answered_wrong_count,
 count(*) filter(where a.submitted_answer is null) over(partition by a.answer_key_version_id,a.question_number) as unanswered_count,
 row_number() over(partition by a.answer_key_version_id,a.question_number order by t.submitted_at desc,t.id desc) as rn
 from public.mock_exam_answers a join public.mock_exam_attempts t on t.id=a.attempt_id
 left join public.mock_exam_result_snapshots s on s.attempt_id=t.id and s.user_id=t.user_id
 where t.user_id=auth.uid() and not a.is_correct
 and (p_after_key is null or (a.answer_key_version_id,a.question_number)>(p_after_key,p_after_number))
 ), chosen as (
 select x.*,coalesce(e.state,'to_review') as review_state,coalesce(e.revision,0) as review_revision
 from source x left join lateral(select state,revision from public.wrong_note_review_events e where e.user_id=auth.uid() and e.answer_key_version_id=x.answer_key_version_id and e.question_number=x.question_number order by revision desc limit 1)e on true
 where rn=1 and (p_kind='all' or p_kind='answered' and answered_wrong_count>0 or p_kind='unanswered' and unanswered_count>0)
 order by answer_key_version_id,question_number limit p_limit
 ) select coalesce(jsonb_agg(jsonb_build_object(
 'key_id',answer_key_version_id,'number',question_number,'attempt_id',attempt_id,
 'exam_id',exam_id,'exam_subject_id',exam_subject_id,'exam_title',exam_title,'subject',subject_label,'variant',paper_variant,
 'submitted',submitted_answer,'accepted',accepted_answers_snapshot,'points',points_snapshot,
 'answered_wrong_count',answered_wrong_count,'unanswered_count',unanswered_count,
 'review_state',review_state,'review_revision',review_revision,'submitted_at',submitted_at
 ) order by answer_key_version_id,question_number),'[]'::jsonb) into result from chosen;
 return result;
end;$$;
revoke all on function public.list_own_wrong_notes(text,uuid,integer,integer) from public,anon;
grant execute on function public.list_own_wrong_notes(text,uuid,integer,integer) to authenticated;
-- Definer needed solely for append-only event insert; client has no table write grant.
create function public.set_wrong_note_review_state(p_key uuid,p_number integer,p_event uuid,p_expected_revision integer,p_state text)
returns integer language plpgsql security definer set search_path='' as $$
declare uid uuid:=auth.uid(); current_revision integer; old public.wrong_note_review_events%rowtype;
begin
 if uid is null then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 if p_key is null or p_number is null or p_event is null or p_expected_revision is null or p_state is null or p_state not in ('to_review','reviewed') then raise exception 'INVALID_REVIEW';end if;
 perform pg_advisory_xact_lock(hashtextextended(uid::text,0));
 if not exists(select 1 from public.mock_exam_answers a join public.mock_exam_attempts t on t.id=a.attempt_id where t.user_id=uid and a.answer_key_version_id=p_key and a.question_number=p_number and not a.is_correct) then raise exception 'WRONG_NOTE_NOT_FOUND' using errcode='42501';end if;
 select * into old from public.wrong_note_review_events where user_id=uid and event_id=p_event;
 if found then
  if old.answer_key_version_id<>p_key or old.question_number<>p_number or old.state<>p_state or old.revision<>p_expected_revision+1 then raise exception 'IDEMPOTENCY_CONFLICT';end if;
  return old.revision;
 end if;
 select coalesce(max(revision),0) into current_revision from public.wrong_note_review_events where user_id=uid and answer_key_version_id=p_key and question_number=p_number;
 if current_revision<>p_expected_revision then raise exception 'REVIEW_CONFLICT' using errcode='40001';end if;
 insert into public.wrong_note_review_events(user_id,answer_key_version_id,question_number,revision,event_id,state) values(uid,p_key,p_number,current_revision+1,p_event,p_state);
 return current_revision+1;
end;$$;
revoke all on function public.set_wrong_note_review_state(uuid,integer,uuid,integer,text) from public,anon;
grant execute on function public.set_wrong_note_review_state(uuid,integer,uuid,integer,text) to authenticated;
-- Last-source deletion policy: remove only orphan review history, preserve other attempts.
create function public.wrong_note_cleanup_deleted_attempt() returns trigger language plpgsql security definer set search_path='' as $$
begin
 perform pg_advisory_xact_lock(hashtextextended(old.user_id::text,0));
 delete from public.wrong_note_review_events e where e.user_id=old.user_id
 and not exists(select 1 from public.mock_exam_answers a join public.mock_exam_attempts t on t.id=a.attempt_id where t.user_id=e.user_id and a.answer_key_version_id=e.answer_key_version_id and a.question_number=e.question_number and not a.is_correct);
 return old;
end;$$;
revoke all on function public.wrong_note_cleanup_deleted_attempt() from public,anon,authenticated;
create trigger wrong_note_cleanup after delete on public.mock_exam_attempts for each row execute function public.wrong_note_cleanup_deleted_attempt();
commit;
