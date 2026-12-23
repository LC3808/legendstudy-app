-- Exercise a new elective, an older key and a scoped alias with the real scoring function.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
   raise exception 'Disposable test cluster required'; end if;
end$$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
do $$
declare
 origin app96_private.m9_ready; attempt uuid; label text; result jsonb; item jsonb;
begin
 foreach label in array array['elective','older','alias','compound'] loop
   select * into strict origin from app96_private.m9_ready
   where case label
     when 'elective' then subject='수학' and answer_type='numeric' and (tag->>'year')::int between 2021 and 2023
       and num>22 and tag?'link_revision'
     when 'older' then tag->>'year'='2020'
     when 'alias' then tag->>'answer_key_version_id'='35fba480-f0dd-5f7a-aa9d-6d2dfddb08fb'
     else subject='국어' and tag?'passage_group' and jsonb_array_length(tag->'works')>1 and tag->>'source_revision'='m9-20261223.3'
   end order by id limit 1;
   attempt:=gen_random_uuid();
   insert into public.mock_exam_attempts values(attempt,auth.uid(),(origin.tag->>'exam_subject_id')::uuid,
      now(),origin.key_id,(select count(*) from public.exam_questions where answer_key_version_id=origin.key_id));
   insert into public.mock_exam_answers values(attempt,origin.id,null,false,origin.points,0);
   result:=public.app96_m9(auth.uid(),attempt);
   select i into strict item from jsonb_array_elements(result->'items') i where i->>'question_id'=origin.id::text;
   assert item->>'variant'=origin.tag->>'variant' and not item?'accepted_answers';
   assert public.app96_m9_pdf_allowed((item->>'paper_id')::uuid);
   assert public.app96_m9_pdf_allowed((item->>'solution_id')::uuid);
   assert (public.app96_m9(auth.uid(),attempt,origin.id,origin.id,origin.accepted_answers[1]::int,
         gen_random_uuid(),origin.revision)->>'correct')::boolean;
 end loop;
end$$;
rollback;
