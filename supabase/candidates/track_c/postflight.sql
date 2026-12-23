do $$
begin
 if not exists(select from public.admission_units where year=2028)
 or (select count(*) from public.admission_tracks where is_active)<4204
 or exists(select from public.admissions_history where dto->>'schema_version'<>'3')
 or has_function_privilege('anon','public.admissions_my_overview()','execute')
 or has_table_privilege('authenticated','public.admissions_goals','insert')
 or exists(select from pg_proc where pronamespace='public'::regnamespace and proname='internal_admissions_analyze')
 or (public.internal_lab_capabilities()->>'admissions_analysis')::boolean is distinct from false
 then raise exception 'TRACK_C_POSTFLIGHT_FAILED'; end if;
end$$;
select (select count(*) from public.universities where is_active) active,
 (select count(*) from public.student_target_universities) interests,
 (select count(*) from public.internal_admissions_goals where not deleted) active_grade_goals,
 (select count(*) from public.student_applications) applications,
 (select count(*) from public.student_application_events) application_events,
 (select count(*) from public.day_targets) days,
 (select count(*) from public.home_configuration_revisions) home_revisions,
 public.internal_lab_capabilities()->'admissions_analysis' analysis;
