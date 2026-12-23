-- Isolated QA extension AFTER app96_integrated. Never run with the legacy import.
-- No new account, entitlement, scoring key, primary attempt or classification is enabled here.
begin;
create table app96_private.m9_tags (
  revision text not null check (length(revision)>0),
  question_id uuid not null,
  tag jsonb not null,
  active boolean not null default false,
  primary key(revision,question_id),
  check ((jsonb_typeof(tag)='object' and tag->'verified'='true'
    and (tag->>'question_id')::uuid=question_id
    and length(tag->>'source')>0 and length(tag->>'method')>0
    and length(tag->>'curriculum')>0 and length(tag->>'subject')>0
    and jsonb_typeof(coalesce(tag->'concepts','[]'))='array'
    and coalesce(nullif(tag->>'unit',''),nullif(tag->>'domain',''),nullif(tag->>'item_type','')) is not null) is true)
);
create unique index m9_one_active on app96_private.m9_tags(question_id) where active;
create table app96_private.m9_practice (
  owner_id uuid not null references auth.users(id) on delete cascade,
  request_id uuid not null,
  attempt_id uuid not null references public.mock_exam_attempts(id) on delete cascade,
  origin_id uuid not null, question_id uuid not null, revision text not null,
  answer integer not null, correct boolean not null,
  submitted_at timestamptz not null default clock_timestamp(),
  primary key(owner_id,request_id),
  foreign key(revision,origin_id) references app96_private.m9_tags,
  foreign key(revision,question_id) references app96_private.m9_tags
);
alter table app96_private.m9_tags enable row level security;
alter table app96_private.m9_practice enable row level security;
revoke all on app96_private.m9_tags,app96_private.m9_practice from public,anon,authenticated;
create function app96_private.erase_m9() returns trigger language plpgsql security definer set search_path='' as $$
begin
 delete from app96_private.m9_practice where owner_id=old.subject_id;
 return null;
end$$;
revoke all on function app96_private.erase_m9() from public,anon,authenticated;
create trigger app96_erase_m9 after update of phase on public.account_deletion_requests
 for each row when(old.phase='PERSONAL' and new.phase='STORAGE')
 execute function app96_private.erase_m9();

-- Rejoin live keys and active full PDFs. Never send a crop without its stimulus.
create view app96_private.m9_ready as
select t.revision, t.tag, q.question_id id,q.question_number num,
 q.answer_key_version_id key_id,q.points,q.accepted_answers,q.answer_type,
 t.tag->>'curriculum' curriculum,t.tag->>'subject' subject,
 t.tag->>'unit' unit,t.tag->>'domain' domain,t.tag->>'item_type' kind,
 t.tag||jsonb_build_object('answer_type',q.answer_type,'slug',c.slug,'title',c.title) info
from app96_private.m9_tags t
join public.exam_questions q on q.question_id=t.question_id
 and q.answer_key_version_id=(t.tag->>'answer_key_version_id')::uuid
 and q.question_number=(t.tag->>'number')::integer and q.points=(t.tag->>'points')::numeric
join public.mock_exam_scoring_availability_v4 k on k.answer_key_version_id=q.answer_key_version_id
 and k.availability='scoring_available' and k.paper_variant=t.tag->>'variant'
 and k.exam_subject_id=(t.tag->>'exam_subject_id')::uuid
join public.exam_subjects es on es.id=k.exam_subject_id and es.is_active
join public.content_items c on c.id=es.content_item_id and c.is_active and c.id=(t.tag->>'exam_id')::uuid
join public.resources p on p.id=(t.tag->>'paper_id')::uuid and p.content_item_id=c.id
 and p.is_active and p.resource_type='question' and p.exam_subject_id=es.id
join public.resources s on s.id=(t.tag->>'solution_id')::uuid and s.content_item_id=c.id
 and s.is_active and s.resource_type='answer_explanation' and s.exam_subject_id=es.id
where t.active and q.answer_type='multiple_choice' and not q.all_credit and k.paper_variant not like '%짝수형%'
 and cardinality(q.accepted_answers)=1
 and public.scoring_typed_question_valid(q.answer_type,q.accepted_answers,false);
revoke all on app96_private.m9_ready from public,anon,authenticated;

-- Free pilot. Keep related practice separate from free analysis and wrong-answer review.
create function app96_private.related_allowed(u uuid) returns boolean language sql stable security invoker set search_path='' as $$
 select u=auth.uid() and exists(select from app96_private.qa where owner_id=u)
