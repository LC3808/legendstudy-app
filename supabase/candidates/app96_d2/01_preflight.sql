-- Delta only. Never replay Track C, APP96/M9 or Track D.
do $guard$
begin
 if to_regclass('app96_private.admission_d') is null
 or to_regprocedure('public.admissions_score(jsonb)') is null
 or to_regclass('admissions_private.track_c_review_20261223') is null
 or to_regprocedure('public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid)') is null
 or to_regclass('app96_private.d2_follow') is not null
 or exists(select from pg_proc where pronamespace='public'::regnamespace and proname='admissions_progress')
 then raise exception 'D2_DEPENDENCY_OR_COLLISION'; end if;
 if (select count(*) from app96_private.admission_d where rule->>'revision'='d-20261224.1')<>89
 or has_function_privilege('anon','public.admissions_score(jsonb)','execute')
 or not has_function_privilege('authenticated','public.admissions_score(jsonb)','execute')
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
 and tgname='app96_erase' and tgenabled='O')
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
 and tgname='app96_erase' and tgfoid='app96_private.erase()'::regprocedure)
 or not exists(select from pg_class where oid='app96_private.qa'::regclass and relrowsecurity)
 or has_table_privilege('authenticated','app96_private.qa','select,insert,update,delete')
 then raise exception 'D2_GUARD_CHANGED'; end if;
end $guard$;
