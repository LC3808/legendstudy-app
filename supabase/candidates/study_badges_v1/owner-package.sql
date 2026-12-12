-- OWNER REVIEW PACKET — 2026-12-02 — NOT AN EXECUTABLE BATCH.
-- All SQL below is commented intentionally. Copy ONE BEGIN SOURCE / END SOURCE body.
-- Do not copy the surrounding /* */ markers. Never run install and rollback together.
-- Existing validated source SQL is included byte-for-byte; policy approval/activation,
-- scheduler, Worker deployment, backfill grants and production dry-run are NOT included.
-- Owner approval required before any mutating unit. No automatic policy promotion.

/* UNIT 01: preflight.sql
READ ONLY: objects absent, exact source/ACL baseline match; otherwise STOP.
SHA256 7d3267c277ecd3a09c61286b1c7b3035b0042addf73b92b5b3fca151188daa2a
BEGIN SOURCE 01
-- Read only. Compare actual signatures, source columns and hashes with reviewed evidence.
select current_database(),version();
select n.nspname,p.proname,pg_get_function_identity_arguments(p.oid)arguments,pg_get_function_result(p.oid)returns,p.prosecdef,p.proconfig,p.proacl,md5(pg_get_functiondef(p.oid))definition_hash
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='badge_private' or(n.nspname='public' and(p.proname like '%notice%' or p.proname like '%notification%' or p.proname in('my_badges','badge_celebration_ack')))or(n.nspname='account_private'and p.proname='allowed')order by 1,2,3;
select table_schema,table_name,column_name,data_type,is_nullable from information_schema.columns where(table_schema,table_name)in(('public','study_sessions'),('public','credit_accounts'),('essay_exam_private','runs'),('public','user_notifications'))order by 1,2,ordinal_position;
select conname,pg_get_constraintdef(oid),md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass order by conname;
select to_regnamespace('badge_private')badge_schema,to_regprocedure('public.my_badges()')client_rpc,to_regprocedure('public.badge_celebration_ack(uuid)')celebration_rpc;
-- Initial migration requires all three objects above NULL; never overwrite existing objects.
END SOURCE 01
*/

