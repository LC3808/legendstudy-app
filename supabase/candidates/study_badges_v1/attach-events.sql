-- Candidate only, after separately approved rule configuration and migration review.
-- Attaches existing-source queue hooks, but does not enable awards or schedule anything.
begin;
set local lock_timeout='5s';
do $$begin
 if(select enabled from badge_private.control where singleton)then raise exception 'ATTACH_REQUIRES_DISABLED';end if;
 if exists(select 1 from pg_trigger where not tgisinternal and tgname in('badge_study_event','badge_essay_event'))then raise exception 'BADGE_TRIGGER_EXISTS';end if;
end$$;
create trigger badge_study_event after insert or update or delete on public.study_sessions for each row execute function badge_private.study_event();
create trigger badge_essay_event after insert or update or delete on essay_exam_private.runs for each row execute function badge_private.essay_event();
commit;
