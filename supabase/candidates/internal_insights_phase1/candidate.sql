-- ISOLATED ONLY. Default OFF; no production cohort threshold is approved.
begin;
create schema internal_insights_private;
revoke all on schema internal_insights_private from public,anon,authenticated;
create table internal_insights_private.policy (
 id boolean primary key default true check(id),revision integer not null check(revision>0),
 enabled boolean not null default false,
 minimum_members integer not null default 30 check(minimum_members between 30 and 100000),
 minimum_active_days integer not null default 7 check(minimum_active_days between 7 and 28),
 minimum_daily_minutes integer not null default 10 check(minimum_daily_minutes between 10 and 240),
 maximum_daily_minutes integer not null default 720 check(maximum_daily_minutes between 240 and 960)
);
insert into internal_insights_private.policy(id,revision) values(true,1);
create function internal_insights_private.guard_policy_revision() returns trigger language plpgsql set search_path='' as $$
begin
 if new.revision<old.revision or
    (row(new.minimum_members,new.minimum_active_days,new.minimum_daily_minutes,new.maximum_daily_minutes)
     is distinct from row(old.minimum_members,old.minimum_active_days,old.minimum_daily_minutes,old.maximum_daily_minutes)
     and new.revision<=old.revision) then raise exception 'POLICY_REVISION_REQUIRED';end if;
 return new;
end $$;
create trigger insight_policy_revision after update on internal_insights_private.policy for each row execute function internal_insights_private.guard_policy_revision();
create table internal_insights_private.publications (
 period_start date primary key,policy_revision integer not null,created_at timestamptz not null default now()
);
create table internal_insights_private.cohorts (
 period_start date not null references internal_insights_private.publications on delete cascade,
 cohort_key text not null,definition jsonb not null,
 sample_count_bucket integer,mean_weekly_minutes integer,median_weekly_minutes integer,
 suppressed boolean not null default true,withdrawn boolean not null default false,
 primary key(period_start,cohort_key)
);
create table internal_insights_private.memberships (
 period_start date not null,user_id uuid not null references auth.users(id) on delete cascade,
 cohort_key text not null,recording_sufficient boolean not null,
 primary key(period_start,user_id),
 foreign key(period_start,cohort_key) references internal_insights_private.cohorts on delete cascade
);
create index insight_members_cohort on internal_insights_private.memberships(period_start,cohort_key);
create index insight_members_owner on internal_insights_private.memberships(user_id,period_start);
do $$declare t text;begin foreach t in array array['policy','publications','cohorts','memberships'] loop
 execute format('alter table internal_insights_private.%I enable row level security',t);
 execute format('revoke all on internal_insights_private.%I from public,anon,authenticated',t);
end loop;end $$;

create function internal_insights_private.closed_period() returns date language sql stable set search_path='' as $$
 select date '2026-01-05'+(floor(((statement_timestamp() at time zone 'Asia/Seoul')::date-date '2026-01-05')/28.0)::int-1)*28
