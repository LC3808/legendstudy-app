-- Historical source facts stay in LAB. Store only opted-in goal links, confirmed
-- non-score inputs and derived summaries. No personal score in analytics.
-- Ownership comes from auth.uid(), deletion cascades via QA and source erasure.
-- A decision aid never writes to learning outcomes or actual applications.
create table app96_private.d2_follow(
 owner_id uuid references app96_private.qa(owner_id) on delete cascade,
 goal_id uuid, rule_id text, inputs jsonb not null,
 pending boolean default true not null, stamp text, latest jsonb,
 primary key(owner_id,goal_id,rule_id),
 foreign key(owner_id,goal_id) references public.admissions_goals(user_id,id) on delete cascade);
create table app96_private.d2_history(
 owner_id uuid, goal_id uuid, rule_id text, revision text not null,
 stamp text, point jsonb not null, recorded_at timestamptz default clock_timestamp(),
 primary key(owner_id,goal_id,rule_id,revision,stamp),
 foreign key(owner_id,goal_id,rule_id) references app96_private.d2_follow on delete cascade);
alter table app96_private.d2_follow enable row level security;
alter table app96_private.d2_history enable row level security;
revoke all on app96_private.d2_follow,app96_private.d2_history from public,anon,authenticated;

-- Record a dependency change only. No synchronous scoring on APP95 writes.
create function app96_private.d2_changed() returns trigger language plpgsql security definer set search_path='' as $$
declare u uuid; erased boolean:=tg_op='DELETE'; grade boolean:=tg_table_name='internal_grade_records';
begin
 if tg_table_schema='app96_private' then
   update app96_private.d2_follow set pending=true,latest=null where rule_id=coalesce(new.id,old.id);
   return null;
 end if;
 u:=case when erased then old.user_id else new.user_id end;
 if not exists(select from app96_private.d2_follow where owner_id=u) then return null; end if;
 if tg_table_name='admissions_goals' then
   delete from app96_private.d2_follow where owner_id=u and goal_id=old.id;
   return null;
 end if;
 if grade and not erased then erased:=(to_jsonb(new)->>'deleted')::boolean; end if;
 if erased then
  delete from app96_private.d2_history h using app96_private.d2_follow f
   where h.owner_id=u and (h.owner_id,h.goal_id,h.rule_id)=(f.owner_id,f.goal_id,f.rule_id)
    and (not grade or f.inputs?'confirmed');
 end if;
 update app96_private.d2_follow set pending=true,latest=case when erased then null else latest end
  where owner_id=u and (not grade or inputs?'confirmed');
 return null;
end $$;
create trigger d2_goal after update of revision,deleted,track_ids,university_id,unit_id,year,campus_id on public.admissions_goals
 for each row execute function app96_private.d2_changed();
create trigger d2_grade after insert or update of revision,deleted or delete on public.internal_grade_records
 for each row execute function app96_private.d2_changed();
create trigger d2_manual after insert or update or delete on public.manual_mock_scores
 for each row execute function app96_private.d2_changed();
create trigger d2_mock after insert or update or delete on public.mock_exam_result_snapshots
 for each row execute function app96_private.d2_changed();
create trigger d2_rule after insert or update or delete on app96_private.d2_added
 for each row execute function app96_private.d2_changed();
create trigger d2_base after update or delete on app96_private.admission_d
 for each row execute function app96_private.d2_changed();

-- Only the latest confirmed exam sitting. Never mix different sittings or
-- merge manual grades and auto-scoring of the same subject.
create function app96_private.d2_inputs(u uuid,r jsonb,aux jsonb) returns jsonb
language plpgsql stable set search_path='' as $$
declare
 c jsonb; semesters text; g jsonb; exam text; k text; origin text;
 v jsonb:=aux; scale int:=(r->>'scale')::int; cohorts int; rev text; examrev text;
