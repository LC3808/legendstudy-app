begin;
select pg_advisory_xact_lock(122901,120108);
do $$begin
 if (select enabled or notifications_enabled from badge_private.control) or(select enabled from badge_private.executor_control) or exists(select 1 from cron.job where jobid=(select job_id from badge_private.executor_control)and active)then raise exception 'ALL_GATES_OFF_REQUIRED';end if;
 if to_regclass('badge_private.period_patch_backup') is null then raise exception 'INSTALL_REQUIRED';end if;
 if not exists(select 1 from badge_private.period_patch_backup where md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))in(applied_md5,md5(process_one_definition))) then raise exception 'ENGINE_DRIFT_STOP';end if;
end$$;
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

commit;
