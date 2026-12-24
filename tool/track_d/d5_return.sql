-- Continue d5_journey.sql after the isolated practice set. New attempt is
-- independent from additional practice, which must never rewrite exam grades.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
 then raise exception 'local only'; end if;
end $$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
insert into public.mock_exam_result_snapshots(user_id,attempt_id,exam_id,subject_label,submitted_at,actual_grade)
 select auth.uid(),gen_random_uuid(),'00000000-0000-0000-0000-000000000066',s,'2026-12-18',2
 from unnest(array['국어','영어','수학']) s;
do $$declare rid uuid; begin
 select id into strict rid from public.internal_grade_records m where exists(select from public.internal_grade_revisions x
  where x.id=m.id and x.context->>'entry_year'='2025');
 insert into public.internal_grade_revisions(user_id,id,revision,context,"values")
 select user_id,id,2,context,"values"||'{"rank_grade":1}' from public.internal_grade_revisions where id=rid and revision=1;
 update public.internal_grade_records set revision=2 where user_id=auth.uid() and id=rid;
end $$;
set local role authenticated;
do $$declare a jsonb;begin
 a:=public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}';
 assert (a->>'score')::numeric=1003 and (a->>'delta')::numeric=30
   and a->>'minimum'='unknown' and jsonb_array_length(a->'series')=2,a::text;
 raise notice 'updated %',a;
end$$;
commit;
