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
insert into public.subjects(code,name,category,taxonomy_version,is_active)values('earth_science_1','지구과학Ⅰ','science','test',true);
do $practice$
declare
 u uuid:=auth.uid(); src uuid:='74ccef24-d961-54a0-84d1-a9820cb6039a';
 att uuid:='00000000-0000-0000-0000-000000000016'; k uuid; exam uuid; es uuid; rev text:='m9-20261223.4';
 fk record; v jsonb; x jsonb; m jsonb; a jsonb; dest uuid; batch uuid:=gen_random_uuid();
 answer int; hist int; old jsonb;
begin
 for fk in select conrelid::regclass tbl,conname from pg_constraint where confrelid='stubs.mock_exam_attempts'::regclass
 loop
  execute format('alter table %s drop constraint %I, add constraint %I foreign key (attempt_id) references public.mock_exam_attempts(id) on delete cascade',fk.tbl,fk.conname,fk.conname);
 end loop;
 select key_id,(tag->>'exam_id')::uuid,(tag->>'exam_subject_id')::uuid into strict k,exam,es
   from app96_private.m9_ready where id=src;
 insert into public.content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active)
 select exam,id,'m9qa','m9qa','exam','2022년 6월 고3 모의평가','https://example.invalid/m9qa',true from public.source_posts limit 1;
 insert into public.exams(content_item_id,year,grade_level,exam_month,exam_date,exam_type)
 values(exam,2022,3,6,'2022-06-09','national_mock');
 insert into public.exam_subjects(id,content_item_id,source_subject_key,subject_id,taxonomy_version,raw_subject_label,is_active,mapping_status,verified_at)
 select es,exam,'m9qa',id,'test','지구과학Ⅰ',true,'verified',now() from public.subjects where code='earth_science_1';
 insert into public.answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,fetched_at,scoring_version,verification_status)
 values(k,es,exam,'공통',1,20,50,'Synthetic','https://example.invalid/m9qa',repeat('3',64),now(),'mixed-v2','READY');
 insert into public.exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)
 select k,question_number,answer_type,points,accepted_answers,all_credit,question_id from stubs.exam_questions where answer_key_version_id=k;
 update public.answer_key_versions set status='published',is_current=true,verified_at=now() where id=k;
 select jsonb_agg(jsonb_build_object('question_number',question_number,'choice',case when question_id=src then 1 else accepted_answers[1] end) order by question_number)
 into v from public.exam_questions where answer_key_version_id=k;
 select count(*) into hist from app96_private.d2_history;
 old:=public.submit_mock_attempt(att,null,k,null,'mixed-v2',v);
 assert old->>'correct_count'='19' and exists(select from public.mock_exam_answers where attempt_id=att and question_id=src and not is_correct);
 x:=public.app96_m9(u,att);
 assert jsonb_array_length(x->'groups')>0;
 assert exists(select from jsonb_array_elements(x->'items')i where i->>'question_id'=src::text and jsonb_array_length(i->'related')>=3);
 m:=public.app96_m9_session(u,att,rev,'start',batch,src,p_size=>3);
 for i in 0..2 loop
   dest:=(m->'questions'->i->>'question_id')::uuid;
   perform public.app96_m9_session(u,att,rev,'open',gen_random_uuid(),src,dest,batch);
   select accepted_answers[1] into strict answer from app96_private.m9_ready where id=dest;
   a:=public.app96_m9_session(u,att,rev,'submit',gen_random_uuid(),src,dest,batch,null,answer);
   assert (a->>'correct')::boolean and (a#>>'{set,done}')::int=i+1;
   assert public.app96_m9_session(u,att,rev,'solution',gen_random_uuid(),src,dest,batch)->>'state'='recorded';
 end loop;
 assert public.fetch_own_mock_attempt(att)=old;
 assert (select count(*) from public.mock_exam_attempts)=1;
 assert (select count(*) from app96_private.d2_history)=hist;
 assert public.app96_m9(u,att)->'overall'=x->'overall';
 raise notice 'Saved exam → incorrect item → practice 3/3 → solutions, original result unchanged';
end $practice$;
commit;
