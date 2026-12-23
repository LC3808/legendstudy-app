-- CANDIDATE ONLY. Separate Owner approval required. Install only with all gates OFF.
begin;
set local lock_timeout='5s';
select pg_advisory_xact_lock(122901,120108);
do $$begin
 if (select enabled or notifications_enabled from badge_private.control) or (select enabled from badge_private.executor_control) or exists(select 1 from cron.job where jobid=(select job_id from badge_private.executor_control) and active) then raise exception 'ALL_BADGE_GATES_MUST_BE_OFF';end if;
 if md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))<>'a45a29db452aca46704a18054d24e20a' then raise exception 'ENGINE_BASELINE_CHANGED';end if;
 if exists(select 1 from badge_private.celebrations where source='backfill' group by user_id having count(*)>1) then raise exception 'EXISTING_BACKFILL_BUNDLE_CONFLICT';end if;
 if to_regclass('badge_private.period_attainments') is not null then raise exception 'ALREADY_INSTALLED_USE_VERIFIED_REAPPLY';end if;
end$$;
create table badge_private.period_attainments(
 user_id uuid not null references auth.users on delete cascade,
 badge_key text not null, rule_version integer not null,
 period_kind text not null check(period_kind in ('day','month')),period_start date not null,
 first_observed_at timestamptz not null default clock_timestamp(), first_cutoff timestamptz not null,
 initial_seconds numeric not null, current_seconds numeric not null, source_qualifies boolean not null,
 evidence_digest text not null, state text not null default 'ACTIVE' check(state in('ACTIVE','REVOKED')),
 primary key(user_id,badge_key,period_kind,period_start),foreign key(badge_key,rule_version)references badge_private.catalog,
 check(period_kind<>'month' or extract(day from period_start)=1));
create table badge_private.period_events(
 id bigint generated always as identity primary key,
 user_id uuid not null,badge_key text not null,period_kind text not null,period_start date not null,
 event_type text not null check(event_type in('OBSERVED','SOURCE_CORRECTED','REVOKED')),
 details jsonb not null,recorded_at timestamptz not null default clock_timestamp(),
 foreign key(user_id,badge_key,period_kind,period_start)references badge_private.period_attainments on delete cascade);
create index badge_period_events_owner on badge_private.period_events(user_id,badge_key,period_start,id);
create table badge_private.period_patch_backup(singleton boolean primary key check(singleton),process_one_definition text not null,applied_md5 text);
insert into badge_private.period_patch_backup(singleton,process_one_definition) values(true,pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure));
alter table badge_private.period_attainments enable row level security;
alter table badge_private.period_events enable row level security;
alter table badge_private.period_patch_backup enable row level security;
revoke all on badge_private.period_attainments,badge_private.period_events,badge_private.period_patch_backup from public,anon,authenticated,service_role;
create unique index badge_backfill_bundle_once on badge_private.celebrations(user_id) where source='backfill';
revoke all on sequence badge_private.period_events_id_seq from public,anon,authenticated,service_role;
-- One derivation reused for isolated dry-run and executor cache. No new grading engine.
create function badge_private.period_candidates(p_user uuid,p_cutoff timestamptz,p_version integer,p_cached boolean default false)
returns table(badge_key text,period_kind text,period_start date,seconds numeric,threshold numeric,evidence_digest text)
language sql stable set search_path='' as $$
 with days as materialized(
 select day,ms from badge_private.daily where p_cached and user_id=p_user and day<=(p_cutoff at time zone 'Asia/Seoul')::date
 union all select day,ms from badge_private.daily_source(p_user,p_cutoff) where not p_cached),
 periods as(select 'day'::text kind,day start,sum(ms)/1000.0 seconds,md5(jsonb_agg(jsonb_build_array(day,ms)order by day)::text) digest from days group by day
 union all select 'month',date_trunc('month',day::timestamp)::date,sum(ms)/1000.0,md5(jsonb_agg(jsonb_build_array(day,ms)order by day)::text)from days group by date_trunc('month',day::timestamp))
 select c.badge_key,p.kind,p.start,p.seconds,c.threshold,p.digest from periods p join badge_private.catalog c on c.metric=p.kind and c.rule_version=p_version and not c.hold