$$;
create function internal_insights_private.publish(p_start date) returns jsonb
language plpgsql security definer set search_path='' set statement_timeout='30s' as $$
declare p internal_insights_private.policy;start_ms bigint;end_ms bigint;start_time timestamptz;end_time timestamptz;
begin
 select * into p from internal_insights_private.policy where id;
 if p.enabled is not true then raise exception 'PEER_DISABLED';end if;
 if p_start is null or mod(p_start-date '2026-01-05',28)<>0 or p_start>internal_insights_private.closed_period() then raise exception 'FIXED_CLOSED_PERIOD_REQUIRED';end if;
 -- Exclusive publication lock pairs with shared source-mutation locks. A source
 -- deletion concurrent with initial membership creation must withdraw after it.
 perform pg_advisory_xact_lock(hashtextextended('internal_insights/publication_sources',0));
 perform pg_advisory_xact_lock(hashtextextended('internal_insights/publication/'||p_start::text,0));
 if exists(select 1 from internal_insights_private.publications where period_start=p_start) then return jsonb_build_object('status','frozen','period_start',p_start);end if;
 start_time:=p_start::timestamp at time zone 'Asia/Seoul';end_time:=(p_start+28)::timestamp at time zone 'Asia/Seoul';
 start_ms:=extract(epoch from start_time)*1000;end_ms:=extract(epoch from end_time)*1000;
 insert into internal_insights_private.publications values(p_start,p.revision,now());
 -- Temporary derived working rows disappear at transaction end, never duplicate source events.
 create temporary table insight_work on commit drop as
 with history as materialized (
 select distinct on(v.id) v.* from public.internal_grade_revisions v join public.internal_grade_records r on r.id=v.id
 where not r.deleted and account_private.allowed(v.user_id) and v.recorded_at<start_time
 order by v.id,v.recorded_at desc,v.revision desc
 ), actual as (
 select h.* from history h where coalesce(h.values->>'completion_status','unknown') not in ('not_taken','not_completed')
 and not exists(select 1 from history replacement where replacement.values->>'replaces_course_key'=h.id::text)
 and h.values->>'scheme' in ('rank5','rank9')
 ), terms as (
 select user_id,(context->>'academic_year')::numeric::int academic_year,(context->>'grade')::numeric::int grade_level,(context->>'semester')::numeric::int semester,values->>'scheme' scheme,
 count(*)=count(*) filter(where values->>'rank_grade' is not null and coalesce((values->>'credits')::numeric,(values->>'units')::numeric)>0) complete,
 sum((values->>'rank_grade')::numeric*coalesce((values->>'credits')::numeric,(values->>'units')::numeric))/nullif(sum(coalesce((values->>'credits')::numeric,(values->>'units')::numeric)) filter(where values->>'rank_grade' is not null),0) average
 from actual group by user_id,academic_year,grade_level,semester,scheme
 ), ranked as(select *,dense_rank() over(partition by user_id order by academic_year desc,semester desc,grade_level desc) position from terms),
 latest as(select *,count(*) over(partition by user_id) variants from ranked where position=1),
 classified as (
 select g.user_id,g.grade_level,g.scheme,
 case when g.scheme='rank5' then ceil(g.average)::int else ceil(g.average/3)::int end grade_band,
 ceil(m.grade_best/3.0)::int mock_band,m.subject_id,m.subject_label,m.grade_basis->>'method' mock_basis
 from latest g cross join lateral(
 select * from public.mock_exam_result_snapshots m where m.user_id=g.user_id and m.grade_level=g.grade_level and m.subject_id is not null
 and m.grade_kind='confirmed' and m.grade_best=m.grade_worst and m.grade_best between 1 and 9 and coalesce((m.grade_basis->>'grade_count')::int,9)=9
 and m.grade_basis->>'method' in ('official_absolute','official_raw') and m.input_method='automatic' and m.attempt_number=1 and m.metadata_origin='submission'
 and m.exam_date< p_start and m.submitted_at<start_time and m.captured_at<start_time
 order by m.exam_date desc,m.submitted_at desc,m.attempt_id desc limit 1
 )m where g.complete and g.variants=1 and g.average is not null and g.academic_year=extract(year from p_start)::int-case when extract(month from p_start)<3 then 1 else 0 end
 ), intervals as (
 select s.user_id,int8range(greatest(start_ms,floor(extract(epoch from s.started_at)*1000)::bigint+(v->>0)::bigint),least(end_ms,floor(extract(epoch from s.started_at)*1000)::bigint+(v->>1)::bigint),'[)') span
 from public.study_sessions s join classified c on c.user_id=s.user_id cross join lateral jsonb_array_elements(s.active_segments)v
 where s.include_in_study_total and s.ended_at<=end_time and s.created_at<end_time and s.ended_at>start_time and s.started_at<end_time
 and floor(extract(epoch from s.started_at)*1000)::bigint+(v->>1)::bigint>start_ms and floor(extract(epoch from s.started_at)*1000)::bigint+(v->>0)::bigint<end_ms
 ), merged as(select user_id,range_agg(span) spans from intervals group by user_id),
 days as(select user_id,d,sum(greatest(0,least(upper(span),start_ms+(d+1)*86400000::bigint)-greatest(lower(span),start_ms+d*86400000::bigint))) ms
 from merged cross join lateral unnest(spans)span cross join generate_series(0,27)d group by user_id,d),
 totals as(select user_id,sum(ms) ms,count(*) filter(where ms>=p.minimum_daily_minutes*60000) active_days,max(ms) max_day_ms from days group by user_id)
 select c.*,concat_ws('/',c.grade_level,c.scheme,c.grade_band,c.subject_id,c.mock_basis,c.mock_band) cohort_key,
 coalesce(t.active_days>=p.minimum_active_days and t.max_day_ms<=p.maximum_daily_minutes*60000,false) recording_sufficient,
 t.ms/60000.0/4 weekly_minutes from classified c left join totals t on t.user_id=c.user_id;
 insert into internal_insights_private.cohorts
 select p_start,cohort_key,jsonb_build_object('grade_level',grade_level,'scheme',scheme,'grade_band',grade_band,'mock_subject_id',subject_id,'mock_subject',min(subject_label),'mock_basis',mock_basis,'mock_band',mock_band,'period_days',28,'version','fixed_peer_v1'),
 case when count(*) filter(where recording_sufficient)>=p.minimum_members then (count(*) filter(where recording_sufficient)/10*10)::int end,
 case when count(*) filter(where recording_sufficient)>=p.minimum_members then (round(avg(weekly_minutes) filter(where recording_sufficient)/30)*30)::int end,
 case when count(*) filter(where recording_sufficient)>=p.minimum_members then (round((percentile_cont(0.5) within group(order by weekly_minutes) filter(where recording_sufficient))::numeric/30)*30)::int end,
 count(*) filter(where recording_sufficient)<p.minimum_members,false
 from pg_temp.insight_work group by cohort_key,grade_level,scheme,grade_band,subject_id,mock_basis,mock_band;
 insert into internal_insights_private.memberships select p_start,user_id,cohort_key,recording_sufficient from pg_temp.insight_work;
 drop table pg_temp.insight_work;
 return jsonb_build_object('status','published','period_start',p_start,'policy_revision',p.revision);
