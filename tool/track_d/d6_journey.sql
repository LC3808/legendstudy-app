-- New synthetic fixture in disposable PostgreSQL. The harness passes JSON for
-- the five test courses, one manual English grade and an ungraded MCQ attempt.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only';end if;
end $$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
insert into app96_private.qa(owner_id) values(auth.uid());
create temp table input as select (x->>'id')::uuid id,x->'context' ctx,x->'values' v from jsonb_array_elements(:'five'::jsonb)x;
insert into public.internal_grade_records select auth.uid(),id,1,false from input;
insert into public.internal_grade_revisions(user_id,id,revision,context,"values") select auth.uid(),id,1,ctx,v from input;
\if :{?scored}
do $$begin
 assert exists(select from public.manual_mock_scores where user_id=auth.uid() and student_grade=3);
 assert exists(select from public.mock_exam_result_snapshots where user_id=auth.uid() and raw_score=2);
end $$;
\else
insert into public.manual_mock_scores(user_id,id,revision,exam_id,subject_label,student_grade,submitted_at,year)
 select auth.uid(),gen_random_uuid(),1,gen_random_uuid(),'영어',(x->>'student_grade')::int,'2026-09-01',2026
 from jsonb_array_elements(:'manual'::jsonb)x where x->>'exam_subject_id'='e';
do $$declare r jsonb;begin
 select rule into strict r from app96_private.d6_rules where id='d6s-550-3-5';
 assert app96_private.d6_inputs(auth.uid(),r,'{"confirmed":1}')#>>'{values,g_en}'='3';
end $$;
insert into public.mock_exam_result_snapshots(user_id,attempt_id,exam_id,subject_label,submitted_at,actual_grade)
 select auth.uid(),gen_random_uuid(),gen_random_uuid(),'국어','2026-12-01',(:'auto'::jsonb->>'grade')::int;
\endif
do $$declare r jsonb;begin
 select rule into strict r from app96_private.d6_rules where id='d6s-550-3-5';
 assert not ((app96_private.d6_inputs(auth.uid(),r,'{"confirmed":1}')->'values') ?| array['g_en','g_ko']);
end $$;
set local role authenticated;
do $$declare a jsonb;begin
 assert public.admissions_goal_save('00000000-0000-0000-0000-000000000066',0,'08303fd3-ec87-4976-a9a9-547a1d52f996',2028,null,null,'기계공학부','{}')->>'revision'='1';
 a:=public.admissions_progress('{"action":"follow","goal_id":"00000000-0000-0000-0000-000000000066","goal_revision":1,
 "rule_id":"d6s-550-3-5","revision":"d-20261224.6","confirmed":true,"inputs":{"confirmed":1}}');
 assert (a#>>'{items,0,latest,score}')::numeric=77.92,a::text;
end $$;
reset role;
insert into public.internal_grade_revisions(user_id,id,revision,context,"values")
 select auth.uid(),id,2,ctx,v||'{"rank_grade":1}' from input where v->>'rank_grade'='3';
update public.internal_grade_records set revision=2 where user_id=auth.uid() and id in (select id from input where v->>'rank_grade'='3');
set local role authenticated;
do $$declare a jsonb;begin
 a:=public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}';
 assert (a->>'score')::numeric=78.72 and (a->>'delta')::numeric=.8 and jsonb_array_length(a->'series')=2,a::text;
 raise notice 'D6 home %',a;
end $$;
commit;
