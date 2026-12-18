-- Run only in a disposable empty PostgreSQL cluster.
\ir isolated_test.sql
\ir csat_forms.sql
grant execute on function public.save_own_manual_scores(uuid,jsonb), public.list_own_manual_scores(uuid) to authenticated;
insert into auth.users values(auth.uid());
update mock_exam_scoring_availability_v3 set paper_variant='미적분 · 홀수형' where exam_subject_id=md5('math')::uuid;
set role authenticated;
do $$
declare payload jsonb; rows jsonb; u uuid:=auth.uid();
begin
 payload:=jsonb_build_object('request_id',gen_random_uuid(),'exam_content_item_id',md5('exam')::uuid,'input_method','self_reported',
  'subjects',jsonb_build_array(
   jsonb_build_object('exam_subject_id',md5('math')::uuid,'paper_variant','미적분 · 짝수형','raw_score',80,'student_grade',5),
   jsonb_build_object('exam_subject_id',md5('english')::uuid,'paper_variant','짝수형','raw_score',88.5)));
 perform save_own_manual_scores(u,payload);
 perform save_own_manual_scores(u,payload);
 rows:=list_own_manual_scores(u);
 assert jsonb_array_length(rows)=2;
 assert rows @> '[{"paper_variant":"미적분 · 짝수형","student_grade":5,"system_grade":null},{"paper_variant":"짝수형","system_grade":2}]';
 begin
  perform save_own_manual_scores(u,jsonb_set(payload||jsonb_build_object('request_id',gen_random_uuid()),'{subjects,0,paper_variant}','"기하 · 짝수형"'));
  raise exception 'unexpected elective';
 exception when no_data_found then null; end;
end$$;
reset role;
\ir rollback_csat_forms.sql