$$;
create function badge_private.sync_periods(p_user uuid,p_cutoff timestamptz,p_version integer,p_revision bigint)
returns void language plpgsql set search_path='' as $$
declare r record;old badge_private.period_attainments; qualifies boolean;new_seconds numeric;digest text;
begin
 -- Existing process_one holds the per-user job row lock before this private function.
 for r in
 with candidate as materialized(select * from badge_private.period_candidates(p_user,p_cutoff,p_version,true))
 select coalesce(c.badge_key,a.badge_key)badge_key,coalesce(c.period_kind,a.period_kind)period_kind,coalesce(c.period_start,a.period_start)period_start,c.seconds,c.threshold,c.evidence_digest
 from candidate c full join (select * from badge_private.period_attainments where user_id=p_user)a using(badge_key,period_kind,period_start)
 where c.seconds>=c.threshold or a.user_id is not null
 loop
 new_seconds=coalesce(r.seconds,0);qualifies=coalesce(r.seconds>=r.threshold,false);digest=coalesce(r.evidence_digest,md5('[]'));
 select * into old from badge_private.period_attainments where user_id=p_user and badge_key=r.badge_key and period_kind=r.period_kind and period_start=r.period_start for update;
 if not found then
 insert into badge_private.period_attainments(user_id,badge_key,rule_version,period_kind,period_start,first_cutoff,initial_seconds,current_seconds,source_qualifies,evidence_digest)
 values(p_user,r.badge_key,p_version,r.period_kind,r.period_start,p_cutoff,new_seconds,new_seconds,qualifies,digest);
 insert into badge_private.period_events(user_id,badge_key,period_kind,period_start,event_type,details) values(p_user,r.badge_key,r.period_kind,r.period_start,'OBSERVED',jsonb_build_object('revision',p_revision,'cutoff',p_cutoff,'seconds',new_seconds,'digest',digest));
 elsif (old.current_seconds,old.source_qualifies,old.evidence_digest) is distinct from(new_seconds,qualifies,digest) then
 update badge_private.period_attainments set current_seconds=new_seconds,source_qualifies=qualifies,evidence_digest=digest where user_id=p_user and badge_key=r.badge_key and period_kind=r.period_kind and period_start=r.period_start;
 insert into badge_private.period_events(user_id,badge_key,period_kind,period_start,event_type,details) values(p_user,r.badge_key,r.period_kind,r.period_start,'SOURCE_CORRECTED',jsonb_build_object('revision',p_revision,'cutoff',p_cutoff,'old_seconds',old.current_seconds,'seconds',new_seconds,'old_digest',old.evidence_digest,'digest',digest,'qualifies',qualifies));
 end if;
 end loop;
end$$;
create function badge_private.invalidate_period(p_user uuid,p_badge text,p_kind text,p_start date,p_reason text,p_approval text)
returns boolean language plpgsql set search_path='' as $$
begin
 if coalesce(length(trim(p_reason)),0)<10 or coalesce(length(trim(p_approval)),0)<5 then raise invalid_parameter_value;end if;
 update badge_private.period_attainments set state='REVOKED' where user_id=p_user and badge_key=p_badge and period_kind=p_kind and period_start=p_start and state='ACTIVE';
 if not found then return false;end if;
 insert into badge_private.period_events(user_id,badge_key,period_kind,period_start,event_type,details)values(p_user,p_badge,p_kind,p_start,'REVOKED',jsonb_build_object('reason',p_reason,'approval',p_approval,'actor',session_user));
 return true;