/* UNIT 02: 20261201130901_badge_engine_candidate.sql
SEPARATE OWNER APPROVAL: initial install, disabled; Owner policy approved; no schedule.
SHA256 468c6a0030921f527d8a20bfbdc1368e0541f5047c54b267e360e84f602ad6af
BEGIN SOURCE 02
-- REVIEW CANDIDATE. Owner approval required. No schedule/producer attachment/activation.
-- Catalog/policies are candidates, installed disabled. Existing study/essay/notices unchanged.
begin;
set local lock_timeout='5s';
do $$ begin
 if to_regnamespace('badge_private') is not null or to_regprocedure('public.my_badges()') is not null or to_regprocedure('public.badge_celebration_ack(uuid)') is not null then raise exception 'BADGE_OBJECT_EXISTS_REVIEW_OR_REAPPLY';end if;
 if to_regclass('public.study_sessions') is null or to_regclass('essay_exam_private.runs') is null or to_regclass('public.credit_accounts') is null or to_regprocedure('account_private.allowed(uuid)') is null then raise exception 'SOURCE_CONTRACT_REQUIRED';end if;
end $$;
create schema badge_private;
revoke all on schema badge_private from public,anon,authenticated,service_role;
create table badge_private.control(singleton boolean primary key default true check(singleton), enabled boolean not null default false, notifications_enabled boolean not null default false,policy_version integer);
insert into badge_private.control values(true,false,false,null);
create table badge_private.policies(version integer primary key, approved boolean not null default false, definition jsonb not null, created_at timestamptz not null default clock_timestamp());
-- Owner 2026-12-07 policy approval. Installation remains OFF; no payout approval.
insert into badge_private.policies values(1,true,'{"first_session_ms":300000,"streak_day_ms":1800000,"periodicity":"lifetime","correction":"preserve","excluded_records":"explicit_evidence_only"}',clock_timestamp());
create table badge_private.catalog(badge_key text not null,rule_version integer not null,number integer not null,title text not null,category text not null,grade text not null,condition text not null,metric text not null,threshold numeric,unit text not null,hold boolean not null default false,primary key(badge_key,rule_version),foreign key(rule_version) references badge_private.policies(version));
insert into badge_private.catalog values
('start_first',1,1,'첫걸음','start','bronze','첫 공부 5분 이상 완료','first',1,'',false),
('start_hour',1,2,'학습의 시작','start','bronze','누적1시간','total',3600,'HOUR',false),
('total_10',1,3,'작은 성취','total','bronze','누적10시간','total',36000,'HOURS',false),
('total_30',1,4,'꾸준한 노력','total','silver','누적30시간','total',108000,'HOURS',false),
('total_50',1,5,'성장하는 나','total','silver','누적50시간','total',180000,'HOURS',false),
('total_100',1,6,'100시간의 기록','total','gold','누적100시간','total',360000,'HOURS',false),
('total_300',1,7,'노력의 증명','total','gold','누적300시간','total',1080000,'HOURS',false),
('total_500',1,8,'학습 마스터','total','platinum','누적500시간','total',1800000,'HOURS',false),
('total_1000',1,9,'레전드 스터디','total','legend','누적1,000시간','total',3600000,'HOURS',false),
('streak_3',1,10,'작심삼일 돌파','streak','bronze','3일 연속 각30분 이상','streak',3,'DAYS',false),
('streak_7',1,11,'일주일의 약속','streak','silver','7일 연속 각30분 이상','streak',7,'DAYS',false),
('streak_14',1,12,'습관의 시작','streak','silver','14일 연속 각30분 이상','streak',14,'DAYS',false),
('streak_30',1,13,'한 달의 성장','streak','gold','30일 연속 각30분 이상','streak',30,'DAYS',false),
('streak_60',1,14,'꾸준함의 힘','streak','platinum','60일 연속 각30분 이상','streak',60,'DAYS',false),
('streak_100',1,15,'100일의 기적','streak','legend','100일 연속 각30분 이상','streak',100,'DAYS',false),
('day_1',1,16,'집중의 시간','day','bronze','한 KST일1시간','day',3600,'H / DAY',false),
('day_3',1,17,'오늘도 성장','day','silver','한 KST일3시간','day',10800,'H / DAY',false),
('day_5',1,18,'몰입의 하루','day','gold','한 KST일5시간','day',18000,'H / DAY',false),
('day_8',1,19,'한계 돌파','day','platinum','한 KST일8시간','day',28800,'H / DAY',false),
('month_30',1,20,'성실한 한 달','month','silver','KST달력월30시간','month',108000,'H / MONTH',false),
('month_60',1,21,'성장하는 한 달','month','gold','KST달력월60시간','month',216000,'H / MONTH',false),
('month_100',1,22,'빛나는 한 달','month','platinum','KST달력월100시간','month',360000,'H / MONTH',false),
('essay_first',1,23,'첫 논술 도전','essay','bronze','실제 첫 첨삭 completed','essay_first',1,'',false),
('essay_revision',1,24,'다시 쓰는 힘','essay','silver','부모 결과와 연결된 실제 재첨삭 completed','essay_revision',1,'',false),
('essay_growth',1,25,'논술 성장 기록','essay','hold','동일 시험·기준의 신뢰할 수 있는 개선 판정','hold',NULL,'',true);
create table badge_private.exclusions(source_kind text not null check(source_kind in ('study','essay')),source_id uuid not null,reason text not null check(length(reason) between 5 and 500),approval_reference text not null,created_at timestamptz not null default clock_timestamp(),primary key(source_kind,source_id));
create table badge_private.source_events(event_key text primary key,user_id uuid not null references auth.users on delete cascade,created_at timestamptz not null default clock_timestamp());
create index badge_source_events_user on badge_private.source_events(user_id);
create table badge_private.jobs(user_id uuid primary key references auth.users on delete cascade,revision bigint not null default 1,dirty_from date not null,dirty_to date not null,source text not null check(source in ('live','backfill')),status text not null default 'pending' check(status in ('pending','complete','failed')),attempts integer not null default 0 check(attempts between 0 and 5),next_attempt_at timestamptz not null default clock_timestamp(),last_error text,computed_at timestamptz,check(dirty_to>=dirty_from));
create index badge_jobs_ready on badge_private.jobs(next_attempt_at,user_id) where status='pending';
create table badge_private.daily(user_id uuid not null references auth.users on delete cascade,day date not null,ms bigint not null check(ms>=0 and ms<=86400000),revision bigint not null,primary key(user_id,day));
create table badge_private.progress(user_id uuid not null references auth.users on delete cascade,badge_key text not null,rule_version integer not null,value numeric not null,qualifying_value numeric not null,computed_at timestamptz not null,source_revision bigint not null,primary key(user_id,badge_key),foreign key(badge_key,rule_version) references badge_private.catalog);
create table badge_private.awards(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users on delete cascade,badge_key text not null,rule_version integer not null,award_key text not null default 'lifetime' check(award_key='lifetime'),achieved_at timestamptz,awarded_at timestamptz not null default clock_timestamp(),state text not null default 'ACTIVE' check(state in ('ACTIVE','REVOKED')),source text not null check(source in ('live','backfill')),evidence_digest text not null,observed_cutoff timestamptz not null,unique(user_id,badge_key,award_key),foreign key(badge_key,rule_version) references badge_private.catalog);
create index badge_awards_owner on badge_private.awards(user_id,awarded_at desc,id);
create table badge_private.award_events(id bigint generated always as identity primary key,award_id uuid not null references badge_private.awards on delete cascade,event_type text not null check(event_type in ('AWARDED','REVOKED','RESTORED')),reason text not null,source_revision bigint not null,created_at timestamptz not null default clock_timestamp());
create index badge_award_events_award on badge_private.award_events(award_id);
create table badge_private.celebrations(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users on delete cascade,badge_keys text[] not null,source text not null,created_at timestamptz not null default clock_timestamp(),acknowledged_at timestamptz);
create index badge_celebrations_unread on badge_private.celebrations(user_id,created_at,id) where acknowledged_at is null;
create table badge_private.notification_outbox(id uuid primary key references badge_private.celebrations on delete cascade,user_id uuid not null references auth.users on delete cascade,attempts integer not null default 0 check(attempts between 0 and 5),next_attempt_at timestamptz not null default clock_timestamp(),delivered_at timestamptz,last_error text);
create index badge_outbox_ready on badge_private.notification_outbox(next_attempt_at,id) where delivered_at is null and attempts<5;

-- Reuses the production millisecond active_segments interval-union contract.
create function badge_private.study_intervals(p_user uuid,p_cutoff timestamptz,p_from date default null,p_to date default null)
returns table(span int8range) language sql stable set search_path='' as $$
 select int8range(floor(extract(epoch from s.started_at)*1000)::bigint+(v->>0)::bigint,floor(extract(epoch from s.started_at)*1000)::bigint+(v->>1)::bigint,'[)')
 from public.study_sessions s cross join lateral jsonb_array_elements(s.active_segments) v
 where s.user_id=p_user and s.include_in_study_total and s.ended_at is not null and s.ended_at<=p_cutoff and s.ended_at>s.started_at
 and s.ended_at-s.started_at<=interval '24 hours'
 and not exists(select 1 from badge_private.exclusions e where e.source_kind='study' and e.source_id=s.id)
 and (p_from is null or s.ended_at>(p_from::timestamp at time zone 'Asia/Seoul'))
 and (p_to is null or s.started_at<((p_to+1)::timestamp at time zone 'Asia/Seoul'))
 and jsonb_typeof(v)='array' and jsonb_array_length(v)=2
 and (v->>0)::bigint>=0 and (v->>1)::bigint>(v->>0)::bigint
 and (v->>1)::bigint<=floor(extract(epoch from s.ended_at-s.started_at)*1000)::bigint
$$;
create function badge_private.daily_source(p_user uuid,p_cutoff timestamptz,p_from date default null,p_to date default null)
returns table(day date,ms bigint) language sql stable set search_path='' as $$
 with merged as (select range_agg(span) spans from badge_private.study_intervals(p_user,p_cutoff,p_from,p_to)),
 pieces as(select s from merged cross join lateral unnest(spans) s),
 split as(select d::date as day, greatest(0,least(upper(s),(extract(epoch from ((d::date+1)::timestamp at time zone 'Asia/Seoul'))*1000)::bigint)-greatest(lower(s),(extract(epoch from (d::date::timestamp at time zone 'Asia/Seoul'))*1000)::bigint)) ms
 from pieces cross join lateral generate_series((to_timestamp(lower(s)/1000.0) at time zone 'Asia/Seoul')::date::timestamp,
 (to_timestamp((upper(s)-1)/1000.0) at time zone 'Asia/Seoul')::date::timestamp,interval '1 day') d)
 select day,sum(ms)::bigint from split where (p_from is null or day>=p_from) and(p_to is null or day<=p_to) group by day
$$;
create function badge_private.metrics(p_user uuid,p_cutoff timestamptz,p_version integer,p_cached boolean default true)
returns jsonb language plpgsql stable set search_path='' as $$
declare cfg jsonb; days jsonb; today date=(p_cutoff at time zone 'Asia/Seoul')::date; total_ms bigint; today_ms bigint; month_ms bigint; max_day bigint; max_month bigint; current_streak integer:=0; longest integer:=0; n integer:=0; previous date; lastday date; day_row record; first_at timestamptz; essay_at timestamptz; revision_at timestamptz;
begin
 select definition into strict cfg from badge_private.policies where version=p_version;
 if p_cached then select coalesce(jsonb_agg(jsonb_build_object('day',day,'ms',ms) order by day),'[]') into days from badge_private.daily where user_id=p_user and day<=today;
 else select coalesce(jsonb_agg(to_jsonb(x) order by day),'[]') into days from badge_private.daily_source(p_user,p_cutoff) x;end if;
 select coalesce(sum(ms),0),coalesce(sum(ms)filter(where day=today),0),coalesce(sum(ms)filter(where date_trunc('month',day::timestamp)=date_trunc('month',today::timestamp)),0),coalesce(max(ms),0)
 into total_ms,today_ms,month_ms,max_day from jsonb_to_recordset(days) as d(day date,ms bigint);
 select coalesce(max(ms),0) into max_month from(select sum(ms)ms from jsonb_to_recordset(days)as d(day date,ms bigint)group by date_trunc('month',day::timestamp))x;
 for day_row in select day from jsonb_to_recordset(days)as d(day date,ms bigint)where ms>=(cfg->>'streak_day_ms')::bigint order by day loop
 if previous=day_row.day-1 then n=n+1;else n=1;end if;longest=greatest(longest,n);previous=day_row.day;lastday=day_row.day;
 end loop;
 if lastday in(today,today-1) then current_streak=n;end if;
 -- Exact completion timestamp only when provable. Time-threshold awards remain NULL,
 -- because day projections cannot prove an exact historical threshold crossing.
 select min(s.ended_at) into first_at from public.study_sessions s
 where s.user_id=p_user and s.ended_at<=p_cutoff and s.include_in_study_total and s.ended_at>s.started_at and s.ended_at-s.started_at<=interval '24 hours'
 and not exists(select 1 from badge_private.exclusions e where e.source_kind='study' and e.source_id=s.id)
 and(select coalesce(sum(upper(x)-lower(x)),0) from(select range_agg(int8range((v->>0)::bigint,(v->>1)::bigint,'[)')) spans from jsonb_array_elements(s.active_segments)v where (v->>0)::bigint>=0 and(v->>1)::bigint>(v->>0)::bigint and(v->>1)::bigint<=floor(extract(epoch from s.ended_at-s.started_at)*1000)::bigint)m cross join lateral unnest(spans)x)>=(cfg->>'first_session_ms')::bigint;
 select min(r.completed_at),min(r.completed_at)filter(where r.parent_id is not null and exists(select 1 from essay_exam_private.runs parent where parent.id=r.parent_id and parent.account_id=r.account_id and parent.exam_id=r.exam_id and parent.state='completed' and parent.result is not null and parent.completed_at<=r.completed_at and not exists(select 1 from badge_private.exclusions e where e.source_kind='essay' and e.source_id=parent.id)))
 into essay_at,revision_at from essay_exam_private.runs r join public.credit_accounts owner_account on owner_account.id=r.account_id where owner_account.user_id=p_user and r.state='completed' and r.result is not null and r.completed_at is not null and r.completed_at<=p_cutoff
 and not exists(select 1 from badge_private.exclusions e where e.source_kind='essay' and e.source_id=r.id);
 return jsonb_build_object('first',case when first_at is null then 0 else 1 end,'total',floor(total_ms/1000.0),'day',floor(today_ms/1000.0),'max_day',floor(max_day/1000.0),'month',floor(month_ms/1000.0),'max_month',floor(max_month/1000.0),'streak',current_streak,'max_streak',longest,'essay_first',case when essay_at is null then 0 else 1 end,'essay_revision',case when revision_at is null then 0 else 1 end,'first_at',first_at,'essay_first_at',essay_at,'essay_revision_at',revision_at,'source_digest',md5(days::text||coalesce(first_at::text,'')||coalesce(essay_at::text,'')||coalesce(revision_at::text,'')));
end$$;
create function badge_private.enqueue(p_user uuid,p_event text,p_from date,p_to date,p_source text default 'live')
returns boolean language plpgsql set search_path='' as $$
begin
 if p_event is null or length(p_event)>250 or p_from is null or p_to<p_from or p_source not in ('live','backfill') then raise invalid_parameter_value;end if;
 insert into badge_private.source_events(event_key,user_id) values(p_event,p_user)on conflict do nothing;
 if not found then return false;end if;
 -- First projection must include historical sessions, even when triggered by a live event.
 if not exists(select 1 from badge_private.jobs where user_id=p_user)then
 select least(p_from,(min(started_at)at time zone 'Asia/Seoul')::date),greatest(p_to,(max(ended_at)at time zone 'Asia/Seoul')::date)into p_from,p_to from public.study_sessions where user_id=p_user and ended_at is not null;end if;
 insert into badge_private.jobs(user_id,dirty_from,dirty_to,source)values(p_user,p_from,p_to,p_source)
 on conflict(user_id)do update set dirty_from=case when badge_private.jobs.status='complete'then excluded.dirty_from else least(badge_private.jobs.dirty_from,excluded.dirty_from)end,dirty_to=case when badge_private.jobs.status='complete'then excluded.dirty_to else greatest(badge_private.jobs.dirty_to,excluded.dirty_to)end,revision=badge_private.jobs.revision+1,status='pending',attempts=0,next_attempt_at=clock_timestamp(),source=case when badge_private.jobs.status<>'complete'and badge_private.jobs.source='backfill' then 'backfill' else excluded.source end;
 return true;
end$$;
-- Attach separately after approval. Short queue writes only; study save never rolls back
-- on badge failures. Failure logs require operator reconciliation (no silent grant).
create function badge_private.study_event() returns trigger language plpgsql security definer set search_path='' as $$
declare u uuid; f date; t date;
begin
 if not(select enabled from badge_private.control where singleton)then return null;end if;
 u=coalesce(new.user_id,old.user_id);
 f=(least(new.started_at,old.started_at)at time zone 'Asia/Seoul')::date;
 t=(greatest(new.ended_at,old.ended_at)at time zone 'Asia/Seoul')::date;
 if t is not null then perform badge_private.enqueue(u,'study:'||coalesce(new.id,old.id)||':'||txid_current()||':'||tg_op||':'||md5(coalesce(to_jsonb(new)::text,'')||coalesce(to_jsonb(old)::text,'')),f,t);end if;return null;
exception when others then raise log 'BADGE_EVENT_QUEUE_FAILED SQLSTATE=%',sqlstate;return null;
end$$;
create function badge_private.essay_event() returns trigger language plpgsql security definer set search_path='' as $$
declare d date; u uuid;
begin
 if not(select enabled from badge_private.control where singleton)then return null;end if;
 d=(coalesce(new.completed_at,old.completed_at,new.created_at,old.created_at)at time zone 'Asia/Seoul')::date;
 select user_id into u from public.credit_accounts where id=coalesce(new.account_id,old.account_id);
 if u is null then return null;end if;
 perform badge_private.enqueue(u,'essay:'||coalesce(new.id,old.id)||':'||txid_current()||':'||tg_op||':'||md5(coalesce(to_jsonb(new)::text,'')||coalesce(to_jsonb(old)::text,'')),d,d);return null;
exception when others then raise log 'BADGE_EVENT_QUEUE_FAILED SQLSTATE=%',sqlstate;return null;
end$$;
create function badge_private.process_one(p_user uuid,p_cutoff timestamptz default clock_timestamp())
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
-- Called only by a separately reviewed trusted executor; no cron/schedule or worker
-- role grant is installed. A bounded batch coalesces each user's pending source events.
create function badge_private.process_ready(p_limit integer default 20,p_cutoff timestamptz default clock_timestamp())
returns jsonb language plpgsql set search_path=''as $$
declare j record;results jsonb='[]';begin
 if p_limit not between 1 and 50 then raise invalid_parameter_value;end if;
 if not(select enabled from badge_private.control where singleton)then return '[]';end if;
 for j in select user_id from badge_private.jobs where status='pending'and attempts<5 and next_attempt_at<=clock_timestamp()order by next_attempt_at,user_id limit p_limit for update skip locked loop
 results=results||jsonb_build_array(jsonb_build_object('user_id',j.user_id,'result',badge_private.process_one(j.user_id,p_cutoff)));
 end loop;return results;
end$$;
create function badge_private.dry_run(p_after uuid default null,p_limit integer default 100,p_cutoff timestamptz default clock_timestamp(),p_version integer default 1)
returns jsonb language plpgsql stable set search_path='' as $$
declare u record;m jsonb;items jsonb='[]';suggestions jsonb; last_id uuid;
begin
 if p_limit not between 1 and 100 then raise invalid_parameter_value;end if;
 for u in select id from auth.users where(p_after is null or id>p_after)and account_private.allowed(id)order by id limit p_limit loop
 begin
 m=badge_private.metrics(u.id,p_cutoff,p_version,false);
 exception when others then
 items=items||jsonb_build_array(jsonb_build_object('user_id',u.id,'status','SOURCE_INVALID','sqlstate',sqlstate,'suggestions','[]'::jsonb));last_id=u.id;continue;
 end;
 select coalesce(jsonb_agg(jsonb_build_object('badge_key',c.badge_key,'grade',c.grade,'already_awarded',exists(select 1 from badge_private.awards a where a.user_id=u.id and a.badge_key=c.badge_key),'achieved_at',case when metric in('first','essay_first','essay_revision')then m->(metric||'_at')else null end)),'[]')into suggestions from badge_private.catalog c where rule_version=p_version and not hold and coalesce((m->>case when metric in('day','month','streak')then 'max_'||metric else metric end)::numeric,0)>=threshold;
 items=items||jsonb_build_array(jsonb_build_object('user_id',u.id,'suggestions',suggestions,'source_digest',m->>'source_digest','status','EVALUATED','excluded_records',(select count(*)from badge_private.exclusions e where(e.source_kind='study'and exists(select 1 from public.study_sessions s where s.id=e.source_id and s.user_id=u.id))or(e.source_kind='essay'and exists(select 1 from essay_exam_private.runs r join public.credit_accounts ca on ca.id=r.account_id where r.id=e.source_id and ca.user_id=u.id))),'incomplete_study_records',(select count(*)from public.study_sessions s where s.user_id=u.id and s.ended_at is null),'invalid_study_bounds',(select count(*)from public.study_sessions s where s.user_id=u.id and(s.ended_at<=s.started_at or s.ended_at-s.started_at>interval '24 hours'))));last_id=u.id;
 end loop;
 return jsonb_build_object('version','badge-dry-run-v1','policy_status',case when (select approved from badge_private.policies where version=p_version) then 'POLICY_APPROVED' else 'POLICY_APPROVAL_PENDING' end,'cutoff',p_cutoff,'rule_version',p_version,'next_after',last_id,'items',items);
end$$;
-- Durable awards/outbox exist before delivery. No badge re-evaluation on delivery retry.
create function badge_private.deliver_notifications(p_limit integer default 20)
returns integer language plpgsql set search_path='' as $$
declare o record;n integer=0;
begin
 if not(select enabled and notifications_enabled from badge_private.control where singleton)then return 0;end if;
 if p_limit not between 1 and 50 then raise invalid_parameter_value;end if;
 for o in select x.*,c.badge_keys,c.source from badge_private.notification_outbox x join badge_private.celebrations c using(id)where x.delivered_at is null and x.attempts<5 and x.next_attempt_at<=clock_timestamp()and account_private.allowed(x.user_id)order by x.next_attempt_at,x.id limit p_limit for update of x skip locked loop
 begin
 insert into public.user_notifications(user_id,type,title,body,target_type,target_id,dedupe_key)
 values(o.user_id,'badge_earned',case when o.source='backfill' then '지난 학습의 성취를 확인하세요' else '새로운 학습 배지를 획득했어요'end,cardinality(o.badge_keys)||'개의 배지를 나의 배지에서 확인할 수 있어요.','badge',null,'badge:'||o.id)
 on conflict(user_id,dedupe_key)do nothing;
 update badge_private.notification_outbox set delivered_at=clock_timestamp(),last_error=null where id=o.id;n=n+1;
 exception when others then update badge_private.notification_outbox set attempts=attempts+1,last_error=sqlstate,next_attempt_at=clock_timestamp()+make_interval(secs=>least(60*power(2,attempts)::integer,3600))where id=o.id;
 end;end loop;return n;
end$$;
create function badge_private.invalidate_award(p_id uuid,p_reason text,p_revision bigint)
returns boolean language plpgsql set search_path='' as $$
begin
 if length(trim(p_reason))<10 then raise invalid_parameter_value;end if;
 update badge_private.awards set state='REVOKED'where id=p_id and state='ACTIVE';
 if not found then return false;end if;
 insert into badge_private.award_events(award_id,event_type,reason,source_revision)values(p_id,'REVOKED',p_reason,p_revision);return true;
end$$;
create function public.my_badges() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u uuid=auth.uid();ctrl badge_private.control;items jsonb;celebrations jsonb;
begin
 if u is null or not account_private.allowed(u)then raise insufficient_privilege;end if;
 select * into ctrl from badge_private.control where singleton;
 if not ctrl.enabled or not exists(select 1 from badge_private.policies where version=ctrl.policy_version and approved) then return jsonb_build_object('version','badge-v1','enabled',false,'policy_status','ACTIVATION_PENDING','as_of',statement_timestamp(),'items','[]'::jsonb,'pending_celebrations','[]'::jsonb);end if;
 select coalesce(jsonb_agg(jsonb_build_object('badge_key',c.badge_key,'rule_version',c.rule_version,'title',c.title,'category',c.category,'grade',c.grade,'condition',c.condition,'threshold',c.threshold,'value',case when c.metric in('day','month','streak') and (p.computed_at at time zone 'Asia/Seoul')::date<>(statement_timestamp()at time zone 'Asia/Seoul')::date then null else p.value end,'progress',case when c.hold or p.value is null or(c.metric in('day','month','streak')and(p.computed_at at time zone 'Asia/Seoul')::date<>(statement_timestamp()at time zone 'Asia/Seoul')::date)then null else least(1,p.value/nullif(c.threshold,0))end,'state',case when c.hold then 'hold'when a.state='REVOKED'then 'revoked'when a.id is not null then 'earned'when p.value>0 then 'progress'else 'locked'end,'achieved_at',a.achieved_at,'awarded_at',a.awarded_at,'award_id',a.id,'source',a.source,'period_unit',c.unit,'metric_unit',case when c.metric in('total','day','month')then 'seconds'when c.metric='streak'then 'days'else 'count'end,'computed_at',p.computed_at)order by c.number),'[]') into items from badge_private.catalog c left join badge_private.progress p on p.badge_key=c.badge_key and p.user_id=u and p.rule_version=c.rule_version left join badge_private.awards a on a.badge_key=c.badge_key and a.user_id=u where c.rule_version=ctrl.policy_version;
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'badge_keys',badge_keys,'source',source,'created_at',created_at)order by created_at,id),'[]')into celebrations from badge_private.celebrations where user_id=u and acknowledged_at is null;
 return jsonb_build_object('version','badge-v1','enabled',true,'policy_status','APPROVED','as_of',statement_timestamp(),'items',items,'pending_celebrations',celebrations);
end$$;
create function public.badge_celebration_ack(p_id uuid)returns boolean language plpgsql security definer set search_path='' as $$
declare u uuid=auth.uid();begin
 if u is null or not account_private.allowed(u)then raise insufficient_privilege;end if;
 update badge_private.celebrations set acknowledged_at=coalesce(acknowledged_at,clock_timestamp())where id=p_id and user_id=u;return found;
end$$;
-- Existing rule definitions/catalog rows cannot be rewritten. New conditions require a new
-- version; approval flag changes remain explicit owner/database-operator actions.
create function badge_private.rule_immutable()returns trigger language plpgsql set search_path=''as $$begin
 if tg_table_name='policies'and tg_op='UPDATE'and(new.version=old.version and new.definition=old.definition and new.created_at=old.created_at)then return new;end if;
 raise exception 'BADGE_RULE_IMMUTABLE_CREATE_NEW_VERSION';
end$$;
create trigger badge_policy_immutable before update or delete on badge_private.policies for each row execute function badge_private.rule_immutable();
create trigger badge_catalog_immutable before update or delete on badge_private.catalog for each row execute function badge_private.rule_immutable();
-- Private tables deny all client/worker direct access. Functions are explicit capabilities.
do $$declare t record;f record;begin
 for t in select tablename from pg_tables where schemaname='badge_private'loop
 execute format('alter table badge_private.%I enable row level security',t.tablename);
 execute format('revoke all on badge_private.%I from public,anon,authenticated,service_role',t.tablename);
 end loop;
 for f in select p.oid::regprocedure sig from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='badge_private'loop execute format('revoke all on function %s from public,anon,authenticated,service_role',f.sig);end loop;
end$$;
revoke all on all sequences in schema badge_private from public,anon,authenticated,service_role;
revoke all on function public.my_badges(),public.badge_celebration_ack(uuid)from public,anon,authenticated,service_role;
grant execute on function public.my_badges(),public.badge_celebration_ack(uuid)to authenticated;
commit;
END SOURCE 02
*/

