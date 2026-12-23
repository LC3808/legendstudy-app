-- Applied by bundle_v4.py inside the same transaction as candidate.sql.
create table app96_private.m9_sets(
 owner_id uuid not null references auth.users on delete cascade,
 id uuid not null, attempt_id uuid not null references public.mock_exam_attempts on delete cascade,
 tier text not null default 'A' check(tier in ('A','B','C')),
 revision text not null, origin_id uuid not null, questions uuid[] not null,
 created_at timestamptz not null default clock_timestamp(),
 primary key(owner_id,id), foreign key(revision,origin_id) references app96_private.m9_tags,
 check(cardinality(questions) in (3,5))
);
alter table app96_private.m9_practice add column set_id uuid,
 add foreign key(owner_id,set_id) references app96_private.m9_sets;
create unique index m9_once_per_set on app96_private.m9_practice(owner_id,set_id,question_id) where set_id is not null;
create table app96_private.m9_actions(
 owner_id uuid not null references auth.users on delete cascade,
 request_id uuid not null, attempt_id uuid not null references public.mock_exam_attempts on delete cascade,
 origin_id uuid not null, question_id uuid not null, revision text not null,
 action text not null check(action in ('recommend','select','open','solution')), set_id uuid,
 at timestamptz not null default clock_timestamp(),
 primary key(owner_id,request_id), foreign key(owner_id,set_id) references app96_private.m9_sets,
 foreign key(revision,question_id) references app96_private.m9_tags
);
create unique index m9_recommended on app96_private.m9_actions
 (owner_id,attempt_id,origin_id,question_id,revision) where action='recommend';
alter table app96_private.m9_sets enable row level security;
alter table app96_private.m9_actions enable row level security;
revoke all on app96_private.m9_actions,app96_private.m9_sets from public,anon,authenticated;
create or replace function app96_private.erase_m9() returns trigger language plpgsql security definer set search_path='' as $$
begin
 delete from app96_private.m9_actions where owner_id=old.subject_id;
 delete from app96_private.m9_practice where owner_id=old.subject_id;
 delete from app96_private.m9_sets where owner_id=old.subject_id;
 return null;
end$$;

-- Only the private offline compiler supplies origin/destination pairs and explanations.
create table app96_private.m9_links(
 revision text not null,origin_id uuid not null,dest_id uuid not null,
 tier text not null check(tier in ('A','B','C')),reason text not null check(length(reason)>0),
 primary key(revision,origin_id,dest_id),check(origin_id<>dest_id),
 foreign key(revision,origin_id) references app96_private.m9_tags,
 foreign key(revision,dest_id) references app96_private.m9_tags
);
alter table app96_private.m9_links enable row level security;
revoke all on app96_private.m9_links from public,anon,authenticated;

-- Audio evidence is sufficient for analysis only. Never turn it into a practice attempt.
create function app96_private.m9_playable(t jsonb) returns boolean
language sql immutable strict set search_path='' as $$
 select coalesce(t->'playable','true')='true' and coalesce(t->'requires_audio','false')='false'
$$;
revoke all on function app96_private.m9_playable(jsonb) from public,anon,authenticated;

create function app96_private.m9_set_state(s app96_private.m9_sets) returns jsonb
language sql stable set search_path='' as $$
 select jsonb_build_object('id',s.id,'origin',s.origin_id,'tier',s.tier,
   'purpose',min(o.tag->'purposes'->>s.tier),'done',count(p.question_id),
   'hits',count(*) filter(where p.correct),'loss',coalesce(sum(q.points) filter(where not p.correct),0),
   'questions',jsonb_agg(q.info||jsonb_build_object('reason',l.reason,'tier',s.tier,
     'purpose',o.tag->'purposes'->>s.tier,'fresh',false)
     -- A receipt belongs to this exact owner, set and submitted question only.
     ||case when p.question_id is null then '{}'::jsonb else
        jsonb_build_object('answer',p.answer,'correct',p.correct,'accepted',q.accepted_answers)
       end order by x.seq))
 from unnest(s.questions) with ordinality x(id,seq)
 join app96_private.m9_ready q on q.id=x.id and q.revision=s.revision
 join app96_private.m9_ready o on o.id=s.origin_id and o.revision=s.revision
 join app96_private.m9_links l on l.origin_id=o.id and l.dest_id=q.id and l.revision=s.revision and l.tier=s.tier
 left join app96_private.m9_practice p on p.owner_id=s.owner_id and p.set_id=s.id and p.question_id=q.id
 having count(*)=cardinality(s.questions)
