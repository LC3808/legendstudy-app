-- Run against the LegendStudy project only. Confirm aggregate differences with owner.
do $$
begin
 if to_regclass('public.admissions_goals') is not null or to_regclass('public.admission_units') is not null
 or to_regclass('public.admission_schedule_events') is null
 or to_regprocedure('account_private.lock_subject(uuid)') is null
 or (select md5(prosrc) from pg_proc where oid='public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)'::regprocedure)
  is distinct from '98a81866ea0e9e3ebef2e45de4e6644b'
 or not exists(select from pg_constraint where conrelid='public.student_target_universities'::regclass
    and pg_get_constraintdef(oid)='UNIQUE NULLS NOT DISTINCT (user_id, university_id, admission_year)')
 or exists(select from pg_proc where pronamespace='public'::regnamespace and proname='internal_admissions_analyze')
 then raise exception 'TRACK_C_PREIMAGE_MISMATCH'; end if;
end$$;
select (select count(*) from public.universities where is_active) active,
 (select count(*) from public.student_target_universities) interests,
 (select count(*) from public.internal_admissions_goals where not deleted) active_grade_goals,
 (select count(*) from public.student_applications) applications,
 (select count(*) from public.student_application_events) application_events,
 (select count(*) from public.day_targets) days,
 (select count(*) from public.home_configuration_revisions) home_revisions,
 public.internal_lab_capabilities()->'admissions_analysis' analysis;