end$$;
-- Lifetime award remains separate: period invalidation never silently rewrites award history.
create view badge_private.period_totals as select user_id,badge_key,count(*)filter(where state='ACTIVE')attainment_count,array_agg(period_start order by period_start)filter(where state='ACTIVE')attained_periods from badge_private.period_attainments group by user_id,badge_key;
revoke all on badge_private.period_totals from public,anon,authenticated,service_role;
revoke all on function badge_private.period_candidates(uuid,timestamptz,integer,boolean),badge_private.sync_periods(uuid,timestamptz,integer,bigint),badge_private.invalidate_period(uuid,text,text,date,text,text)from public,anon,authenticated,service_role;
create or replace function badge_private.process_one(p_user uuid,p_cutoff timestamptz default clock_timestamp())
returns jsonb language plpgsql set search_path='' as $$
declare j badge_private.jobs; ctrl badge_private.control; cfg jsonb; m jsonb; c record; v numeric; q numeric; a uuid; keys text[]='{}'; cel uuid; achieved timestamptz;
begin
 select * into ctrl from badge_private.control where singleton for share;
 if not ctrl.enabled then return '{"status":"disabled"}';end if;
 select definition into cfg from badge_private.policies where version=ctrl.policy_version and approved;
 if cfg is null or cfg->>'periodicity'<>'lifetime' or cfg->>'correction'<>'preserve' then raise exception 'UNAPPROVED_OR_UNSUPPORTED_POLICY';end if;
 select * into j from badge_private.jobs where user_id=p_user and status='pending' and attempts<5 and next_attempt_at<=clock_timestamp() for update skip locked;
 if not found then return '{"status":"not_ready"}';end if;
 if not account_private.allowed(p_user) then
 -- Quarantine ineligible accounts so the bounded queue cannot repeatedly select
 -- them ahead of eligible users. Preserve source/attempt history; no award/ACK.
 update badge_private.jobs set status='failed',last_error='ACCOUNT_BLOCKED'where user_id=p_user;
 return '{"status":"account_blocked"}';end if;
 begin
 delete from badge_private.daily where user_id=p_user and day between j.dirty_from and j.dirty_to;
 insert into badge_private.daily(user_id,day,ms,revision)select p_user,day,ms,j.revision from badge_private.daily_source(p_user,p_cutoff,j.dirty_from,j.dirty_to);
 perform badge_private.sync_periods(p_user,p_cutoff,ctrl.policy_version,j.revision);
 m=badge_private.metrics(p_user,p_cutoff,ctrl.policy_version,true);
 for c in select * from badge_private.catalog where rule_version=ctrl.policy_version and not hold order by number loop
 v=coalesce((m->>c.metric)::numeric,0);q=coalesce((m->>case when c.metric in ('streak','day','month') then 'max_'||c.metric else c.metric end)::numeric,0);
 insert into badge_private.progress values(p_user,c.badge_key,c.rule_version,v,q,p_cutoff,j.revision)on conflict(user_id,badge_key)do update set rule_version=excluded.rule_version,value=excluded.value,qualifying_value=excluded.qualifying_value,computed_at=excluded.computed_at,source_revision=excluded.source_revision;
 if q>=c.threshold then
 achieved=case when c.metric in ('first','essay_first','essay_revision') then(m->>(c.metric||'_at'))::timestamptz else null end;
 insert into badge_private.awards(user_id,badge_key,rule_version,achieved_at,source,evidence_digest,observed_cutoff)values(p_user,c.badge_key,c.rule_version,achieved,j.source,m->>'source_digest',p_cutoff)on conflict(user_id,badge_key,award_key)do nothing returning id into a;
 if found then
 insert into badge_private.award_events(award_id,event_type,reason,source_revision)values(a,'AWARDED','qualified source projection',j.revision);
 keys=array_append(keys,c.badge_key);
 end if;end if;
 end loop;
 if cardinality(keys)>0 then
 if j.source='backfill' and exists(select 1 from badge_private.celebrations where user_id=p_user and source='backfill') then raise exception 'BACKFILL_BUNDLE_ALREADY_FINALIZED';end if;
 insert into badge_private.celebrations(user_id,badge_keys,source)values(p_user,keys,j.source)returning id into cel;
 insert into badge_private.notification_outbox(id,user_id)values(cel,p_user);
 end if;
 update badge_private.jobs set status='complete',computed_at=p_cutoff,last_error=null where user_id=p_user;
 return jsonb_build_object('status','complete','new_awards',cardinality(keys),'badge_keys',keys,'metrics',m);
 exception when others then
 update badge_private.jobs set attempts=attempts+1,status=case when attempts+1>=5 then 'failed' else 'pending' end,next_attempt_at=clock_timestamp()+make_interval(secs=>least(60*power(2,attempts)::integer,3600)),last_error=sqlstate where user_id=p_user;
 return jsonb_build_object('status','retry','sqlstate',sqlstate);
 end;
end$$;

update badge_private.period_patch_backup set applied_md5=md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure));
commit;
