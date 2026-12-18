-- H candidate; Owner approval required. G must already be installed OFF.
-- No policy approval, award, source mutation or notification is performed here.
begin;
set local lock_timeout='5s';
set local statement_timeout='30s';
do $$begin
 if to_regprocedure('badge_private.process_ready(integer,timestamp with time zone)')is null or to_regprocedure('badge_private.deliver_notifications(integer)')is null then raise exception 'G_REQUIRED';end if;
 if exists(select 1 from badge_private.control where enabled or notifications_enabled)then raise exception 'G_MUST_BE_OFF';end if;
 if to_regprocedure('cron.schedule_in_database(text,text,text,text,text,boolean)')is null then raise exception 'PG_CRON_REQUIRED';end if;
 if exists(select 1 from pg_roles where rolname='legend_badge_executor')or to_regclass('badge_private.executor_control')is not null or exists(select 1 from cron.job where jobname='legendstudy-badge-v1')then raise exception 'H_COLLISION_USE_REAPPLY';end if;
end$$;
create role legend_badge_executor nologin nosuperuser nocreatedb nocreaterole noinherit noreplication nobypassrls;
do $$begin execute format('grant legend_badge_executor to %I',current_user);end$$;
create table badge_private.executor_control(singleton boolean primary key default true check(singleton),enabled boolean not null default false,job_id bigint not null,executor_owner name not null,approval_reference text);
create table badge_private.executor_runs(id bigint generated always as identity primary key,started_at timestamptz not null,finished_at timestamptz not null default clock_timestamp(),processed integer not null,delivered integer not null,error_code text);
alter table badge_private.executor_control enable row level security;
alter table badge_private.executor_runs enable row level security;
revoke all on badge_private.executor_control,badge_private.executor_runs from public,anon,authenticated,service_role,legend_badge_executor;
revoke all on sequence badge_private.executor_runs_id_seq from public,anon,authenticated,service_role,legend_badge_executor;
-- The NOLOGIN role can call only this parameterless private entry point. It has
-- no table/source/grant/cron privilege. Definer is the installing DB operator.
create function badge_private.executor_tick()returns jsonb language plpgsql security definer set search_path='' as $$
declare started timestamptz=clock_timestamp();r jsonb;n integer=0;err text;
begin
 if not pg_try_advisory_xact_lock(122901,902406)then return '{"status":"busy"}';end if;
 if not exists(select 1 from badge_private.executor_control where singleton and enabled)then return '{"status":"disabled"}';end if;
 if not exists(select 1 from badge_private.control c join badge_private.policies p on p.version=c.policy_version where c.enabled and p.approved)then return '{"status":"policy_disabled"}';end if;
 begin
  r=badge_private.process_ready(10,started);
  n=badge_private.deliver_notifications(10);
 exception when others then
  get stacked diagnostics err=returned_sqlstate;
  insert into badge_private.executor_runs(started_at,processed,delivered,error_code)values(started,0,0,err);
  return jsonb_build_object('status','error','sqlstate',err);
 end;
 -- Empty polls create no audit rows; individual attempts/source audit remain in G.
 if jsonb_array_length(r)>0 or n>0 then insert into badge_private.executor_runs(started_at,processed,delivered)values(started,jsonb_array_length(r),n);end if;
 return jsonb_build_object('status','complete','processed',jsonb_array_length(r),'delivered',n);
end$$;
revoke all on function badge_private.executor_tick()from public,anon,authenticated,service_role;
grant usage on schema badge_private to legend_badge_executor;
grant execute on function badge_private.executor_tick()to legend_badge_executor;
-- NULL username selects the invoking owner; an explicit username requires superuser.
insert into badge_private.executor_control(singleton,enabled,job_id,executor_owner)
select true,false,cron.schedule_in_database('legendstudy-badge-v1','*/2 * * * *',
 'SET LOCAL ROLE legend_badge_executor; SET LOCAL statement_timeout=''45s''; SELECT badge_private.executor_tick();',current_database(),NULL,false),current_user;
commit;
