-- Run as Owner after installing catalog, then after publishing or withdrawing.
select 'legacy' as contract,count(*) as available from public.mock_exam_scoring_availability where availability='scoring_available'
union all select 'v3',count(*) from public.mock_exam_scoring_availability_v3 where availability='scoring_available'
union all select 'v4',count(*) from public.mock_exam_scoring_availability_v4 where availability='scoring_available'
union all select 'v4 automatic',count(*) from public.mock_exam_scoring_availability_v4 where availability='scoring_available' and paper_variant not like '%짝수형';
do $$begin
 if (select count(*) from public.mock_exam_scoring_availability where availability='scoring_available')<>1925
 or (select count(*) from public.mock_exam_scoring_availability_v3 where availability='scoring_available')<>1948
 or exists(select * from public.mock_exam_scoring_availability_v3 where availability='scoring_available'
           except all select * from public.mock_exam_scoring_availability_v4 where availability='scoring_available')
 or not has_table_privilege('anon','public.mock_exam_scoring_availability_v4','select')
 or not has_table_privilege('authenticated','public.mock_exam_scoring_availability_v4','select')
 or not exists(select from pg_class where oid='public.mock_exam_scoring_availability_v4'::regclass and 'security_invoker=true'=any(reloptions))
 then raise exception 'review legacy scope, projection or permissions';end if;
end$$;
