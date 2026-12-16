-- APP93 additive. Existing graded attempts, answers, study sessions and wrong notes are untouched.
begin;
create table public.manual_mock_scores(
 user_id uuid not null references auth.users(id) on delete cascade,
 id uuid not null, revision integer not null check(revision>0),
 request_id uuid not null,
 submitted_at timestamptz not null, recorded_at timestamptz not null default now(),
 exam_id uuid not null references public.exams(content_item_id),
 exam_subject_id uuid not null references public.exam_subjects(id),
 paper_variant text not null, subject_id uuid, subject_label text not null, subject_group text not null,
 exam_title text not null, year int not null, grade_level int not null, exam_date date,
 raw_score numeric, max_score numeric not null check(max_score>0),
 student_grade int check(student_grade between 1 and 9),
 system_grade_worst int check(system_grade_worst between system_grade and 9),
 system_grade int check(system_grade between 1 and 9),
 grade_kind text not null check(grade_kind in ('student','estimated','confirmed','unavailable')),
 basis jsonb not null, input_method text not null default 'self_reported' check(input_method='self_reported'),
 primary key(user_id,id,revision),unique(user_id,request_id,exam_subject_id),
 check(raw_score is not null or student_grade is not null),
 check(raw_score between 0 and max_score and raw_score=round(raw_score,3)),
 check(student_grade is null or system_grade is null)
);
alter table public.manual_mock_scores enable row level security;
revoke all on public.manual_mock_scores from public,anon,authenticated;