$$;

create function app96_private.m9_pdf(p_resource uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and public.account_service_allowed() is true
 and exists(select from app96_private.qa where owner_id=auth.uid())
 and exists(select from app96_private.m9_ready r where p_resource::text in (r.tag->>'paper_id',r.tag->>'solution_id'))
$$;
create function public.app96_m9_pdf_allowed(p_resource uuid) returns boolean
language sql stable security invoker set search_path='' as $$
 select app96_private.m9_pdf(p_resource)
$$;
revoke all on function app96_private.m9_set_state(app96_private.m9_sets),
 app96_private.m9_pdf(uuid),public.app96_m9_pdf_allowed(uuid) from public,anon,authenticated;
grant execute on function app96_private.m9_pdf(uuid),public.app96_m9_pdf_allowed(uuid) to authenticated;

-- First submission for each exam subject. Unlabelled items still count in the denominator.
create or replace view app96_private.m9_ready as
select t.revision, t.tag, q.question_id id,q.question_number num,
 q.answer_key_version_id key_id,q.points,q.accepted_answers,q.answer_type,
 t.tag->>'curriculum' curriculum,t.tag->>'subject' subject,
 t.tag->>'unit' unit,t.tag->>'domain' domain,t.tag->>'item_type' kind,
 (t.tag-'affinity'-'axes'-'purposes')||jsonb_build_object('answer_type',q.answer_type,'slug',c.slug,'title',c.title) info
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
 and p.is_active and p.resource_type='question' and p.exam_subject_id=coalesce((t.tag->>'paper_subject_id')::uuid,es.id)
join public.resources s on s.id=(t.tag->>'solution_id')::uuid and s.content_item_id=c.id
 and s.is_active and s.resource_type='answer_explanation' and s.exam_subject_id=coalesce((t.tag->>'solution_subject_id')::uuid,es.id)
join material_download_private.permissions pp on pp.resource_id=p.id and pp.state='ALLOWED'
 and pp.source_resource_key=p.source_resource_key and pp.sha256=t.tag->>'paper_sha256'
join material_download_private.permissions sp on sp.resource_id=s.id and sp.state='ALLOWED'
 and sp.source_resource_key=s.source_resource_key and sp.sha256=t.tag->>'solution_sha256'
where t.active and q.answer_type in ('multiple_choice','numeric') and q.answer_type=coalesce(t.tag->>'answer_type','multiple_choice') and not q.all_credit and k.paper_variant not like '%짝수형%'
 and cardinality(q.accepted_answers)=1
 and public.scoring_typed_question_valid(q.answer_type,q.accepted_answers,false);

create or replace function app96_private.m9(p_owner uuid,p_attempt uuid,p_origin uuid,p_question uuid,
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
   and app96_private.m9_playable(o.tag) and app96_private.m9_playable(d.tag)
   and (d.id=o.id or (can_more and exists(select from app96_private.m9_links l
     where l.revision=rev and l.origin_id=o.id and l.dest_id=d.id)));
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
   from public.mock_exam_attempts m where m.user_id=u and m.exam_subject_id in (select es.id from public.exam_subjects es join pool t on es.id=(t.tag->>'exam_subject_id')::uuid)
   order by m.exam_subject_id,m.submitted_at,m.id
 ), facts as (
   select e.id attempt,e.submitted_at, r.*, a.is_correct ok,a.submitted_answer is null blank,
          a.points_snapshot-a.awarded_points loss
   from exams e join public.mock_exam_answers a on a.attempt_id=e.id
   join pool r on r.id=a.question_id and r.key_id=e.answer_key_version_id and a.points_snapshot=r.points
 ), axes as materialized (
   select r.id, axis, label from pool r cross join lateral jsonb_each(r.tag->'axes') x(axis,vals)
   cross join lateral jsonb_array_elements_text(vals) y(label)
   union all select id, '', '' from pool
 ), labels as (
   select f.*,a.axis,a.label from facts f join axes a using(id)
 ), per_exam as (
   select axis,label,attempt,submitted_at,count(*) n,count(*) filter(where ok) hits,
     count(*) filter(where not ok and not blank) misses,count(*) filter(where blank) blanks,sum(loss) loss,
     jsonb_agg(id order by num) ids
   from labels group by axis,label,attempt,submitted_at
 ), practice as materialized (
   select p.*, q.points,q.kind,q.tag from app96_private.m9_practice p join pool q on q.id=p.question_id
   where p.owner_id=u and p.revision=rev
 ), latest as (
   -- Keep all events for history and ranking. A repeated answer contributes
   -- only the latest score per question and practice mode to an analysis axis.
   select distinct on (question_id,(origin_id<>question_id)) * from practice
   order by question_id,(origin_id<>question_id),submitted_at desc,request_id desc
 ), steps as (
   select a.axis,a.label,p.origin_id<>p.question_id related,p.correct,p.points,p.kind,p.tag,
     row_number() over(partition by a.axis,a.label,p.origin_id<>p.question_id order by p.submitted_at desc,p.request_id) pos
   from latest p join axes a on a.id=p.question_id
 ), repeated as (
   select axis,label,related,array_agg(term order by term) terms from (
     select a.axis,a.label,s.origin_id<>s.question_id related,term from practice s
     join axes a on a.id=s.question_id
     cross join lateral (select s.kind term union select jsonb_array_elements_text(s.tag->'concepts')) t
     where not correct group by axis,label,related,term having count(*)>=2
   ) x group by axis,label,related
 ), todo as (
   select axis,label,rel related,array_agg(distinct kind order by kind) kinds
   from labels l cross join (values (true),(false)) r(rel)
   where not ok and not exists(select from practice p join axes pa on pa.id=p.question_id
      where (p.origin_id<>p.question_id)=rel and p.kind=l.kind and pa.axis=l.axis and pa.label=l.label)
   group by axis,label,rel
 ), scores as (
   select axis,label,related,count(*) n,count(*) filter(where correct) hits,
    coalesce(sum(points) filter(where not correct),0) loss,
    round(avg(correct::int)*100,1) accuracy,
    jsonb_agg(correct order by pos desc) filter(where pos<=5) recent
   from steps group by axis,label,related
 ), growth as (
   select axis,label,jsonb_agg(jsonb_build_object('related',related,'n',coalesce(n,0),'hits',coalesce(hits,0),
    'loss',coalesce(loss,0),'accuracy',coalesce(accuracy,0),'recent',coalesce(recent,'[]'),
    'repeated',coalesce(terms,'{}'),'untried',coalesce(kinds,'{}')) order by related) data
   from scores full join todo using(axis,label,related) left join repeated using(axis,label,related)
   group by axis,label
 ), groups as (
   select axis,label,sum(n) n,count(*) tests, sum(misses) misses,sum(blanks) blanks,
    count(*) filter(where misses>0) wrong_tests, sum(loss) loss,
    round(sum(hits)*100/sum(n),1) accuracy,round(sum(misses)*100/sum(n),1) wrong_rate,
    jsonb_agg(jsonb_build_object('at',submitted_at,'n',n,'ids',ids,
      'accuracy',round(hits*100.0/n,1)) order by submitted_at,attempt) trend
   from per_exam where axis<>'' group by axis,label
   having axis<>'교차' or (count(*)>=2 and sum(n)>=3)
 ), current_items as (
   select r.*,a.is_correct ok from pool r join public.mock_exam_answers a
     on a.question_id=r.id and a.attempt_id=p_attempt where r.key_id=anchor
 ), history as (
   select question_id,count(*) uses,count(*) filter(where not correct) revisit from practice group by question_id
 ), seen as (
   select distinct a.question_id from public.mock_exam_answers a join public.mock_exam_attempts m
     on m.id=a.attempt_id where m.user_id=u
 ), ranked as (
   select o.id origin, q.id,l.tier,
     q.info||jsonb_build_object('reason',l.reason,'tier',l.tier,'purpose',o.tag->'purposes'->>l.tier,
       'fresh',h.uses is null and se.question_id is null) info,
     row_number() over(partition by o.id,l.tier order by
       (h.uses is null and se.question_id is null) desc,
       coalesce((q.tag->'grammar_concepts') ?| array(select jsonb_array_elements_text(o.tag->'grammar_concepts')),false) desc,
       coalesce(h.revisit,0) desc,coalesce(h.uses,0),q.id) pos
   from current_items o join app96_private.m9_links l on l.revision=rev and l.origin_id=o.id
   join pool q on q.id=l.dest_id
   left join history h on h.question_id=q.id left join seen se on se.question_id=q.id
   where not o.ok and can_more and app96_private.m9_playable(o.tag) and app96_private.m9_playable(q.tag)
 ), suggestions as materialized (
   select origin,tier,jsonb_agg(info order by pos) offers from ranked where pos<=5 group by origin,tier
 ), sessions as (
   select app96_private.m9_set_state(s) dto,created_at from app96_private.m9_sets s
    where s.owner_id=u and s.attempt_id=p_attempt and s.revision=rev and can_more
 )
 select jsonb_build_object('state','ready','revision',rev,'subject',subj,'curriculum',curr,
   'tests',(select count(*) from exams),'total',(select sum(question_count) from exams),
   'overall',(select jsonb_build_object('n',count(*),'hits',count(*) filter(where ok),
      'accuracy',round(100.0*count(*) filter(where ok)/nullif(count(*),0),1)) from facts),
   'covered',(select count(*) from facts),
   'coverage',(select round((select count(*) from facts)*100.0/nullif(sum(question_count),0),1) from exams),
   'sets',coalesce((select jsonb_agg(dto order by created_at desc) from sessions where dto is not null),'[]'),
   'growth',coalesce((select data from growth where axis=''),'[]'),
   'groups',coalesce((select jsonb_agg(to_jsonb(g)||jsonb_build_object('growth',coalesce(b.data,'[]'))
      order by axis,accuracy,label) from groups g left join growth b using(axis,label)),'[]'),
   'items',coalesce((select jsonb_agg(x.info||jsonb_build_object('current',i.ok,
      'related',coalesce((select offers from suggestions where origin=x.id and tier='A'),'[]'),
      'alternatives',jsonb_build_object(
        'B',coalesce((select offers from suggestions where origin=x.id and tier='B'),'[]'),
        'C',coalesce((select offers from suggestions where origin=x.id and tier='C'),'[]')),
      'practice',coalesce((select jsonb_agg(jsonb_build_object('at',p.submitted_at,'correct',p.correct,
       'related',p.question_id<>p.origin_id) order by p.submitted_at,p.request_id)
       from practice p where p.origin_id=x.id),'[]')) order by x.key_id,x.num)
      from pool x left join current_items i on i.id=x.id
      where i.id is not null or x.id in (select id from facts)),'[]')) into v_result;
 -- Record unique offers only. Refreshing a chart is not a second recommendation.
 insert into app96_private.m9_actions(owner_id,request_id,attempt_id,origin_id,question_id,revision,action)
 select u,gen_random_uuid(),p_attempt,(i->>'question_id')::uuid,(j->>'question_id')::uuid,rev,'recommend'
 from jsonb_array_elements(v_result->'items') i cross join lateral jsonb_array_elements(
   (i->'related')||(i->'alternatives'->'B')||(i->'alternatives'->'C')) j
 on conflict do nothing;
 return v_result;
end$$;

-- Serialize each owner's mutations on the same QA row as individual answers.
create function app96_private.m9_session(p_owner uuid,p_attempt uuid,p_revision text,p_action text,
 p_request uuid,p_origin uuid,p_question uuid,p_set uuid,p_size int,p_answer int)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 u uuid:=auth.uid(); s app96_private.m9_sets; dto jsonb; response jsonb; selected uuid[];
 old_step app96_private.m9_practice; event app96_private.m9_actions; allowed boolean;
 wanted text:=case p_action when 'start' then 'A' when 'start_b' then 'B' when 'start_c' then 'C' end;
begin
 if u is null or p_owner is distinct from u or public.account_service_allowed() is not true then
   raise insufficient_privilege;
 end if;
 perform 1 from app96_private.qa where owner_id=u for update;
 if not found or p_request is null or p_origin is null or p_revision is null then raise insufficient_privilege; end if;
 allowed:=app96_private.related_allowed(u);
 if not exists(select from public.mock_exam_attempts a
    join public.mock_exam_answers z on z.attempt_id=a.id and z.question_id=p_origin and not z.is_correct
    join app96_private.m9_ready o on o.key_id=a.answer_key_version_id and o.id=z.question_id
    where a.user_id=u and a.id=p_attempt and o.revision=p_revision and app96_private.m9_playable(o.tag)) then raise insufficient_privilege; end if;
 if wanted is not null then
   if not allowed or p_size is null or p_size not in (3,5) or num_nonnulls(p_set,p_question,p_answer)>0
   then raise invalid_parameter_value; end if;
   select * into s from app96_private.m9_sets where owner_id=u and id=p_request;
   if found then
     if (s.attempt_id,s.origin_id,s.revision,s.tier,cardinality(s.questions))
         is distinct from (p_attempt,p_origin,p_revision,wanted,p_size) then raise invalid_parameter_value; end if;
   else
     dto:=app96_private.m9(u,p_attempt,null,null,null,null,null);
     select array_agg((q->>'question_id')::uuid order by pos) into selected
     from jsonb_array_elements(dto->'items') i
     cross join lateral jsonb_array_elements(case when wanted='A' then i->'related'
        else i->'alternatives'->wanted end) with ordinality t(q,pos)
     where (i->>'question_id')::uuid=p_origin and pos<=p_size;
     if (select count(distinct x) from unnest(selected) x)<>p_size then raise invalid_parameter_value; end if;
     insert into app96_private.m9_sets(owner_id,id,attempt_id,revision,origin_id,questions,tier)
     values(u,p_request,p_attempt,p_revision,p_origin,selected,wanted) returning * into s;
   end if;
   return app96_private.m9_set_state(s);
 end if;
 if p_size is not null or p_question is null then raise invalid_parameter_value; end if;
 if p_set is not null then
   select * into s from app96_private.m9_sets where owner_id=u and id=p_set and attempt_id=p_attempt
     and origin_id=p_origin and p_question=any(questions) and revision=p_revision;
   if not found or not allowed then raise insufficient_privilege; end if;
   dto:=app96_private.m9_set_state(s);
   if dto is null then raise invalid_parameter_value; end if;
 end if;
 if p_action='submit' then
   if p_set is null or p_answer is null then raise invalid_parameter_value; end if;
   select * into old_step from app96_private.m9_practice where owner_id=u and request_id=p_request;
   if found then
     if old_step.set_id is distinct from p_set then raise invalid_parameter_value; end if;
   elsif s.questions[1+(dto->>'done')::int] is distinct from p_question then
     raise invalid_parameter_value;
   end if;
   response:=app96_private.m9(u,p_attempt,p_origin,p_question,p_answer,p_request,p_revision);
   update app96_private.m9_practice set set_id=p_set where owner_id=u and request_id=p_request and set_id is null;
   return response||jsonb_build_object('set',app96_private.m9_set_state(s));
 end if;
 if p_action is null or p_action not in ('select','open','solution') or p_answer is not null then
   raise invalid_parameter_value; end if;
 if not exists(select from app96_private.m9_ready o join app96_private.m9_ready q on q.revision=o.revision
   where app96_private.m9_playable(q.tag) and o.id=p_origin and q.id=p_question and o.revision=p_revision and
     (p_question=p_origin or (allowed and exists(select from app96_private.m9_links l
       where l.revision=p_revision and l.origin_id=o.id and l.dest_id=q.id))))
   then raise insufficient_privilege; end if;
 if p_action='solution' and not exists(select from app96_private.m9_practice
   where owner_id=u and question_id=p_question and attempt_id=p_attempt and origin_id=p_origin
     and revision=p_revision and set_id is not distinct from p_set) then raise insufficient_privilege; end if;
 insert into app96_private.m9_actions(owner_id,request_id,attempt_id,origin_id,question_id,revision,action,set_id)
 values(u,p_request,p_attempt,p_origin,p_question,p_revision,p_action,p_set) on conflict do nothing;
 select * into event from app96_private.m9_actions where owner_id=u and request_id=p_request;
 if (event.attempt_id,event.origin_id,event.question_id,event.revision,event.action,event.set_id)
 is distinct from (p_attempt,p_origin,p_question,p_revision,p_action,p_set) then raise invalid_parameter_value; end if;
 return jsonb_build_object('state','recorded');
end$$;
create function public.app96_m9_session(p_owner uuid,p_attempt uuid,p_revision text,p_action text,
 p_request uuid,p_origin uuid,p_question uuid default null,p_set uuid default null,
 p_size int default null,p_answer int default null)
returns jsonb language sql security invoker set search_path='' as $$
 select app96_private.m9_session(p_owner,p_attempt,p_revision,p_action,p_request,p_origin,p_question,p_set,p_size,p_answer)
$$;
revoke all on function app96_private.m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int),
 public.app96_m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int) from public,anon,authenticated;
