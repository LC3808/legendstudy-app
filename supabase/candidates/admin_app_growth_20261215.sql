-- Owner deployment candidate. Rollback: drop function public.admin_app_growth(integer);
begin;
create function public.admin_app_growth(p_days integer)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if public.admin_operator() is not true or account_private.allowed(auth.uid()) is not true then
  raise insufficient_privilege;
 end if;
 if p_days is null or p_days not in (1,7,30,90) then raise invalid_parameter_value; end if;
 return (
with clock as (select now() as ts, (now() at time zone 'Asia/Seoul')::date as d),
members as (
 select u.id,u.created_at as joined,(u.created_at at time zone 'Asia/Seoul')::date as signup
 from auth.users u,clock where u.deleted_at is null and not coalesce(u.is_anonymous,false)
 and u.created_at<=ts and not exists(select from public.admin_users a where a.user_id=u.id)
), facts(uid,t,kind) as (
 select user_id,ended_at,'study' from public.study_sessions
 where mode in ('study','mock_exam') and duration_seconds>0 and ended_at>started_at and include_in_study_total
 union all select user_id,submitted_at,'mock' from public.mock_exam_attempts
 union all select user_id,recorded_at,'review' from public.wrong_note_review_events where state='reviewed'
 union all select s.user_id,e.completed_at,'essay' from public.essay_evaluations e
 join public.essay_practice_sessions s on s.id=e.session_id
 where e.status='completed' and e.request_kind='student' and e.invalidated_at is null
 and not exists(select from public.essay_ai_processing_runs r join essay_ops_private.verified_test_runs v on v.run_id=r.id where r.evaluation_id=e.id)
), activity as (
 select uid,t,kind,(t at time zone 'Asia/Seoul')::date as day from facts join members m on m.id=uid cross join clock
 where t>=joined and t<=ts and t>=((d-greatest(29,2*p_days-1))::timestamp at time zone 'Asia/Seoul')
), cohort as (
 select m.id,signup,ts,d,bool_or(kind in ('study','mock','essay') and t<joined+interval '168 hours') as completed,
 joined+interval '168 hours'<=ts as mature, array_agg(distinct day-signup) as offsets
 from members m cross join clock left join activity on uid=m.id
 where signup>d-p_days group by m.id,signup,joined,ts,d
)
select jsonb_build_object(
 'days',p_days,'through',d,'members',(select count(*) from members),
 'new',(select count(*) from members where signup>d-p_days),
 'previous',(select count(*) from members where signup>d-2*p_days and signup<=d-p_days),
 'active',(select jsonb_build_array(count(distinct uid) filter(where day=d),count(distinct uid) filter(where day>d-7),count(distinct uid) filter(where day>d-30)) from activity),
 'learning',(select jsonb_build_array(count(*) filter(where mature and completed),count(*) filter(where mature)) from cohort),
 'retention',(select jsonb_object_agg(n::text,(select jsonb_build_array(count(*) filter(where n=any(offsets)),count(*)) from cohort c where c.signup+n<c.d)) from unnest(array[1,7,30]) n),
 'actions',(select jsonb_object_agg(kind,counts) from (select kind,jsonb_build_array(count(*),count(distinct uid)) counts from activity where day>d-p_days group by kind) a)
) as report from clock
 );
end;
$$;
revoke all on function public.admin_app_growth(integer) from public,anon,authenticated;
grant execute on function public.admin_app_growth(integer) to authenticated;
commit;
