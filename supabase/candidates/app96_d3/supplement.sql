-- One opt-in supplement per goal and rule, bound to the latest LAB sitting.
-- A changed source invalidates the supplement. No inferred grade or simulated input.
create table app96_private.d3_extra(
 owner_id uuid,goal_id uuid,rule_id text,revision text not null,
 exam_id uuid not null,origin text not null,token text not null,marks jsonb not null,
 version bigint not null default 1,
 primary key(owner_id,goal_id,rule_id),
 foreign key(owner_id,goal_id,rule_id) references app96_private.d2_follow on delete cascade);
alter table app96_private.d3_extra enable row level security;
revoke all on app96_private.d3_extra from public,anon,authenticated;

create function app96_private.d3_exam(u uuid) returns jsonb language sql stable set search_path='' as $$
 with records as (
  select exam_id e,submitted_at t,subject_label s,'직접 기록' kind,id::text i,revision::text rev,student_grade g
   from public.manual_mock_scores where user_id=u
  union all
  select exam_id,submitted_at,subject_label,'자동채점',attempt_id::text,'',actual_grade
   from public.mock_exam_result_snapshots where user_id=u
 ), latest as (
  select e,kind from records where s in ('국어','수학','영어','한국사') order by t desc,e::text,kind limit 1
 )
 select jsonb_build_object('id',e,'origin',kind,'token',md5(jsonb_agg(jsonb_build_array(i,rev,s,g,t at time zone 'UTC') order by i)::text))
 from records join latest using(e,kind) group by e,kind
$$;

create function app96_private.d3_forget() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 delete from app96_private.d3_extra where owner_id=old.user_id and exam_id=old.exam_id
 and origin=case tg_table_name when 'manual_mock_scores' then '직접 기록' else '자동채점' end;
 return null;
end $$;
create trigger d3_manual after delete or update on public.manual_mock_scores
 for each row execute function app96_private.d3_forget();
create trigger d3_auto after delete or update on public.mock_exam_result_snapshots
 for each row execute function app96_private.d3_forget();

create function app96_private.d3_save(u uuid,gid uuid,r jsonb,p jsonb) returns void
language plpgsql set search_path='' as $$
declare exam jsonb:=app96_private.d3_exam(u); marks jsonb:=p->'marks'; rid text:=r->>'id';
begin
 if p->'verified' is distinct from 'true'::jsonb or exam is null or p->'sitting' is distinct from exam
 or r->>'phase'<>'정시' or r->>'school'='true'
 or jsonb_typeof(marks) is distinct from 'object' or marks='{}'
 or marks-array['ko','math','inq1','inq2','ko_max','math_max','inq1_max','inq2_max','math_kind','inq1_kind','inq2_kind','type1','type2']<>'{}'
 or exists(select from jsonb_each(marks) t(k,v) where jsonb_typeof(v)<>'number'
   or not exists(select from jsonb_array_elements(r->'fields') f where f->>'key'=k
     and (v::text)::numeric between (f->>'min')::numeric and (f->>'max')::numeric
     and mod((v::text)::numeric-(f->>'min')::numeric,coalesce((f->>'step')::numeric,1))=0))
 then raise exception 'D3_INVALID_OR_STALE'; end if;
 insert into app96_private.d3_extra as x(owner_id,goal_id,rule_id,revision,exam_id,origin,token,marks)
 values(u,gid,rid,r->>'revision',(exam->>'id')::uuid,exam->>'origin',exam->>'token',marks)
 on conflict(owner_id,goal_id,rule_id) do update set revision=excluded.revision,
 exam_id=excluded.exam_id,origin=excluded.origin,token=excluded.token,marks=excluded.marks,version=x.version+1
 where (x.token,x.marks,x.revision) is distinct from (excluded.token,excluded.marks,excluded.revision);
 if found then
  update app96_private.d2_follow set pending=true,latest=null where owner_id=u and goal_id=gid and rule_id=rid;
 end if;
end $$;