grant execute on function app96_private.m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int),
 public.app96_m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int) to authenticated;

-- Admin-only aggregate. Per-axis rows are not additive across overlapping labels.
create view app96_private.m9_usage as
with events as (
 select owner_id,revision,question_id,action,null::boolean correct from app96_private.m9_actions where origin_id<>question_id
 union all select owner_id,revision,question_id,'answered',correct from app96_private.m9_practice where origin_id<>question_id
 union all select s.owner_id,s.revision,s.origin_id,'started',null from app96_private.m9_sets s
 union all select s.owner_id,s.revision,s.origin_id,'completed',null from app96_private.m9_sets s
 where cardinality(s.questions)=(select count(*) from app96_private.m9_practice p where p.owner_id=s.owner_id and p.set_id=s.id)
), by_user as (
 select e.owner_id,e.revision,axis,label,e.action,count(*) n,count(*) filter(where e.correct) hits
 from events e join app96_private.m9_tags t using(question_id,revision)
 cross join lateral (select '전체' axis,'전체' label union all
   select key,jsonb_array_elements_text(value) from jsonb_each(t.tag->'axes') where key<>'교차') scope
 group by 1,2,3,4,5
)
select revision,axis,label,action,count(*) participants,sum(n) events,count(*) filter(where n>1) repeat_users,
 case when action='answered' then round(100*sum(hits)/sum(n),1) end accuracy
 from by_user group by 1,2,3,4;
revoke all on app96_private.m9_usage from public,anon,authenticated;
