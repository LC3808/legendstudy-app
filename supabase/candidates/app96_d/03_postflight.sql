do $verify$
begin
 if not (select relrowsecurity from pg_class where oid='app96_private.admission_d'::regclass)
 or has_table_privilege('anon','app96_private.admission_d','select,insert,update,delete')
 or has_table_privilege('authenticated','app96_private.admission_d','select,insert,update,delete')
 or exists(select from pg_proc where pronamespace='app96_private'::regnamespace and proname like 'd\_%'
    and (has_function_privilege('anon',oid,'execute') or has_function_privilege('authenticated',oid,'execute')))
 or (select count(*) from pg_proc where oid in ('app96_private.score_d(jsonb)'::regprocedure,
    'public.admissions_score(jsonb)'::regprocedure) and has_function_privilege('authenticated',oid,'execute')
    and not has_function_privilege('anon',oid,'execute'))<>2
 or exists(select from app96_private.admission_d where rule->>'mode'='percentile' and
   (lookup is null or (select count(*) from jsonb_object_keys(lookup))<>101))
 then raise exception 'APP96_D_POST'; end if;
end $verify$;
