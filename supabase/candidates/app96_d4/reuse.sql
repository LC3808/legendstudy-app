-- Consent attaches to an existing owned supplement. Source erasure, unlink
-- and withdrawal retain the existing parent lifecycle. Never share university
-- conversion values, subject options, optional best-of scores or simulations.
create table app96_private.d4_consent(
 owner_id uuid,goal_id uuid,rule_id text,
 primary key(owner_id,goal_id,rule_id),
 foreign key(owner_id,goal_id,rule_id) references app96_private.d3_extra on delete cascade);
alter table app96_private.d4_consent enable row level security;
revoke all on app96_private.d4_consent from public,anon,authenticated;

create function app96_private.d4_common(src jsonb,dst jsonb,marks jsonb)
returns jsonb language sql immutable set search_path='' as $$
 select coalesce(jsonb_object_agg(k,v),'{}') from jsonb_each(marks) e(k,v)
 join jsonb_array_elements(src->'fields') s on s->>'key'=k
 join jsonb_array_elements(dst->'fields') d on d->>'key'=k
 where src->>'year'=dst->>'year' and src->>'phase'='정시' and dst->>'phase'='정시'
  and k in ('ko','math','inq1','inq2')
  and s=d and not s?'options' and s->>'label' ~ '^(국어|수학|탐구 [12]|통합사회|통합과학) (표준점수|백분위)$'
$$;

create function app96_private.d4_reuse(u uuid,r jsonb,exam jsonb)
returns jsonb language sql stable set search_path='' as $$
 with candidates as (
  select k,v from app96_private.d4_consent c
  join app96_private.d3_extra x using(owner_id,goal_id,rule_id)
  join app96_private.d4_rules a on a.id=x.rule_id and a.rule->>'revision'=x.revision
  cross join lateral jsonb_each(app96_private.d4_common(a.rule,r,x.marks)) v1(k,v)
  where c.owner_id=u and x.token=exam->>'token' and x.exam_id::text=exam->>'id' and x.origin=exam->>'origin'
 ), agreed as (select k,min(v::text)::jsonb v from candidates group by k having count(distinct v)=1)
 select coalesce(jsonb_object_agg(k,v),'{}') from agreed
$$;

create function app96_private.d4_save(u uuid,gid uuid,r jsonb,p jsonb) returns void
language plpgsql set search_path='' as $$
declare current_exam jsonb; share boolean:=p->'share'='true'::jsonb; rid text:=r->>'id';
begin
 -- Serialize simultaneous corrections from two clients for this owner.
 perform 1 from app96_private.qa where owner_id=u for update;
 current_exam:=app96_private.d3_exam(u);
 if share and (app96_private.d4_reuse(u,r,current_exam) is distinct from p->'prior'
   or app96_private.d4_common(r,r,p->'marks')='{}') then raise exception 'D4_RELOAD'; end if;
 perform app96_private.d3_save(u,gid,r,p);
 if share then
  insert into app96_private.d4_consent values(u,gid,rid) on conflict do nothing;
  with candidates as (
   select c.goal_id,c.rule_id,app96_private.d4_common(r,a.rule,p->'marks') m
   from app96_private.d4_consent c join app96_private.d4_rules a on a.id=c.rule_id where c.owner_id=u
  ), changed as (
   update app96_private.d3_extra x set marks=x.marks||c.m,version=x.version+1
   from candidates c,app96_private.d4_rules a
   where x.owner_id=u and (x.goal_id,x.rule_id)=(c.goal_id,c.rule_id)
     and a.id=c.rule_id and x.revision=a.rule->>'revision'
     and x.exam_id::text=current_exam->>'id' and x.origin=current_exam->>'origin' and x.token=current_exam->>'token'
     and x.marks is distinct from x.marks||c.m
   returning x.goal_id,x.rule_id
  )
  update app96_private.d2_follow f set pending=true,latest=null from changed c
   where f.owner_id=u and (f.goal_id,f.rule_id)=(c.goal_id,c.rule_id);
 else
  delete from app96_private.d4_consent where owner_id=u and goal_id=gid and rule_id=rid;
 end if;
end $$;