begin
 if r->>'school'='true' then
  with s as (
   select x.context t,x.values b,x.id,x.revision
   from public.internal_grade_records m join public.internal_grade_revisions x
     on x.user_id=m.user_id and x.id=m.id and x.revision=m.revision
   where m.user_id=u and not m.deleted and
    x.context->>'curriculum'=case when scale=5 then '2022' else '2015' end
    and (r->>'all_subjects'='true' or x.values->>'subject_group' in ('국어','영어','수학','사회','도덕','과학','한국사'))
    and coalesce(x.values->>'completion_status','') not in ('not_taken','not_completed')
    and x.values->>'scheme'<>'pass'
    and not (scale=5 and (coalesce(x.values->>'category','')='convergence'
      or regexp_replace(x.values->>'subject_name','[[:space:]]','','g')~'과학탐구실험|융합선택'))
    and (aux->>'semester'='1' or (x.context->>'grade')::int*2+(x.context->>'semester')::int<=
      case when aux->>'semester'='2' then 5 else 7 end)
  )
  select jsonb_agg(jsonb_build_object('scale',scale,'year',t->'grade','term',t->'semester',
     'kind',case when b->>'scheme'='achievement' or b->>'category'='career' then 'career' else 'rank' end,
     'credits',coalesce(nullif(b->'credits','null'),b->'units'),'grade',b->'rank_grade','achievement',b->'achievement',
     'name',b->>'subject_name','subject',case when b->>'subject_group'='도덕' then '사회' else b->>'subject_group' end) order by id),
     count(distinct t->>'entry_year'),max((t->>'grade')||'학년 '||(t->>'semester')||'학기'),
     string_agg(id::text||':'||revision::text,',' order by id)
   into c,cohorts,semesters,rev from s having bool_and(coalesce(b->>'completion_status','') not in ('retaken','substituted'));
  if c is null or cohorts>1 then return null; end if;
  v:=v||jsonb_build_object('courses',c);
 end if;
 with exams as (
  select exam_id::text e,subject_label s,submitted_at atime,'직접 기록' kind,
   coalesce(student_grade,case when grade_kind='confirmed' and
     coalesce(system_grade_worst,system_grade)=system_grade then system_grade end) grade,
   id::text||':'||revision identity from public.manual_mock_scores where user_id=u
  union all
  select exam_id::text,subject_label,submitted_at,'자동채점',
    coalesce(actual_grade,case when grade_kind='confirmed' and grade_best=grade_worst then grade_best end),
    attempt_id::text from public.mock_exam_result_snapshots where user_id=u
 ), recent as (select e,kind from exams where s in ('국어','수학','영어','한국사')
  order by atime desc,e,kind limit 1), valid as (
  select e,kind,s,min(grade) grade,min(identity) identity from exams join recent using(e,kind)
  where s in ('국어','수학','영어','한국사') group by e,kind,s having count(*)=1 and min(grade) between 1 and 9
 )
 select jsonb_object_agg(s,grade),min(e),min(kind),string_agg(identity,',' order by s) into g,exam,origin,examrev from valid;
 for k in select x->>'key' from jsonb_array_elements(r->'fields') x loop
  if k in ('g_ko','g_math','g_en','english','history') then
   v:=v||jsonb_strip_nulls(jsonb_build_object(k,g->(case k when 'g_ko' then '국어' when 'g_math' then '수학'
      when 'history' then '한국사' else '영어' end)));
  end if;
 end loop;
 if not (v ?| array['g_ko','g_math','g_en','english','history']) then
    exam:=null; examrev:=null; origin:=null;
 end if;
 if exam is not null then v:=v||'{"exam_kind":"mock"}'::jsonb; end if;
 return jsonb_build_object('values',v,'revision',md5(concat_ws('|',rev,exam,examrev,v::text,r->>'revision')),
   'period',concat_ws(' · ',semesters||'까지 누적',origin||' 모의 성적'));
end $$;

create function app96_private.d2_refresh(u uuid,gid uuid,r jsonb,lookup jsonb,aux jsonb) returns jsonb
language plpgsql set search_path='' as $$
declare
 src jsonb; a jsonb; point jsonb; prior jsonb; series jsonb; sid text; result jsonb; k text:=r->>'id';
 prev app96_private.d2_follow; comparable boolean:=false;
