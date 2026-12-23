do $qa$
begin
 if (select count(*) from pg_proc where pronamespace='public'::regnamespace
   and proname=any(array['admissions_search','admissions_university_detail','admissions_unit_detail',
    'admissions_public_outcomes','admissions_calendar','admissions_goal_save','admissions_goal_delete','admissions_my_overview']))<>8
 or (select count(distinct proname) from pg_proc f where pronamespace='public'::regnamespace
   and proname=any(array['admissions_search','admissions_university_detail','admissions_unit_detail',
    'admissions_public_outcomes','admissions_calendar','admissions_goal_save','admissions_goal_delete','admissions_my_overview'])
   and position('auth.uid() is distinct from' in f.prosrc)>0 and f.prosecdef
   and not has_function_privilege('anon',f.oid,'execute')
   and has_function_privilege('authenticated',f.oid,'execute'))<>8
 or exists(select from pg_proc where pronamespace='public'::regnamespace and proname='internal_admissions_analyze')
 or (public.internal_lab_capabilities()->>'admissions_analysis')::boolean is distinct from false
 or has_table_privilege('authenticated','public.admissions_goals','insert')
 or exists(select from pg_class where oid in ('public.admissions_history'::regclass,
    'public.admission_units'::regclass,'public.admission_campuses'::regclass)
    and (not relrowsecurity or has_table_privilege('anon',oid,'select')
         or has_table_privilege('authenticated',oid,'select')))
 then raise exception 'QA_GATE_OR_CAPABILITIES_CHANGED'; end if;
end $qa$;
