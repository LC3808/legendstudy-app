-- Local-only assertion for a disposable clone named d6r3ui, after d6_scoring
-- and d6_journey. Supply the same synthetic 45-item key with -v kid=...
-- Browser fixture: a second submitted attempt ...0016 on the 2022-06 grade 3
-- Earth Science I key with only #16 wrong (19/20). The client selects answer
-- 1 in each of three linked questions and resumes after the first. Run once.
-- The grade fixture simulates a new revision. It does not call a grade RPC.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_database()<>'d6r3ui' or inet_server_addr() is not null or current_setting('listen_addresses')<>''
 then raise exception 'local UI fixture only';end if;
end$$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local request.jwt.claim.sub='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
do $$begin
 assert (select count(*) from public.mock_exam_attempts)=2;
 assert (select count(*) from app96_private.m9_practice where owner_id=auth.uid())=3;
 assert (select count(*) from app96_private.m9_practice where owner_id=auth.uid() and correct)=1;
 assert (select count(*) from app96_private.d2_history)=2;
end$$;
select gen_random_uuid() att,jsonb_agg(jsonb_build_object('question_number',question_number,'choice',accepted_answers[1]) order by question_number) answers
 from public.exam_questions where answer_key_version_id=:'kid' \gset
set local role authenticated;
select public.submit_mock_attempt(:'att',null,:'kid',null,'mixed-v2',:'answers') result \gset
select set_config('test.after',:'att',true);
do $$declare a jsonb;begin
 assert public.fetch_own_mock_attempt('00000000-0000-0000-0000-000000000016')->>'correct_count'='19';
 assert public.fetch_own_mock_attempt(current_setting('test.after')::uuid)->>'correct_count'='45';
 a:=public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}';
 assert (a->>'score')::numeric=78.72 and jsonb_array_length(a->'series')=2,a::text;
end$$;
reset role;
insert into public.internal_grade_revisions(user_id,id,revision,context,"values")
 select user_id,id,3,context,"values"||'{"rank_grade":2}' from public.internal_grade_revisions
 where user_id=auth.uid() and revision=2 and "values"->>'subject_name'='국어1';
update public.internal_grade_records set revision=3 where user_id=auth.uid() and id in
 (select id from public.internal_grade_revisions where user_id=auth.uid() and revision=3);
set local role authenticated;
do $$declare a jsonb;begin
 a:=public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}';
 -- All five equal-credit courses are now rank 2. 98 x 0.8 = 78.40.
 assert (a->>'score')::numeric=78.40 and (a->>'delta')::numeric=-.32 and jsonb_array_length(a->'series')=3,a::text;
 raise notice 'New mock persisted separately. After grade revision 3: %',a;
end$$;
commit;
