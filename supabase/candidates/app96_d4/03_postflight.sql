do $$begin
 if (select count(*) from app96_private.d4_rules)<>@COUNT@
 or (select count(*) from app96_private.d3_rules)<>951
 or (select count(*) from app96_private.d4_added where rule->>'revision'='d-20261224.4')<>@NEW@
 or exists(select from pg_class where relnamespace='app96_private'::regnamespace
    and relname in ('d4_added','d3_extra','d4_consent','d4_rules') and ((relkind='r' and not relrowsecurity)
    or has_table_privilege('authenticated',oid,'select,insert,update,delete')
    or has_table_privilege('anon',oid,'select,insert,update,delete')))
 or exists(select from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d4'
   and (has_function_privilege('anon',oid,'execute') or
    has_function_privilege('authenticated',oid,'execute')<>(proname in ('d4_progress','d4_score'))))
 or exists(select from pg_proc where oid in ('public.admissions_score(jsonb)'::regprocedure,
    'public.admissions_progress(jsonb)'::regprocedure) and (prosecdef or prosrc not like '%app96_private.d4_%'
    or has_function_privilege('anon',oid,'execute') or not has_function_privilege('authenticated',oid,'execute')))
 then raise exception 'D4_POST'; end if;
end $$;
