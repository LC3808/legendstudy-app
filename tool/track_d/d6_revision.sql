-- Only for the combined disposable scoring + M9.4 fixture, never in a package.
-- The seed catalog lives in stubs. The actual submit RPC writes public attempts.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>''
    or to_regclass('stubs.exam_questions') is null or current_database() not like 'd6r4%'
 then raise exception 'local combined fixture only';end if;
end$$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
-- Run after the five courses have been entered via GradeEditor.
set local request.jwt.claim.sub='00000000-0000-0000-0000-000000000001';
do $$
declare
 exam uuid; es uuid; k uuid; variant text; c text; title text;
begin
 select content_item_id into strict exam from public.exam_subjects where raw_subject_label='영어';
 perform set_config('qa.exam',exam::text,true);
 foreach c in array array['math','korean_history'] loop
  title:=case c when 'math' then '수학' else '한국사' end;
  variant:=case c when 'math' then '미적분 · 홀수형' else '공통' end;
  es:=gen_random_uuid();k:=gen_random_uuid();
  insert into public.subjects(code,name,category,taxonomy_version,is_active) values(c,title,'test','test',true);
  insert into public.exam_subjects(id,content_item_id,source_subject_key,subject_id,taxonomy_version,raw_subject_label,is_active,mapping_status,verified_at)
  select es,exam,c,id,'test',title,true,'verified',now() from public.subjects where code=c;
  insert into public.answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,fetched_at,scoring_version,verification_status)
  values(k,es,exam,variant,1,20,40,'Synthetic','https://example.invalid/grades',repeat('4',64),now(),'mixed-v2','READY');
  insert into public.exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)
  select k,i,'multiple_choice',2,array[1],false,gen_random_uuid() from generate_series(1,20)i;
  update public.answer_key_versions set status='published',is_current=true,verified_at=now() where id=k;
 end loop;
 perform set_config('qa.batch',(select jsonb_agg(jsonb_build_object('exam_subject_id',es1.id,'paper_variant',a.paper_variant,'student_grade',3))::text
  from public.exam_subjects es1 join public.answer_key_versions a on a.exam_subject_id=es1.id where es1.content_item_id=exam),true);
end$$;
set local role authenticated;
do $$declare a jsonb;begin
 assert public.admissions_goal_save('00000000-0000-0000-0000-000000000066',0,'08303fd3-ec87-4976-a9a9-547a1d52f996',2028,null,null,'기계공학부','{}')->>'revision'='1';
 a:=public.admissions_progress('{"action":"follow","goal_id":"00000000-0000-0000-0000-000000000066","goal_revision":1,
 "rule_id":"d6s-550-3-5","revision":"d-20261224.6","confirmed":true,"inputs":{"confirmed":1}}');
 assert (a#>>'{items,0,latest,score}')::numeric=77.92,a::text;
end $$;
do $$
declare
 b jsonb:=jsonb_build_object('input_method','self_reported','exam_content_item_id',current_setting('qa.exam'));
 old jsonb; point jsonb;
begin
 perform public.save_own_manual_scores(auth.uid(),b||jsonb_build_object('request_id',gen_random_uuid(),'subjects',current_setting('qa.batch')::jsonb));
 select x into strict old from jsonb_array_elements(public.list_own_manual_scores(auth.uid()))x where x->>'subject_label'='영어';
 point:=public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}';
 raise notice 'before %',point->>'minimum';
 assert (point->>'score')::numeric=77.92 and point->>'minimum'='unknown';
 perform public.save_own_manual_scores(auth.uid(),b||jsonb_build_object('request_id',gen_random_uuid(),'id',old->'id','revision',old->'revision',
 'subjects',jsonb_build_array(jsonb_build_object('exam_subject_id',old->'exam_subject_id','paper_variant',old->'paper_variant','student_grade',2))));
 point:=public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}';
 raise notice 'after %',point->>'minimum';
 assert (point->>'score')::numeric=77.92 and point->>'minimum'='met';
end$$;
commit;
