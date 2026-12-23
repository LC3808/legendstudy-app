-- Pin all old keys, forms and metadata through publication.
create temp table before_legacy on commit drop as
 select * from public.mock_exam_scoring_availability_v3 where availability='scoring_available';
create temp table before_v1 on commit drop as
 select * from public.mock_exam_scoring_availability where availability='scoring_available';
do $$begin
 if (select count(*) from before_legacy)<>1948 or (select count(*) from before_v1)<>1925
 or exists(select * from before_legacy except select * from public.mock_exam_scoring_availability_v4 where availability='scoring_available')
 or not exists(select from pg_proc where oid='public.save_own_manual_scores(uuid,jsonb)'::regprocedure
    and prosrc like '%public.mock_exam_scoring_availability_v4%')
 then raise exception 'legacy APP catalog preflight'; end if;
end$$;