$$;
revoke all on function app96_private.related_allowed(uuid) from public,anon,authenticated;

create function app96_private.m9(p_owner uuid,p_attempt uuid,p_origin uuid,p_question uuid,
 p_answer integer,p_request uuid,p_revision text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 u uuid:=auth.uid(); anchor uuid; rev text; subj text; curr text; v_result jsonb;
 dest app96_private.m9_ready%rowtype; prior app96_private.m9_practice%rowtype;
 graded jsonb; can_more boolean;
begin
 if u is null or u is distinct from p_owner or public.account_service_allowed() is not true then
   raise insufficient_privilege;
 end if;
 perform 1 from app96_private.qa where owner_id=u for update;
 if not found then raise insufficient_privilege; end if;
 select answer_key_version_id into anchor from public.mock_exam_attempts where id=p_attempt and user_id=u;
 if not found then raise insufficient_privilege; end if;
 can_more:=app96_private.related_allowed(u);
 select r.revision,r.subject,r.curriculum into rev,subj,curr from app96_private.m9_ready r
 where r.key_id=anchor order by r.num limit 1;
 if rev is null then return jsonb_build_object('state','unclassified'); end if;
 if num_nonnulls(p_origin,p_question,p_answer,p_request,p_revision)>0 then
   if num_nonnulls(p_origin,p_question,p_answer,p_request,p_revision)<>5 or rev<>p_revision then
     raise invalid_parameter_value;
   end if;
   -- Only retry a missed item, or a different paper with verified matching evidence.
   select d.* into dest from app96_private.m9_ready o
   join public.mock_exam_answers a on a.question_id=o.id and a.attempt_id=p_attempt and not a.is_correct
   join app96_private.m9_ready d on d.id=p_question and d.revision=rev and d.subject=subj and d.curriculum=curr
   where o.id=p_origin and o.key_id=anchor and o.revision=rev and o.subject=subj and o.curriculum=curr
   and (d.id=o.id or (can_more and d.key_id<>o.key_id and d.unit=o.unit and d.kind=o.kind and d.domain=o.domain
      and (d.tag->'concepts') ?| array(select jsonb_array_elements_text(o.tag->'concepts'))));
   if not found then raise insufficient_privilege; end if;
   select * into prior from app96_private.m9_practice where owner_id=u and request_id=p_request;
   if found then
     if (prior.attempt_id,prior.origin_id,prior.question_id,prior.answer,prior.revision)
       is distinct from (p_attempt,p_origin,p_question,p_answer,rev) then raise invalid_parameter_value; end if;
   else
     -- Grade just this answer using the existing mixed engine. Unit weight avoids
     -- manufacturing an integer exam maximum for individual decimal-point items.
     graded:=public.scoring_mixed_v2(jsonb_build_array(jsonb_build_object(
       'question_id',dest.id,'question_number',1,'points',1,'answer_type',dest.answer_type,
       'accepted_answers',dest.accepted_answers,'all_credit',false)), jsonb_build_array(p_answer),null,'unavailable');
     insert into app96_private.m9_practice(owner_id,request_id,attempt_id,origin_id,question_id,revision,answer,correct)
       values(u,p_request,p_attempt,p_origin,p_question,rev,p_answer,(graded->>'correct_count')::int=1)
       returning * into prior;
   end if;
   return jsonb_build_object('state','graded','correct',prior.correct,'answer',prior.answer,
     'accepted',dest.accepted_answers,'at',prior.submitted_at,'related',p_question<>p_origin);
 end if;
 with pool as materialized (
   select * from app96_private.m9_ready where revision=rev and subject=subj and curriculum=curr
 ), exams as (
   select distinct on (m.exam_subject_id) m.id,m.exam_subject_id,m.submitted_at,m.question_count,m.answer_key_version_id
   from public.mock_exam_attempts m where m.user_id=u and m.answer_key_version_id in (select key_id from pool)
   order by m.exam_subject_id,m.submitted_at,m.id
 ), facts as (
   select e.id attempt,e.submitted_at, r.*, a.is_correct ok,a.submitted_answer is null blank,
          a.points_snapshot-a.awarded_points loss
   from exams e join public.mock_exam_answers a on a.attempt_id=e.id
   join pool r on r.id=a.question_id and r.key_id=e.answer_key_version_id and a.points_snapshot=r.points
 ), labels as (
   select f.*,l.axis,l.label from facts f cross join lateral
   (values ('영역',f.domain),('단원',f.unit),('유형',f.kind)) l(axis,label)
   where nullif(l.label,'') is not null
 ), per_exam as (
   select axis,label,attempt,submitted_at,count(*) n,count(*) filter(where ok) hits,
     count(*) filter(where not ok and not blank) misses,count(*) filter(where blank) blanks,sum(loss) loss,
     jsonb_agg(id order by num) ids
   from labels group by axis,label,attempt,submitted_at
 ), groups as (
   select axis,label,sum(n) n,count(*) tests, sum(misses) misses,sum(blanks) blanks,
    count(*) filter(where misses>0) wrong_tests, sum(loss) loss,
    round(sum(hits)*100/sum(n),1) accuracy,round(sum(misses)*100/sum(n),1) wrong_rate,
    jsonb_agg(jsonb_build_object('at',submitted_at,'n',n,'ids',ids,
      'accuracy',round(hits*100.0/n,1)) order by submitted_at,attempt) trend
   from per_exam group by axis,label
 ), practice as (
   select p.* from app96_private.m9_practice p where p.owner_id=u and p.revision=rev
 ), current_items as (
   select r.*,a.is_correct ok from pool r join public.mock_exam_answers a
     on a.question_id=r.id and a.attempt_id=p_attempt where r.key_id=anchor
 ), suggestions as (
   select o.id origin, d.info, d.id, d.fresh, d.revisit
   from current_items o cross join lateral (
     select q.*,
       (select count(*) from practice p where p.question_id=q.id and not p.correct) revisit,
       not exists(select from public.mock_exam_answers a join public.mock_exam_attempts m
       on m.id=a.attempt_id where m.user_id=u and a.question_id=q.id)
       and not exists(select from practice p where p.question_id=q.id) fresh
     from pool q where q.key_id<>o.key_id and q.unit=o.unit and q.kind=o.kind and q.domain=o.domain
       and (q.tag->'concepts') ?| array(select jsonb_array_elements_text(o.tag->'concepts'))
     order by fresh desc,revisit desc,(select count(*) from practice p where p.question_id=q.id),q.id limit 3
   ) d where not o.ok and can_more
 )
 select jsonb_build_object('state','ready','revision',rev,'subject',subj,'curriculum',curr,
   'tests',(select count(*) from exams),'total',(select sum(question_count) from exams),
   'covered',(select count(*) from facts),
   'coverage',(select round((select count(*) from facts)*100.0/nullif(sum(question_count),0),1) from exams),
   'groups',coalesce((select jsonb_agg(to_jsonb(g) order by axis,accuracy,label) from groups g),'[]'),
   'items',coalesce((select jsonb_agg(x.info||jsonb_build_object('current',i.ok,
      'related',coalesce((select jsonb_agg(s.info||jsonb_build_object('fresh',s.fresh)
       order by s.fresh desc,s.revisit desc,s.id) from suggestions s where s.origin=x.id),'[]'),
      'practice',coalesce((select jsonb_agg(jsonb_build_object('at',p.submitted_at,'correct',p.correct,
       'related',p.question_id<>p.origin_id) order by p.submitted_at,p.request_id)
       from practice p where p.origin_id=x.id),'[]')) order by x.key_id,x.num)
      from pool x left join current_items i on i.id=x.id
      where i.id is not null or x.id in (select id from facts)),'[]')) into v_result;
 return v_result;
end$$;
revoke all on function app96_private.m9(uuid,uuid,uuid,uuid,integer,uuid,text) from public,anon,authenticated;
grant execute on function app96_private.m9(uuid,uuid,uuid,uuid,integer,uuid,text) to authenticated;
create function public.app96_m9(p_owner uuid,p_attempt uuid,p_origin uuid default null,p_question uuid default null,
 p_answer integer default null,p_request uuid default null,p_revision text default null)
returns jsonb language sql security invoker set search_path='' as $$
 select app96_private.m9(p_owner,p_attempt,p_origin,p_question,p_answer,p_request,p_revision)
$$;
revoke all on function public.app96_m9(uuid,uuid,uuid,uuid,integer,uuid,text) from public,anon,authenticated;
grant execute on function public.app96_m9(uuid,uuid,uuid,uuid,integer,uuid,text) to authenticated;
commit;
