-- Before enabling QA accounts. Do not add accounts in this transaction.
do $post$
begin
 if exists(select from app96_private.qa)
 or (select count(*) from pg_class where relnamespace='app96_private'::regnamespace
     and relname in ('qa','study_goal','grade_goal') and relrowsecurity
     and not has_table_privilege('authenticated',oid,'select,insert,update,delete')
     and not has_table_privilege('anon',oid,'select,insert,update,delete'))<>3
 or (select count(*) from pg_proc where pronamespace='public'::regnamespace
     and proname in ('app96_study_goal','app96_grade_goal') and not prosecdef
     and has_function_privilege('authenticated',oid,'execute')
     and not has_function_privilege('anon',oid,'execute'))<>2
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
     and tgname='app96_erase' and tgenabled='O' and tgfoid='app96_private.erase()'::regprocedure)
 then raise exception 'APP96_GOAL_GUARD_CHANGED'; end if;
end $post$;
