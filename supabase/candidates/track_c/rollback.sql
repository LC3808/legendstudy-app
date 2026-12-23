-- Roll back before user adoption only. After writes disable routes and preserve data for reconciliation.
begin;
lock table public.admissions_goals, public.admission_schedule_events, public.universities in access exclusive mode;
do $$
declare def text; digest text;
begin
 if exists(select from public.admissions_goals)
 or exists(select from public.admission_schedule_events where event_type in ('APPLICATION_PERIOD','DOCUMENT_SUBMISSION','ADDITIONAL_RESULT')
  or start_date is not null or stage is not null)
 then raise exception 'PRESERVE_NEW_WRITES'; end if;
 select body,installed_digest into strict def,digest from admissions_private.track_c_admin_backup;
 if digest is distinct from (select md5(prosrc) from pg_proc where oid='public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)'::regprocedure)
 then raise exception 'ADMIN_CHANGED'; end if;
 execute def;
end$$;
drop trigger admissions_personal_erasure on public.account_deletion_requests;
drop trigger admissions_interest_limit on public.student_target_universities;
drop function admissions_private.erase_track_c_goals(),admissions_private.enforce_interest_limit(),
 public.admissions_goal_save(uuid,int,uuid,int,uuid,uuid,text,uuid[]),public.admissions_goal_delete(uuid,int),
 public.admissions_my_overview(),public.admissions_calendar(int);
drop table public.admissions_goals,admissions_private.track_c_admin_backup;
alter table public.admission_schedule_events drop constraint admission_schedule_events_event_type_check,
 drop column start_date,drop column start_time,drop column stage,
 add constraint admission_schedule_events_event_type_check check(event_type in ('ESSAY','INTERVIEW','PRACTICAL','STAGE_RESULT','INITIAL_RESULT','REGISTRATION_DEADLINE','OTHER'));
\ir catalog_rollback.sql
-- Do not delete registry rows: legacy foreign keys may cascade. Deactivate only this batch.
update public.universities set is_active=false where id in(select university_id from admissions_private.track_c_registry where is_new);
drop table admissions_private.track_c_registry;
commit;
