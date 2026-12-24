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
-- Same isolated account, distinct 2015 curriculum. Never derive from 5-band records.
set local role authenticated;
do $$
declare y int; term int;
begin
 for i in 0..4 loop
  y:=1+i/2;term:=1+i%2;
  perform public.internal_grade_save(gen_random_uuid(),0,gen_random_uuid(),
   jsonb_build_object('school_office','J10','school_code','7530932','curriculum','2015',
    'entry_year',2022,'academic_year',2021+y,'grade',y,'semester',term),
   jsonb_build_object('subject_name','수학'||i,'subject_group','수학','scheme','rank9',
    'category','general','course_profile','standard','units',2,'rank_grade',2,
    'completion_status','completed','recording_context','{"delivery":"regular","document_kind":"internal_report"}'::jsonb));
 end loop;
 assert jsonb_array_length(public.internal_grade_list())=10;
end$$;
reset role;
select app96_private.d6_inputs(auth.uid(),rule,'{"same_basis":1,"department":0}') ->'values' v
 from app96_private.d6_rules where id='d6-ref-25-29-1' \gset
select set_config('qa.comparison',(:'v'::jsonb||'{"exam_kind":"manual"}')::text,true) as scores \gset
set local role authenticated;
do $$
declare
 q jsonb:=jsonb_build_object('university_id','8dc048bb-c1cb-4520-80c5-95fdaf216866','year',2025,
 'rule_id','d6-ref-25-29-1','values',current_setting('qa.comparison')::jsonb);
 res jsonb;
begin
 assert jsonb_array_length(q#>'{values,courses}')=5;
 res:=public.admissions_score(q);
 raise notice 'comparison %',res#>'{benchmarks,0}';
 assert (res#>>'{benchmarks,0,mine}')::numeric=90;
 assert public.admissions_score(jsonb_set(q,'{values,same_basis}','0'))->'benchmarks'='[]';
 assert (public.admissions_progress('{"action":"recent"}')#>>'{items,0,latest,score}')::numeric=78.4;
end$$;
rollback;