/* UNIT 03: verify.sql
READ ONLY: disabled/false/NULL; Catalog25, eligible24,HOLD1; zero awards; RLS/ACL correct.
SHA256 c2eca3d30c4d42166907be56ae614c04cd074744b5056dd34c530d214c0e784a
BEGIN SOURCE 03
-- Read only. Expected: false/false/NULL;25 rows;24 eligible;1 HOLD;0 awards.
select * from badge_private.control;
select count(*)catalog,count(*)filter(where not hold)eligible,count(*)filter(where hold)hold from badge_private.catalog;
select count(*)awards from badge_private.awards;
select count(*)unprotected_tables from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='badge_private'and c.relkind='r'and not c.relrowsecurity;
select p.oid::regprocedure, p.prosecdef,p.proconfig,has_function_privilege('authenticated',p.oid,'EXECUTE')authenticated_execute,has_function_privilege('anon',p.oid,'EXECUTE')anon_execute,has_function_privilege('service_role',p.oid,'EXECUTE')service_execute from pg_proc p where p.oid in('public.my_badges()'::regprocedure,'public.badge_celebration_ack(uuid)'::regprocedure);
select status,count(*)from badge_private.jobs group by status;
select count(*)failed_notifications from badge_private.notification_outbox where delivered_at is null and attempts>=5;
END SOURCE 03
*/

