-- Separate D3 delta. No legacy catalog activation in this transaction.
do $guard$
begin
 if to_regclass('app96_private.d2_rules') is null
 or to_regclass('app96_private.d3_added') is not null
 or exists(select from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d3')
 or to_regprocedure('public.admissions_progress(jsonb)') is null
 or to_regprocedure('public.admissions_score(jsonb)') is null then raise exception 'D3_DEPENDENCY_OR_COLLISION'; end if;
 if (select count(*) from app96_private.d2_rules)<>880
 or exists(select from pg_proc where oid in ('public.admissions_score(jsonb)'::regprocedure,
   'public.admissions_progress(jsonb)'::regprocedure) and (prosecdef or prosrc not like '%app96_private.d2_%'
     or has_function_privilege('anon',oid,'execute') or not has_function_privilege('authenticated',oid,'execute')))
 or (select count(*) from pg_trigger where tgfoid='app96_private.d2_changed()'::regprocedure and tgenabled='O')<>6
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
 and tgfoid='app96_private.erase()'::regprocedure and tgenabled='O')
 or exists(select from pg_class where relnamespace='app96_private'::regnamespace and
 relname in ('qa','d2_follow','d2_history') and (not relrowsecurity or
 has_table_privilege('authenticated',oid,'select,insert,update,delete') or has_table_privilege('anon',oid,'select,insert,update,delete')))
 then raise exception 'D3_GUARD'; end if;
end $guard$;
