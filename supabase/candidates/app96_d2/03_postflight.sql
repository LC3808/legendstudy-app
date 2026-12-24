do $$begin
 if (select count(*) from app96_private.d2_added)<>@COUNT@
 or (select count(*) from app96_private.admission_d where rule->>'revision'='d-20261224.1')<>89
 or exists(select from pg_class where relnamespace='app96_private'::regnamespace
    and relname in ('d2_added','d2_follow','d2_history') and (not relrowsecurity
    or has_table_privilege('authenticated',oid,'select,insert,update,delete')
    or has_table_privilege('anon',oid,'select,insert,update,delete')))
 or exists(select from pg_proc where oid in ('public.admissions_score(jsonb)'::regprocedure,
    'public.admissions_progress(jsonb)'::regprocedure) and (prosecdef
    or has_function_privilege('anon',oid,'execute') or not has_function_privilege('authenticated',oid,'execute')))
 then raise exception 'D2_POST'; end if;
end $$;