begin
 select * into strict prev from app96_private.d2_follow where owner_id=u and goal_id=gid and rule_id=k for update;
 if not prev.pending and prev.latest->>'revision'=r->>'revision' then
   return prev.latest||'{"refreshed":false}'::jsonb;
 end if;
 src:=app96_private.d2_inputs(u,r,aux);
 if src is null then return null; end if;
 sid:=src->>'revision';
 if sid=prev.stamp and prev.latest is not null then
  update app96_private.d2_follow set pending=false where owner_id=u and goal_id=gid and rule_id=k;
  return prev.latest||'{"refreshed":false}'::jsonb;
 end if;
 a:=app96_private.d2_result(r,src->'values',lookup,null);
 if a->>'state'='full' and r->>'phase'='수시' and r?'benchmarks' then
   select exists(select from public.admissions_goals goal cross join jsonb_array_elements(r->'benchmarks') b
    where goal.id=gid and goal.user_id=u and not goal.deleted and b->>'unit_id'=goal.unit_id::text
    and b->>'revision'=r->>'revision' and (cardinality(goal.track_ids)=0 or (b->>'route_id')::uuid=any(goal.track_ids)))
   into comparable;
 end if;
 point:=jsonb_build_object('period',src->>'period','score',a->'score','maximum',a->'maximum','state',a->'state',
  'minimum',a#>>'{minimum,status}','time',clock_timestamp(),'comparison',comparable);
 if point->>'score' is null and coalesce(point->>'minimum','') not in ('met','unmet') and a->'parts'='[]' then return null; end if;
 if point->>'score' is null then point:=point||jsonb_build_object('parts',a->'parts'); end if;
 insert into app96_private.d2_history(owner_id,goal_id,rule_id,revision,stamp,point)
 values(u,gid,k,r->>'revision',sid,point) on conflict do nothing;
 select coalesce(jsonb_agg(h.point order by h.recorded_at),'[]') into series from (
   select * from app96_private.d2_history t where owner_id=u and goal_id=gid and rule_id=k
   and revision=r->>'revision' and t.point->>'score' is not null
   and t.point->'maximum'=a->'maximum' and t.point->'state'=a->'state'
   order by recorded_at desc limit 8) h;
 prior:=case when point->>'maximum' is not null then series->-2 else null end;
 if point->>'maximum' is null then series:='[]'; end if;
 result:=point||jsonb_build_object('revision',r->>'revision','series',series,
   'delta',(point->>'score')::numeric-(prior->>'score')::numeric,'refreshed',prev.stamp is not null and prev.stamp<>sid);
 update app96_private.d2_follow set stamp=sid,latest=result,pending=false where owner_id=u and goal_id=gid and rule_id=k;
 return result;
end $$;

create function app96_private.d2_progress(p jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
 u uuid:=auth.uid(); op text:=p->>'action'; gid uuid:=(p->>'goal_id')::uuid; rid text:=p->>'rule_id';
 rec record; r jsonb; aux jsonb; a jsonb; results jsonb:='[]'; goal public.admissions_goals;
begin
 if u is null or public.account_service_allowed() is not true or not exists(
   select from app96_private.qa q join auth.users x on x.id=q.owner_id where q.owner_id=u and x.deleted_at is null)
 then raise insufficient_privilege; end if;
 if octet_length(p::text)>8192 or p ?|array['values','scenario','target','owner_id'] then raise exception 'D2_REQUEST'; end if;
 if op='catalog' then return app96_private.d2_catalog(p); end if;
 if op in ('follow','forget') then
  select * into strict goal from public.admissions_goals where user_id=u and id=gid and not deleted for update;
  if op='forget' then
    delete from app96_private.d2_follow where owner_id=u and goal_id=gid and rule_id=rid;
    return '{}'::jsonb;
  end if;
  select rule into strict r from app96_private.d2_rules where id=rid and
    rule->>'university_id'=goal.university_id::text and (rule->>'year')::int=goal.year;
  if r->>'mode' in ('information','indicator') then raise exception 'D2_ONLY_LAB'; end if;
  if (p->>'revision') is distinct from (r->>'revision') or (p->>'goal_revision')::int is distinct from goal.revision
     or p->>'confirmed' is distinct from 'true' then raise exception 'D2_STALE'; end if;
  if goal.campus_id is not null and not exists(
    select from public.admission_campuses c where c.id=goal.campus_id and c.university_id=goal.university_id
      and c.name=any(string_to_array(r->>'campus','·')))
  then raise exception 'D2_CAMPUS'; end if;
  if r?'benchmarks' and goal.unit_id is not null and not exists(select from jsonb_array_elements(r->'benchmarks') b
    where b->>'unit_id'=goal.unit_id::text and (cardinality(goal.track_ids)=0 or (b->>'route_id')::uuid=any(goal.track_ids)))
  then raise exception 'D2_GOAL_SCOPE'; end if;
  aux:=coalesce(p->'inputs','{}');
  if jsonb_typeof(aux)<>'object' or (aux-array['semester','confirmed','absences','late','service'])<>'{}'
    or (r->>'school'='true' and (aux->>'confirmed' is distinct from '1'))
    or exists(select from jsonb_each(aux) t(k,v) where jsonb_typeof(v)<>'number'
      or not exists(select from jsonb_array_elements(r->'fields') f where f->>'key'=k
        and (v::text)::numeric between (f->>'min')::numeric and (f->>'max')::numeric and v::text ~ '^[0-9]+$'))
    or (r->>'school'<>'true' and aux<>'{}') then raise exception 'D2_ONLY_LAB'; end if;
  if exists(select from app96_private.d2_follow where owner_id=u and goal_id=gid and rule_id=rid and inputs<>aux) then
    delete from app96_private.d2_follow where owner_id=u and goal_id=gid and rule_id=rid;
  end if;
  insert into app96_private.d2_follow(owner_id,goal_id,rule_id,inputs) values(u,gid,rid,aux) on conflict do nothing;
 elsif op is distinct from 'recent' then raise exception 'D2_ACTION'; end if;
 for rec in select f.*,d.rule,d.lookup,g.year,g.university_id from app96_private.d2_follow f
  join public.admissions_goals g on g.user_id=u and g.id=f.goal_id and not g.deleted
  join app96_private.d2_rules d on d.id=f.rule_id and d.rule->>'university_id'=g.university_id::text and (d.rule->>'year')::int=g.year
  where f.owner_id=u and (gid is null or f.goal_id=gid) and (rid is null or f.rule_id=rid)
  order by f.goal_id,f.rule_id limit 40 loop
  begin
   a:=app96_private.d2_refresh(u,rec.goal_id,rec.rule,rec.lookup,rec.inputs);
  exception when others then a:=null;
  end;
  results:=results||jsonb_build_object('goal_id',rec.goal_id,'rule_id',rec.rule_id,
   'title',concat_ws(' · ',rec.rule->>'university',rec.year,rec.rule->>'track',rec.rule->>'scope'),
   'pending',a is null,'latest',a);
 end loop;
 return jsonb_build_object('items',results);
end $$;
create function public.admissions_progress(p_request jsonb) returns jsonb
language sql security invoker set search_path='' as $$select app96_private.d2_progress(p_request)$$;
create or replace function public.admissions_score(p_request jsonb) returns jsonb
language sql stable security invoker set search_path='' as $$select app96_private.d2_score(p_request)$$;
do $$declare fn regprocedure;
begin
 for fn in select oid::regprocedure from pg_proc where pronamespace='app96_private'::regnamespace
 and (left(proname,3)='d2_' or proname in ('x27','x28','special','special_minimum','x28_minimum','x27_minimum')) loop
  execute format('revoke all on function %s from public,anon,authenticated',fn);
 end loop;
end $$;
revoke all on function public.admissions_progress(jsonb),public.admissions_score(jsonb) from public,anon,authenticated;
grant execute on function app96_private.d2_score(jsonb),app96_private.d2_progress(jsonb),
 public.admissions_progress(jsonb),public.admissions_score(jsonb) to authenticated;
