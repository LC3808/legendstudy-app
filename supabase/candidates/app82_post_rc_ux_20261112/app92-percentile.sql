-- APP92. Owner execution only. Do not run the combined APP82 apply.sql.
begin;
do $guard$
begin
 if exists(select from pg_proc where pronamespace='public'::regnamespace and proname='my_study_percentile')
 or md5(pg_get_functiondef('student_private.study_summary(uuid,timestamptz)'::regprocedure)) is distinct from 'a1622f936527c48df8c24d35a2163650'
 or md5(pg_get_functiondef('account_private.allowed(uuid)'::regprocedure)) is distinct from '5bb28e0026f17746239e4369a772a5ce'
 then raise exception 'APP92 baseline changed'; end if;
 perform s.active_segments, s.user_id, s.include_in_study_total, s.started_at, s.ended_at from public.study_sessions s limit 0;
end $guard$;
create function public.my_study_percentile(p_period text default 'all') returns jsonb
language plpgsql stable security definer set search_path = '' set statement_timeout = '8s'
as $function$
declare
  v_uid uuid := auth.uid(); v_as_of timestamptz := statement_timestamp();
  v_start timestamptz := date_trunc('week', v_as_of at time zone 'Asia/Seoul') at time zone 'Asia/Seoul';
  v_min_sample constant int := 20;
  v_n bigint; v_greater bigint; v_equal bigint; v_own numeric;
begin
  if v_uid is null or account_private.allowed(v_uid) is not true then raise insufficient_privilege; end if;
  if p_period is null or p_period not in ('week','all') then raise invalid_parameter_value; end if;
  with eligible as materialized (select id from public.profiles where account_private.allowed(id)),
  intervals as (
    select s.user_id, int8range(
      floor(extract(epoch from s.started_at)*1000)::bigint+(v->>0)::bigint,
      floor(extract(epoch from s.started_at)*1000)::bigint+(v->>1)::bigint,'[)') span
    from public.study_sessions s join eligible e on e.id=s.user_id
    cross join lateral jsonb_array_elements(s.active_segments) v
    where s.include_in_study_total and s.ended_at<=v_as_of
      and (p_period='all' or s.ended_at>v_start)
  ), merged as (select user_id,range_agg(case when p_period='week'
    then span * int8range((extract(epoch from v_start)*1000)::bigint,(extract(epoch from v_as_of)*1000)::bigint,'[)')
    else span end) spans from intervals group by user_id),
  totals as materialized (
    select user_id,sum(upper(span)-lower(span)) ms from merged cross join lateral unnest(spans) span
    group by user_id having sum(upper(span)-lower(span))>0
  ), own as (select ms from totals where user_id=v_uid)
  select count(*),count(*) filter(where ms>(select ms from own)),
    count(*) filter(where ms=(select ms from own)),coalesce((select ms from own),0)
  into v_n,v_greater,v_equal,v_own from totals;
  return jsonb_build_object(
    'period',p_period,'version','study-percentile-v1','as_of',v_as_of,
    'source','completed_synced_sessions','method','ceil_tie_upper_bound',
    'minimum_sample',v_min_sample,
    'status',case when v_own<=0 then 'no_records' when v_n<v_min_sample then 'insufficient_sample' else 'ready' end,
    'population',case when v_own>0 and v_n>=v_min_sample then v_n else null end,
    'rank',case when v_own>0 and v_n>=v_min_sample then v_greater+1 else null end,
    'tie_count',case when v_own>0 and v_n>=v_min_sample then v_equal else null end,
    'top_percent',case when v_own>0 and v_n>=v_min_sample then ceil(100.0*(v_greater+v_equal)/v_n)::int else null end
  );
end $function$;
revoke all on function public.my_study_percentile(text) from public,anon;
grant execute on function public.my_study_percentile(text) to authenticated;
commit;

select has_function_privilege('authenticated','public.my_study_percentile(text)','execute') as member_execute,
       has_function_privilege('anon','public.my_study_percentile(text)','execute') as anon_execute,
       md5(prosrc) as body_hash from pg_proc where oid='public.my_study_percentile(text)'::regprocedure;
