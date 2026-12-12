begin;
create or replace function admissions_private.interest_calendar_enabled()returns boolean language sql stable security definer set search_path='' as $$select false$$;
do $$declare u uuid;begin
 for u in select user_id from public.student_target_universities union select owner_id from public.student_schedule_preferences order by 1 loop
 perform admissions_private.sync_owner(u);end loop;end $$;
commit;
