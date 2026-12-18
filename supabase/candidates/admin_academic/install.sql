-- Read-only projections. One installation-local key, no additional student store.
create table if not exists student_private.analysis_key (
 singleton boolean primary key default true check(singleton),
 secret bytea not null default extensions.gen_random_bytes(32)
);
revoke all on student_private.analysis_key from public,anon,authenticated;
insert into student_private.analysis_key default values on conflict do nothing;

create or replace function student_private.academic_rows(target uuid)
returns setof jsonb language sql stable set search_path='' as $$
with members as materialized (
 select u.id,u.created_at,p.grade_level,c.school_name,
 encode(extensions.hmac(convert_to(u.id::text,'UTF8'),secret,'sha256'),'hex') sid,
 exists(select from public.admin_users a where a.user_id=u.id) operator,
 coalesce(u.email ~* '@(example[.](com|org|net)|.*[.](invalid|test))$',false)
 or exists(select from essay_ops_private.verified_test_runs t join essay_exam_private.runs r on r.id=t.run_id
 join public.credit_accounts ca on ca.id=r.account_id where ca.user_id=u.id) qa_account
 from auth.users u cross join student_private.analysis_key
 left join public.profiles p on p.id=u.id
 left join student_private.school_display_cache c on c.office_code=p.neis_office_code and c.school_code=p.neis_school_code
 where (target is null or u.id=target) and account_private.allowed(u.id)
), segments as (
 select s.user_id,s.id,s.subject,
 s.started_at+(v->>0)::bigint*interval '1 millisecond' b,
 s.started_at+(v->>1)::bigint*interval '1 millisecond' e
 from public.study_sessions s join members m on m.id=s.user_id
 cross join lateral jsonb_array_elements(s.active_segments) v
 where s.include_in_study_total and s.ended_at is not null
), facts(user_id,kind,at_time,fields) as (
 select id,'가입',created_at,'{}'::jsonb from members
 union all
 select user_id,'공부',greatest(d,b),jsonb_build_object('subject',subject,'session',dense_rank() over(partition by user_id order by id),
 'start',extract(epoch from greatest(d,b))*1000,'end',extract(epoch from least(d+interval '24 hours',e))*1000)
 from segments cross join lateral generate_series(date_trunc('day',b,'Asia/Seoul'),e,interval '24 hours') d where d<e and b<e
 union all
 select a.user_id,'모의고사',a.submitted_at,jsonb_build_object(
 'source',case when s.attempt_id is null then '자동·기존' else '자동' end,
 'examId',coalesce(s.exam_id,e.content_item_id),'exam',coalesce(s.exam_title,c.title),'paper',a.exam_subject_id,'variant',a.paper_variant,
 'subject',coalesce(s.subject_label,es.raw_subject_label,sub.name),'group',sub.name,
 'year',coalesce(s.year,e.year),'academicYear',coalesce(s.academic_year,e.academic_year),
 'level',coalesce(s.grade_level,e.grade_level),'score',a.raw_score,'max',a.max_score,
 'grade',coalesce(s.actual_grade,case when d.id is null then coalesce(s.grade_best,a.grade) else d.grade_best end),'worst',case when s.actual_grade is null then case when d.id is null then s.grade_worst else d.grade_worst end end,
 'basis',case when s.actual_grade is not null then '실제 등급' else coalesce(d.grade_kind::text,s.grade_kind::text,a.grade_status::text) end,
 'correct',a.correct_count,'blank',a.unanswered_count,'total',a.question_count,
 'answers',case when target is not null then (select string_agg(q.question_number||case when nullif(trim(q.submitted_answer::text),'') is null then ' –' when q.is_correct then ' ○' else ' ×' end,' · ' order by q.question_number) from public.mock_exam_answers q where q.attempt_id=a.id) end)
 from public.mock_exam_attempts a join members m on m.id=a.user_id
 left join public.mock_exam_result_snapshots s on s.attempt_id=a.id and s.user_id=a.user_id
 left join lateral (select x.* from public.mock_grade_derivations x where x.attempt_id=a.id
 and (select policy_enabled from public.mock_grade_feature_control where singleton) order by x.revision desc limit 1) d on true
 left join public.exam_subjects es on es.id=a.exam_subject_id left join public.subjects sub on sub.id=es.subject_id
 left join public.exams e on e.content_item_id=es.content_item_id left join public.content_items c on c.id=e.content_item_id
 union all
 select a.user_id,'모의고사',a.submitted_at,jsonb_build_object('source','직접','examId',a.exam_id,'exam',a.exam_title,'paper',a.exam_subject_id,
 'variant',a.paper_variant,'subject',a.subject_label,'group',a.subject_group,'year',a.year,'academicYear',e.academic_year,'level',a.grade_level,
 'score',a.raw_score,'max',a.max_score,'grade',coalesce(a.student_grade,a.system_grade),
 'worst',case when a.student_grade is null then a.system_grade_worst end,'basis',case when a.student_grade is not null then '학생 입력' else a.grade_kind::text end)
 from (select distinct on (user_id,id) * from public.manual_mock_scores order by user_id,id,revision desc) a join members m on m.id=a.user_id left join public.exams e on e.content_item_id=a.exam_id
 union all
 select r.user_id,'내신',v.recorded_at,jsonb_build_object('year',v.context->>'academic_year','level',v.context->>'grade',
 'term',v.context->>'semester','curriculum',v.context->>'curriculum','subject',v.values->>'subject_name','group',v.values->>'subject_group',
 'scheme',v.values->>'scheme','score',v.values->'raw_score','max',v.values->'maximum_score','grade',v.values->'rank_grade',
 'achievement',v.values->>'achievement','credits',coalesce(v.values->'credits',v.values->'units'),'mean',v.values->'mean','revision',r.revision,'eligible',
 coalesce(v.values->>'completion_status','') not in ('not_taken','not_completed') and not exists(
 select from public.internal_grade_records z join public.internal_grade_revisions w using(id,user_id,revision)
 where z.user_id=r.user_id and not z.deleted and w.values->>'replaces_course_key'=r.id::text))
 from public.internal_grade_records r join members m on m.id=r.user_id join public.internal_grade_revisions v on (v.user_id,v.id,v.revision)=(r.user_id,r.id,r.revision)
 where not r.deleted
 union all
 select m.id,'논술',r.completed_at,jsonb_build_object('source','회차','university',u.name,'exam',ex.exam_name,'qa',t.run_id is not null,
 'evaluation',(select string_agg(coalesce(q#>>'{evaluation,overall,status}',
 (select string_agg((d->>'criterion_id')||' '||(d->>'level'),', ' order by d->>'criterion_id') from jsonb_array_elements(case when jsonb_typeof(q#>'{evaluation,dimensions}')='array' then q#>'{evaluation,dimensions}' end) d)), ' / ' order by n) from jsonb_array_elements(r.result->'questions') with ordinality as items(q,n)))
 from essay_exam_private.runs r join public.credit_accounts ca on ca.id=r.account_id join members m on m.id=ca.user_id
 left join public.essay_exams ex on ex.id=r.exam_id left join public.universities u on u.id=ex.university_id
 left join essay_ops_private.verified_test_runs t on t.run_id=r.id
 where r.state='completed' and not exists(select from essay_ops_private.hidden_runs h where h.run_id=r.id and h.hidden)
 union all
 select m.id,'논술',r.completed_at,jsonb_build_object('source','수리','university',u.name,'exam',ex.exam_name,
 'evaluation',(select string_agg(e.result#>>'{overall,status}',', ' order by e.id)
 from math_private.session_members sm join lateral (
 select ev.id,ev.result from math_private.session_evaluations se join public.math_evaluations ev on ev.id=se.evaluation_id
 where se.attempt_id=sm.attempt_id and ev.state='COMPLETED' order by se.generation desc limit 1) e on true where sm.run_id=r.id))
 from math_private.session_runs r join members m on m.id=r.student_id
 join public.credit_accounts ca on ca.id=r.account_id and ca.user_id=r.student_id
 left join public.essay_exams ex on ex.id=r.exam_id left join public.universities u on u.id=ex.university_id
 where r.state='completed' and r.completed_at is not null and not exists(select from essay_exam_private.runs x where x.id=r.id)
 union all
 select s.user_id,'논술',e.completed_at,jsonb_build_object('source','레거시','university',u.name,'exam',ex.exam_name,
 'evaluation',(select string_agg(d.criterion_id||' '||d.level_1_to_5,', ' order by d.criterion_id) from public.essay_evaluation_dimensions d where d.evaluation_id=e.id))
 from public.essay_evaluations e join public.essay_practice_sessions s on s.id=e.session_id join members m on m.id=s.user_id
 join public.essay_questions q on q.id=e.question_id join public.essay_exams ex on ex.id=q.essay_exam_id left join public.universities u on u.id=ex.university_id
 where e.invalidated_at is null and e.completed_at is not null and lower(e.status::text)='completed'
 and not exists(select from essay_exam_private.runs x where x.id=e.id)
 and not exists(select from public.essay_evaluations x where x.supersedes_evaluation_id=e.id and x.invalidated_at is null)
 union all
 select a.user_id,'목표',a.created_at,jsonb_build_object('university',u.name,'division',a.intended_division,'year',a.admission_year,'status',a.status,'track',a.admission_type,'priority',a.priority)
 from public.student_target_universities a join members m on m.id=a.user_id left join public.universities u on u.id=a.university_id
 union all
 select a.user_id,'지원',a.created_at,jsonb_build_object('university',a.university_name_snapshot,'division',a.intended_division,'year',a.admission_year,'track',a.admission_name,
 'outcome',(select ev.kind from public.student_application_events ev where ev.user_id=a.user_id and ev.application_id=a.id and not exists(select from public.student_application_events x where x.supersedes_event_id=ev.id) order by ev.occurred_at desc,ev.recorded_at desc limit 1))
 from public.student_applications a join members m on m.id=a.user_id
)
select jsonb_strip_nulls(jsonb_build_object('sid',m.sid,'school',m.school_name,'gradeLevel',m.grade_level,'operator',m.operator,'qaAccount',m.qa_account,
 'kind',kind,'date',(at_time at time zone 'Asia/Seoul')::date,'at',at_time)||fields)
 from facts join members m on m.id=user_id order by at_time desc
$$;
revoke all on function student_private.academic_rows(uuid) from public,anon,authenticated;

create or replace function public.admin_academic_report() returns jsonb language plpgsql stable security definer set search_path='' set statement_timeout='8s' as $$
begin
 if public.admin_operator() is not true or account_private.allowed(auth.uid()) is not true then raise insufficient_privilege; end if;
 return coalesce((select jsonb_agg(x) from student_private.academic_rows(null) x),'[]');
end$$;
create or replace function public.admin_student360(p_account_id uuid,p_include_academic boolean)
returns jsonb language plpgsql stable security definer set search_path='' set statement_timeout='8s' as $$
declare result jsonb;
begin
 if public.admin_operator() is not true or account_private.allowed(auth.uid()) is not true or p_account_id is null or account_private.allowed(p_account_id) is not true then raise insufficient_privilege; end if;
 result:=public.admin_student360(p_account_id);
 if p_include_academic then
 return jsonb_set(result,'{academic_performance}',coalesce((select jsonb_agg(x) from student_private.academic_rows(p_account_id) x),'[]')); end if;
 return result;
end$$;
revoke all on function public.admin_academic_report(),public.admin_student360(uuid,boolean) from public,anon,authenticated;
grant execute on function public.admin_academic_report(),public.admin_student360(uuid,boolean) to authenticated;
