-- Disposable cluster only. Use the APP93 manual RPC and the real catalog.
select set_config('test.uid',gen_random_uuid()::text,false);
insert into auth.users values(auth.uid());
do $$declare h record; req uuid; mode int; form text; r manual_mock_scores;
begin
 for h in select distinct on (e.year,e.grade_level,e.exam_type,v.paper_variant,p.evidence_tier)
 e.content_item_id eid, v.exam_subject_id sid, v.paper_variant, p.evidence_tier, v.max_score
 from mock_exam_scoring_availability_v4 v join exam_subjects s on s.id=v.exam_subject_id
 join exams e on e.content_item_id=s.content_item_id
 left join mock_grade_policies p on p.answer_key_version_id=v.answer_key_version_id and p.is_current
 where e.year between 2015 and 2020 and v.availability='scoring_available' loop
 for mode in 1..4 loop
  req:=gen_random_uuid();
  form:=case when mode in(1,3) and h.paper_variant='홀수형' then '짝수형' else h.paper_variant end;
  perform save_own_manual_scores(auth.uid(),jsonb_build_object('request_id',req,'input_method','self_reported',
   'exam_content_item_id',h.eid,'subjects',jsonb_build_array(jsonb_build_object('exam_subject_id',h.sid,
   'paper_variant',form,'raw_score',case when mode=1 then 0 when mode>=3 then h.max_score end,
   'student_grade',case when mode in(2,3) then 4 end))));
  select * into strict r from manual_mock_scores where request_id=req;
  assert r.paper_variant=form;
  assert (r.raw_score is null)=(mode=2);
  if mode in (2,3) then
   assert r.grade_kind='student' and r.student_grade=4 and r.system_grade is null;
  elsif h.evidence_tier is null then
   assert r.grade_kind='unavailable' and r.system_grade is null;
  else
   assert r.grade_kind=case h.evidence_tier when 'A' then 'confirmed' else 'estimated' end;
   assert r.system_grade=case mode when 1 then 9 else 1 end;
  end if;
 end loop;
 end loop;
 assert jsonb_array_length(list_own_manual_scores(auth.uid()))=(select count(*) from manual_mock_scores);
end$$;
select count(*),count(*) filter(where paper_variant='짝수형') from manual_mock_scores;