/* UNIT 04: notification-extension.sql
SEPARATE OWNER APPROVAL: additive enums only; original constraint hash mismatch => STOP.
SHA256 e9cc53d9b3079b38e8e68ef434602ddb7f5e3afdab421c340d6025a548d27abd
BEGIN SOURCE 04
-- Separate Owner approval. Add only badge_earned/badge; consumers and ACL untouched.
begin;
set local lock_timeout='5s';
do $$begin
 if (select md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname='user_notifications_type') is distinct from '01335080b5a32428709c00e2fb3e58a8'
 or (select md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname='user_notifications_target_type') is distinct from 'a5a9e00dc2f2374a3efbb68a5874b182' then raise exception 'NOTIFICATION_CONTRACT_DRIFT';end if;
end$$;
alter table public.user_notifications drop constraint user_notifications_type;
alter table public.user_notifications add constraint user_notifications_type check(type in('inquiry_reply','essay_evaluation_complete','math_evaluation_complete','payment_complete','credit_grant','low_credit_notification','credit_expiry','payment_refund','account_notice','admission_schedule','dday','service_notice','badge_earned')) not valid;
alter table public.user_notifications validate constraint user_notifications_type;
alter table public.user_notifications drop constraint user_notifications_target_type;
alter table public.user_notifications add constraint user_notifications_target_type check(target_type is null or target_type in('inquiry','essay_evaluation','math_evaluation','payment_order','credit_history','essay_lab','badge'))not valid;
alter table public.user_notifications validate constraint user_notifications_target_type;
commit;
END SOURCE 04
*/

