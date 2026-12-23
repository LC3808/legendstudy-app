-- Included only inside the pinned Track C transaction.
do $pre$
begin
 if to_regnamespace('app96_private') is not null
 or exists(select from pg_proc where pronamespace='public'::regnamespace
           and proname in ('app96_study_goal','app96_grade_goal'))
 or to_regprocedure('auth.uid()') is null
 or to_regprocedure('public.account_service_allowed()') is null
 or not exists(select from pg_attribute where attrelid='auth.users'::regclass
               and attname='id' and atttypid='uuid'::regtype and not attisdropped)
 or not exists(select from pg_attribute where attrelid='public.account_deletion_requests'::regclass
               and attname='subject_id' and atttypid='uuid'::regtype and not attisdropped)
 or not exists(select from pg_attribute where attrelid='public.account_deletion_requests'::regclass
               and attname='phase' and not attisdropped)
 or exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
           and tgname='app96_erase')
 then raise exception 'APP96_GOAL_CONTRACT_CHANGED'; end if;
end $pre$;
