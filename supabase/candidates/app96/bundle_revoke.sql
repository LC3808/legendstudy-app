-- Retain all goal revisions and erasure triggers. Withdraw RPC execution only.
revoke execute on function public.app96_study_goal(integer,integer,integer),
 public.app96_grade_goal(uuid,integer,integer,integer,text,integer,integer,boolean),
 app96_private.goal(integer,integer,integer),
 app96_private.grade_target(uuid,integer,integer,integer,text,integer,integer,boolean)
 from public,anon,authenticated;
do $withdraw$
begin
 if exists(select from pg_proc where
      ((pronamespace='public'::regnamespace and proname in ('app96_study_goal','app96_grade_goal'))
      or (pronamespace='app96_private'::regnamespace and proname in ('goal','grade_target')))
      and (has_function_privilege('anon',oid,'execute') or has_function_privilege('authenticated',oid,'execute')))
 then raise exception 'APP96_GOAL_WITHDRAWAL_FAILED'; end if;
end $withdraw$;