create function public.list_own_manual_scores(p_owner uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or p_owner is distinct from auth.uid() or account_private.allowed(p_owner) is not true then raise insufficient_privilege; end if;
 return (select coalesce(jsonb_agg(to_jsonb(t)-'user_id'-'request_id'-'basis' order by submitted_at desc,id),'[]')
   from (select distinct on(id) * from public.manual_mock_scores where user_id=p_owner order by id,revision desc)t);
end $$;

create function public.save_own_manual_scores(p_owner uuid,p_payload jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare
 req uuid:=(p_payload->>'request_id')::uuid;
 exam uuid:=(p_payload->>'exam_content_item_id')::uuid;
 target uuid:=(p_payload->>'id')::uuid;
 rev int:=(p_payload->>'revision')::int;
 arr jsonb:=p_payload->'subjects'; x jsonb; m record; old public.manual_mock_scores;
 score numeric; student int; derived int; best int; worst int; kind text; evidence jsonb;
 seen text[]:='{}'; inquiries int:=0; grp text; label text; title text;
 pol public.mock_grade_policies; refs record; prior int;
begin
 if auth.uid() is null or p_owner is distinct from auth.uid() or account_private.allowed(p_owner) is not true then raise insufficient_privilege;end if;
 if req is null or exam is null or p_payload->>'input_method' is distinct from 'self_reported'
   or jsonb_typeof(arr) is distinct from 'array' or jsonb_array_length(arr) not between 1 and 40
   or (target is null)<>(rev is null) or (target is not null and jsonb_array_length(arr)<>1)
 then raise exception 'INVALID_BATCH';end if;
 perform pg_advisory_xact_lock(hashtextextended('manual-score:'||p_owner::text,0));
 select count(*) into prior from public.manual_mock_scores where user_id=p_owner and request_id=req;
 if prior>0 then
   if prior=jsonb_array_length(arr) and not exists(
     select from jsonb_array_elements(arr) j where not exists(
       select from public.manual_mock_scores r where r.user_id=p_owner and r.request_id=req and r.exam_id=exam
       and (target is null and r.revision=1 or target=r.id and r.revision=rev+1)
       and r.exam_subject_id=(j->>'exam_subject_id')::uuid and r.paper_variant=j->>'paper_variant'
       and r.raw_score is not distinct from (j->>'raw_score')::numeric and r.student_grade is not distinct from (j->>'student_grade')::int))
   then return; end if;
   raise exception 'REQUEST_CONFLICT';
 end if;
 if target is not null then
   select * into strict old from public.manual_mock_scores where user_id=p_owner and id=target order by revision desc limit 1;
   if old.revision<>rev or old.exam_id<>exam then raise exception 'STALE_RECORD'; end if;
 end if;
 for x in select value from jsonb_array_elements(arr) loop
   score:=(x->>'raw_score')::numeric; student:=(x->>'student_grade')::int;
   select a.answer_key_version_id as key_id,a.max_score,a.paper_variant,es.id,es.subject_id,es.raw_subject_label,
     s.code,s.category,e.year,e.grade_level,e.exam_date,e.academic_year,e.exam_type,e.exam_month,c.title
    into strict m from public.exam_subjects es join public.exams e using(content_item_id)
    join public.content_items c on c.id=e.content_item_id and c.is_active and c.merged_into_content_item_id is null
    join public.mock_exam_scoring_availability_v3 a on a.exam_subject_id=es.id
    left join public.subjects s on s.id=es.subject_id
    where es.content_item_id=exam and es.is_active and es.id=(x->>'exam_subject_id')::uuid
    and a.paper_variant=x->>'paper_variant' and a.availability='scoring_available'
    and e.exam_type in ('national_mock','evaluation_mock','csat');
   if target is not null and (old.exam_subject_id<>m.id or old.paper_variant<>m.paper_variant) then raise exception 'IMMUTABLE_SUBJECT'; end if;
   grp:=case m.code when 'korean' then '국어' when 'math' then '수학' when 'english' then '영어' when 'korean_history' then '한국사'
      else case when m.category in ('사회탐구','과학탐구','통합') then '탐구' else '기타' end end;
   if grp='탐구' then inquiries:=inquiries+1;end if;
   if inquiries>2 or (grp in ('국어','수학','영어','한국사') and grp=any(seen)) or coalesce(m.subject_id,m.id)::text=any(seen) then raise exception 'INVALID_SUBJECT_SELECTION'; end if;
   seen:=seen||array[grp,coalesce(m.subject_id,m.id)::text];
   label:=case when grp in ('국어','수학') and position(' · ' in m.paper_variant)>0 then grp||' · '||split_part(m.paper_variant,' · ',1) else m.raw_subject_label end;
   title:=case when m.exam_type='csat' and m.academic_year is not null then m.academic_year||'학년도 수능'
     when m.exam_type='evaluation_mock' and m.academic_year is not null then m.academic_year||'학년도 '||m.exam_month||'월 모의평가'
     when m.exam_type='national_mock' then m.year||'년 '||m.exam_month||'월 고'||m.grade_level||' 모의고사' else m.title end;
   derived:=null;worst:=null;kind:='student';evidence:=jsonb_build_object('key',m.key_id,'method','manual-v1');
   if student is null then
     kind:='unavailable';best:=null;worst:=null;
     -- Same pinned same-exam references and bounds as capture_mock_result / preview_mock_grade.
     select count(*) n, bool_and(r.assessment_method='absolute' and r.raw_certainty='confirmed') official,
       min(r.grade) filter(where score>=coalesce(r.raw_score,r.raw_score_min)) lo,
       min(r.grade) filter(where score>=coalesce(r.raw_score,r.raw_score_max)) hi,
       array_agg(r.id order by r.grade) ids into refs
     from public.mock_grade_reference_bindings b join public.grade_cutoff_references r on r.id=any(b.reference_ids)
     where b.answer_key_version_id=m.key_id and b.is_current and r.status='published'
       and coalesce(r.raw_score,r.raw_score_min) is not null and coalesce(r.raw_score,r.raw_score_max) is not null;
     select * into pol from public.mock_grade_policies where answer_key_version_id=m.key_id and is_current and status='published'
       and grade_count=9 and (select policy_enabled from public.mock_grade_feature_control where singleton)
       order by evidence_tier,version desc limit 1;
     if pol.id is not null and (refs.n<>8 or pol.evidence_tier='A' or (not refs.official and pol.evidence_tier in ('B','C'))) then
       best:=9;worst:=9;
       for i in 1..8 loop
         if best=9 and score>=pol.lower_bounds[i] then best:=i;end if;
         if worst=9 and score>=pol.upper_bounds[i] then worst:=i;end if;
       end loop;
       kind:=case when pol.evidence_tier in ('A','B') then 'confirmed' else 'estimated' end;
       evidence:=evidence||jsonb_build_object('policy',pol.id,'version',pol.version);
     elsif refs.n=8 then
       best:=coalesce(refs.lo,9);worst:=coalesce(refs.hi,9);
       kind:=case when refs.official then 'confirmed' else 'estimated' end;
       evidence:=evidence||jsonb_build_object('references',refs.ids);
     end if;
     if best<=worst then derived:=best; if best<>worst then kind:='estimated'; end if; else kind:='unavailable';worst:=null;end if;
     evidence:=evidence||jsonb_build_object('best',best,'worst',worst);
   end if;
   insert into public.manual_mock_scores(user_id,id,revision,request_id,submitted_at,exam_id,exam_subject_id,paper_variant,subject_id,subject_label,subject_group,exam_title,year,grade_level,exam_date,raw_score,max_score,student_grade,system_grade,system_grade_worst,grade_kind,basis)
   values(p_owner,coalesce(target,gen_random_uuid()),coalesce(rev,0)+1,req,coalesce(old.submitted_at,now()),exam,m.id,m.paper_variant,m.subject_id,label,grp,title,m.year,m.grade_level,m.exam_date,score,m.max_score,student,derived,nullif(worst,derived),kind,evidence);
 end loop;
end $$;

create function public.delete_own_manual_score(p_owner uuid,p_id uuid,p_revision int) returns void
language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or p_owner is distinct from auth.uid() or account_private.allowed(p_owner) is not true then raise insufficient_privilege;end if;
 perform pg_advisory_xact_lock(hashtextextended('manual-score:'||p_owner::text,0));
 if p_revision is distinct from (select max(revision) from public.manual_mock_scores where user_id=p_owner and id=p_id)
   or p_revision is null then raise exception 'STALE_RECORD'; end if;
 delete from public.manual_mock_scores where user_id=p_owner and id=p_id;
end $$;
revoke all on function public.list_own_manual_scores(uuid), public.save_own_manual_scores(uuid,jsonb),public.delete_own_manual_score(uuid,uuid,int) from public,anon;
grant execute on function public.list_own_manual_scores(uuid), public.save_own_manual_scores(uuid,jsonb),public.delete_own_manual_score(uuid,uuid,int) to authenticated;
commit;
