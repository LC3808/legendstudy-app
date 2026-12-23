-- Candidate only. Install atomically. An empty allowlist denies every account.
begin;
create schema app96_private;
revoke all on schema app96_private from public,anon,authenticated;
create table app96_private.qa (
 owner_id uuid primary key references auth.users(id) on delete cascade
);
create table app96_private.study_goal (
 owner_id uuid not null references auth.users(id) on delete cascade,
 revision integer not null check(revision>0),
 daily_minutes integer not null check(daily_minutes between 0 and 1440),
 weekly_minutes integer not null check(weekly_minutes between 0 and 10080),
 recorded_at timestamptz not null default clock_timestamp(),
 primary key(owner_id,revision)
);
alter table app96_private.qa enable row level security;
alter table app96_private.study_goal enable row level security;
revoke all on all tables in schema app96_private from public,anon,authenticated;

create function app96_private.goal(p_expected integer,p_daily integer,p_weekly integer)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 u uuid:=auth.uid();
 current_goal app96_private.study_goal%rowtype;
begin
 if u is null or public.account_service_allowed() is not true then
  raise insufficient_privilege;
 end if;
 perform 1 from app96_private.qa where owner_id=u for update;
 if not found then raise insufficient_privilege; end if;
 select * into current_goal from app96_private.study_goal
 where owner_id=u order by revision desc limit 1;
 if p_expected is null and p_daily is null and p_weekly is null then
  if not found then return jsonb_build_object('revision',0); end if;
  return to_jsonb(current_goal)-'owner_id';
 end if;
 if p_expected is null or p_daily is null or p_weekly is null or
    p_daily not between 0 and 1440 or p_weekly not between 0 and 10080 then
  raise invalid_parameter_value;
 end if;
 if p_expected<>coalesce(current_goal.revision,0) then
  raise exception 'GOAL_REVISION_CONFLICT' using errcode='40001';
 end if;
 insert into app96_private.study_goal(owner_id,revision,daily_minutes,weekly_minutes)
 values(u,p_expected+1,p_daily,p_weekly) returning * into current_goal;
 return to_jsonb(current_goal)-'owner_id';
end$$;
revoke all on function app96_private.goal(integer,integer,integer) from public,anon,authenticated;
grant usage on schema app96_private to authenticated;
grant execute on function app96_private.goal(integer,integer,integer) to authenticated;
create function public.app96_study_goal(p_expected integer default null,p_daily integer default null,p_weekly integer default null)
returns jsonb language sql security invoker set search_path='' as $$
 select app96_private.goal(p_expected,p_daily,p_weekly);
$$;
revoke all on function public.app96_study_goal(integer,integer,integer) from public,anon,authenticated;
grant execute on function public.app96_study_goal(integer,integer,integer) to authenticated;
create function app96_private.erase() returns trigger language plpgsql security definer set search_path='' as $$
begin
 delete from app96_private.qa where owner_id=old.subject_id;
 delete from app96_private.study_goal where owner_id=old.subject_id;
 return null;
end$$;
revoke all on function app96_private.erase() from public,anon,authenticated;
create trigger app96_erase after update of phase on public.account_deletion_requests
 for each row when(old.phase='PERSONAL' and new.phase='STORAGE')
 execute function app96_private.erase();
commit;
