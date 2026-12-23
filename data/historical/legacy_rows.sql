-- Isolated PG fixture only. Same catalog size and form mix, no student records.
insert into content_items values(md5('recent')::uuid,true,'exam',null,'fixture');
insert into exams values(md5('recent')::uuid,2026,3,11,'csat',null,null,2027);
insert into exam_subjects(id,content_item_id,is_active,raw_subject_label,source_subject_key)
 select md5('recent/'||i)::uuid,md5('recent')::uuid,true,'fixture',i::text from generate_series(1,1913) i;
insert into answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,
 source_name,source_url,source_digest,points_source_name,points_source_url,points_source_digest,
 scoring_version,verification_status,fetched_at)
 select md5('key/'||i)::uuid,md5('recent/'||case when i>1913 then i-1913 else i end)::uuid,md5('recent')::uuid,
 case when i>1913 then '짝수형' else '공통' end,1,1,2,'fixture','https://example.com/answer',repeat('a',64),
 'fixture','https://example.com/points',repeat('b',64),case when i<=23 then 'mixed-v3-decimal' else 'mixed-v2' end,'READY',now()
 from generate_series(1,1948) i;
insert into exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)
 select id,1,'multiple_choice',2,array[1]::smallint[],false,gen_random_uuid() from answer_key_versions;
update answer_key_versions set status='published',is_current=true,verified_at=statement_timestamp();
