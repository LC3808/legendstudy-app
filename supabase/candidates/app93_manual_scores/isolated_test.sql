-- Run only in a disposable empty PostgreSQL cluster.
\set ON_ERROR_STOP on
create role authenticated;
create role anon;
create schema auth;
create schema account_private;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql as $$select current_setting('test.uid')::uuid$$;
create function account_private.allowed(uuid) returns boolean language sql as $$select true$$;
create table public.content_items(id uuid primary key,title text,is_active bool,merged_into_content_item_id uuid);
create table public.exams(content_item_id uuid primary key,year int,grade_level int,exam_date date,academic_year int,exam_type text,exam_month int);
create table public.exam_subjects(id uuid primary key,content_item_id uuid,subject_id uuid,raw_subject_label text,is_active bool);
create table public.subjects(id uuid primary key,code text,category text);
create table public.mock_exam_scoring_availability_v3(exam_subject_id uuid,answer_key_version_id uuid,paper_variant text,max_score numeric,availability text);
create table public.mock_grade_feature_control(singleton bool,policy_enabled bool);
create table public.mock_grade_reference_bindings(answer_key_version_id uuid,reference_ids uuid[],is_current bool);
create table public.grade_cutoff_references(id uuid,grade int,assessment_method text,raw_certainty text,status text,raw_score numeric,raw_score_min numeric,raw_score_max numeric);
create table public.mock_grade_policies(id uuid,answer_key_version_id uuid,version int,status text,is_current bool,evidence_tier text,grade_count int,lower_bounds numeric[],upper_bounds numeric[]);
\ir install.sql
\ir verify.sql
insert into mock_grade_feature_control values(true,true);
select set_config('test.uid',gen_random_uuid()::text,false);
insert into auth.users values(auth.uid());
insert into content_items values(md5('exam')::uuid,'test',true,null);
insert into exams values(md5('exam')::uuid,2025,3,'2025-11-13',2026,'csat',11);
insert into subjects select md5(x)::uuid,x,'공통' from unnest(array['english','math','korean','korean_history']) x;
insert into exam_subjects select id,md5('exam')::uuid,id,code,true from subjects;
insert into mock_exam_scoring_availability_v3 select id,id,'공통',case when code='korean_history' then 50 else 100 end,'scoring_available' from subjects;
insert into mock_grade_policies select gen_random_uuid(),id,1,'published',true,case when code='english' then 'A' else 'C' end,9,array[90,80,70,60,50,40,30,20],array[90,80,70,60,50,40,30,20] from subjects where code in ('english','math');
grant usage on schema auth to authenticated;
set role authenticated;
do $$
declare u uuid:=auth.uid(); payload jsonb; rows jsonb; r jsonb; v jsonb;
begin
 select jsonb_build_object('request_id',gen_random_uuid(),'exam_content_item_id',md5('exam')::uuid,'input_method','self_reported','subjects',jsonb_agg(jsonb_build_object('exam_subject_id',md5(x)::uuid,'paper_variant','공통','raw_score',s,'student_grade',g))) into payload
 from (values('english',88.5,null::int),('math',0,null),('korean',null,2),('korean_history',12,null)) as items(x,s,g);
 perform save_own_manual_scores(u,payload);
 perform save_own_manual_scores(u,payload);
 rows:=list_own_manual_scores(u);
 assert jsonb_array_length(rows)=4;
 for r in select value from jsonb_array_elements(rows) loop
  case r->>'subject_label'
    when 'english' then assert r->>'grade_kind'='confirmed' and r->>'system_grade'='2' and r->>'raw_score'='88.5'; v:=r;
    when 'math' then assert r->>'grade_kind'='estimated' and r->>'system_grade'='9' and r->>'raw_score'='0';
    when 'korean' then assert r->>'raw_score' is null and r->>'student_grade'='2';
    else assert r->>'grade_kind'='unavailable' and r->>'system_grade' is null;
  end case;
 end loop;
 begin perform list_own_manual_scores(gen_random_uuid());raise exception 'owner check';exception when insufficient_privilege then null;end;
 begin perform save_own_manual_scores(u,jsonb_set(payload,'{subjects,3,raw_score}','110')||jsonb_build_object('request_id',gen_random_uuid()));raise exception 'max';exception when check_violation then null;end;
 assert jsonb_array_length(list_own_manual_scores(u))=4;
 payload:=payload||jsonb_build_object('request_id',gen_random_uuid(),'id',v->>'id','revision',1,'subjects',jsonb_build_array(v||'{"student_grade":5}'::jsonb));
 perform save_own_manual_scores(u,payload);
 select value into r from jsonb_array_elements(list_own_manual_scores(u)) where value->>'id'=v->>'id';
 assert r->>'student_grade'='5' and r->>'system_grade' is null and r->>'revision'='2';
 begin perform delete_own_manual_score(u,(v->>'id')::uuid,1);raise exception 'stale';exception when raise_exception then if sqlerrm<>'STALE_RECORD' then raise;end if;end;
 perform delete_own_manual_score(u,(v->>'id')::uuid,2);
 assert jsonb_array_length(list_own_manual_scores(u))=3;
end $$;
reset role;
delete from auth.users;
do $$begin assert not exists(select from manual_mock_scores);end$$;
\ir rollback.sql
