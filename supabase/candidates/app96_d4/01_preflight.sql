-- Separate D4 delta. No legacy catalog activation in this transaction.
do $guard$
begin
 if to_regclass('app96_private.d3_rules') is null
 or to_regclass('app96_private.d4_added') is not null
 or exists(select from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d4')
 or to_regprocedure('public.admissions_progress(jsonb)') is null
 or to_regprocedure('public.admissions_score(jsonb)') is null then raise exception 'D4_DEPENDENCY_OR_COLLISION'; end if;
 if to_regclass('app96_private.d3_extra') is null
 or not exists(select from pg_attribute where attrelid='public.admission_tracks'::regclass and attname='phase' and not attisdropped)
 or (select count(*) from app96_private.d3_rules)<>951
 or exists(select from pg_proc where oid in ('public.admissions_score(jsonb)'::regprocedure,
   'public.admissions_progress(jsonb)'::regprocedure) and (prosecdef or prosrc not like '%app96_private.d3_%'
     or has_function_privilege('anon',oid,'execute') or not has_function_privilege('authenticated',oid,'execute')))
 or (select count(*) from pg_trigger where tgfoid='app96_private.d2_changed()'::regprocedure and tgenabled='O')<>7
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
 and tgfoid='app96_private.erase()'::regprocedure and tgenabled='O')
 or exists(select from pg_class where relnamespace='app96_private'::regnamespace and
 relname in ('qa','d2_follow','d2_history') and (not relrowsecurity or
 has_table_privilege('authenticated',oid,'select,insert,update,delete') or has_table_privilege('anon',oid,'select,insert,update,delete')))
 then raise exception 'D4_GUARD'; end if;
end $guard$;