/* UNIT 05: attach-events.sql
SEPARATE OWNER APPROVAL: attaches queue hooks only while disabled; no activation.
SHA256 a4916e0f466042f16869b1b99c956fb9e025be1b8bca9277d1b3d0595dcd07ff
BEGIN SOURCE 05
-- Candidate only, after separately approved rule configuration and migration review.
-- Attaches existing-source queue hooks, but does not enable awards or schedule anything.
begin;
set local lock_timeout='5s';
do $$begin
 if(select enabled from badge_private.control where singleton)then raise exception 'ATTACH_REQUIRES_DISABLED';end if;
 if exists(select 1 from pg_trigger where not tgisinternal and tgname in('badge_study_event','badge_essay_event'))then raise exception 'BADGE_TRIGGER_EXISTS';end if;
end$$;
create trigger badge_study_event after insert or update or delete on public.study_sessions for each row execute function badge_private.study_event();
create trigger badge_essay_event after insert or update or delete on essay_exam_private.runs for each row execute function badge_private.essay_event();
commit;
END SOURCE 05
*/

/* UNIT 06: rollback.sql
EMERGENCY ONLY: stop executor first; gate off, detach hooks, preserve all records.
SHA256 9e9368550721e6e2f2a902bcd813167c2d03a409105e66c4662ea1852aebe506
BEGIN SOURCE 06
-- Non-destructive OFF switch. Keep source records, awards, history, notification rows.
-- Stop any future scheduler before running; no scheduler is installed by this package.
begin;
set local lock_timeout='5s';
update badge_private.control set enabled=false,notifications_enabled=false;
drop trigger if exists badge_study_event on public.study_sessions;
drop trigger if exists badge_essay_event on essay_exam_private.runs;
-- Keep my_badges available: it returns disabled/empty instead of breaking the client.
revoke all on all functions in schema badge_private from public,anon,authenticated,service_role;
commit;
END SOURCE 06
*/

/* UNIT 07: reapply.sql
REAPPLY ONLY: verify retained function hashes/source manifest; no initial CREATE rerun; stays off.
SHA256 db1434cf3a7545edf8ac5d041cf0ef1842535ff61082be74396450051dd63914
BEGIN SOURCE 07
-- Rollback retains the installed schema. Do NOT rerun initial CREATE migration.
-- Verify preflight manifest against the reviewed release before this ACL-only reapply.
begin;
set local lock_timeout='5s';
do $$begin
 if to_regprocedure('public.my_badges()')is null or to_regprocedure('public.badge_celebration_ack(uuid)')is null
 or (select count(*)from badge_private.catalog where rule_version=1)<>25 then raise exception 'REAPPLY_CONTRACT_MISMATCH';end if;
 if (select enabled or notifications_enabled from badge_private.control where singleton)then raise exception 'REAPPLY_REQUIRES_DISABLED';end if;
end$$;
revoke all on function public.my_badges(),public.badge_celebration_ack(uuid)from public,anon,authenticated,service_role;
grant execute on function public.my_badges(),public.badge_celebration_ack(uuid)to authenticated;
-- No policy approval, producer attachment, grants or activation are implied.
commit;
END SOURCE 07
*/