end $$;

-- Never recompute a released cohort after erasure/correction: withdraw all its
-- numerical outputs. A new period is the next opportunity for publication.
create function internal_insights_private.withdraw_membership() returns trigger language plpgsql security definer set search_path='' as $$
begin
 update internal_insights_private.cohorts set withdrawn=true,suppressed=true,sample_count_bucket=null,mean_weekly_minutes=null,median_weekly_minutes=null where period_start=old.period_start and cohort_key=old.cohort_key;
 return old;
end $$;
create trigger insight_membership_erasure before delete on internal_insights_private.memberships for each row execute function internal_insights_private.withdraw_membership();
create function internal_insights_private.withdraw_source() returns trigger language plpgsql security definer set search_path='' as $$
declare u uuid;
begin
 perform pg_advisory_xact_lock_shared(hashtextextended('internal_insights/publication_sources',0));
 u:=old.user_id;
 if tg_table_name='internal_grade_records' and tg_op='UPDATE' then
 if not new.deleted then return new;end if;
 end if;
 update internal_insights_private.cohorts c set withdrawn=true,suppressed=true,sample_count_bucket=null,mean_weekly_minutes=null,median_weekly_minutes=null
 where exists(select 1 from internal_insights_private.memberships m where m.user_id=u and m.period_start=c.period_start and m.cohort_key=c.cohort_key);
 if tg_op='DELETE' then return old;else return new;end if;
end $$;
create trigger insight_study_erasure after delete or update on public.study_sessions for each row execute function internal_insights_private.withdraw_source();
create trigger insight_grade_erasure after delete or update on public.internal_grade_records for each row execute function internal_insights_private.withdraw_source();
create trigger insight_mock_erasure after delete or update on public.mock_exam_result_snapshots for each row execute function internal_insights_private.withdraw_source();

create function public.internal_learning_peer_summary() returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();p internal_insights_private.policy;start_day date:=internal_insights_private.closed_period();c internal_insights_private.cohorts;m internal_insights_private.memberships;published internal_insights_private.publications;status text;
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED' using errcode='42501';end if;
 select * into p from internal_insights_private.policy where id;
 if p.enabled is not true then status:='disabled';else
 select * into published from internal_insights_private.publications where period_start=start_day;
 select * into m from internal_insights_private.memberships where period_start=start_day and user_id=u;
 select * into c from internal_insights_private.cohorts where period_start=start_day and cohort_key=m.cohort_key;
 if c.cohort_key is not null and exists(select 1 from internal_insights_private.memberships affected where affected.period_start=start_day and affected.cohort_key=c.cohort_key and account_private.allowed(affected.user_id) is not true) then
 update internal_insights_private.cohorts set withdrawn=true,suppressed=true,sample_count_bucket=null,mean_weekly_minutes=null,median_weekly_minutes=null where period_start=start_day and cohort_key=c.cohort_key returning * into c;
 end if;
 status:=case when published.period_start is null or published.policy_revision<>p.revision then 'not_published' when m.user_id is null or not m.recording_sufficient or c.suppressed or c.withdrawn then 'suppressed' else 'ready' end;
 end if;
 return jsonb_build_object('status',status,'rule_version','fixed_peer_v1','policy_revision',p.revision,'period_start',start_day,'period_end',start_day+28,'as_of',published.created_at,
 'population','LegendStudy에서 비교 가능한 성적과 공부시간을 기록한 학생',
 'sample_count_bucket',case when status='ready' then c.sample_count_bucket end,
 'mean_weekly_minutes',case when status='ready' then c.mean_weekly_minutes end,
 'median_weekly_minutes',case when status='ready' then c.median_weekly_minutes end,
 'cohort',case when status='ready' then c.definition end,
 'message',case when status='ready' then '완료된 4주 동안 기록한 주당 공부시간이에요.' else '비슷한 학생의 기록이 아직 충분하지 않아요.' end);
end $$;
revoke all on all functions in schema internal_insights_private from public,anon,authenticated;
revoke all on function public.internal_learning_peer_summary() from public,anon;
grant execute on function public.internal_learning_peer_summary() to authenticated;
commit;
