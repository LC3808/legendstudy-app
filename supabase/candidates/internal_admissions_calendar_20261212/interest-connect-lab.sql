-- Optional, only after LAB domain installation. No new tables or data mutation.
begin;
do $$begin
 if to_regprocedure('admissions_private.interest_changed()') is null or to_regclass('public.internal_admissions_goals') is null then raise exception 'LAB_CALENDAR_DEPENDENCY_MISSING';end if;
 if not exists(select 1 from pg_trigger where tgname='admission_goal_calendar_sync' and tgrelid='public.internal_admissions_goals'::regclass) then
 create trigger admission_goal_calendar_sync after insert or update or delete on public.internal_admissions_goals for each row execute function admissions_private.interest_changed();end if;
end $$;
commit;
