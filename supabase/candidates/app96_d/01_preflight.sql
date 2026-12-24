-- Run after APP96 and first-install M9.4, before adding QA accounts.
do $guard$
begin
 if to_regclass('app96_private.qa') is null
    or to_regclass('app96_private.m9_tags') is null
    or to_regprocedure('auth.uid()') is null
    or not has_schema_privilege('authenticated','app96_private','usage')
    or not exists (select from pg_attribute where attrelid='auth.users'::regclass
                   and attname='deleted_at' and not attisdropped)
    or to_regprocedure('public.account_service_allowed()') is null
    or to_regprocedure('public.app96_grade_goal(uuid,integer,integer,integer,text,integer,integer,boolean)') is null
    or to_regclass('app96_private.admission_d') is not null
    or exists (select from pg_proc where pronamespace='public'::regnamespace and proname='admissions_score')
    or not exists (select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
       and tgname='app96_erase' and tgenabled='O' and tgfoid='app96_private.erase()'::regprocedure)
 then raise exception 'APP96_D_DEPENDENCY_OR_COLLISION'; end if;
 if not (select relrowsecurity from pg_class where oid='app96_private.qa'::regclass)
    or has_table_privilege('authenticated','app96_private.qa','select,insert,update,delete')
    or has_table_privilege('anon','app96_private.qa','select,insert,update,delete')
 then raise exception 'APP96_D_ACCESS'; end if;
end $guard$;
