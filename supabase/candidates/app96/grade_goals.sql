-- Install after goals.sql. This decision history is separate from real grades,
-- temporary scenarios and historical university admission goals.
begin;
create table app96_private.grade_goal (
 owner_id uuid not null references auth.users(id) on delete cascade,
 scale integer not null check(scale in (5,9)),
 academic_year integer not null check(academic_year between 2018 and 2100),
 semester integer not null check(semester in (1,2)),
 subject_group text not null check(length(subject_group)<=100),
 revision integer not null check(revision>0),
 target_hundredths integer check(target_hundredths between 100 and scale*100),
 deleted boolean not null,
 recorded_at timestamptz not null default clock_timestamp(),
 check(deleted=(target_hundredths is null)),
 primary key(owner_id,scale,academic_year,semester,subject_group,revision)
);
alter table app96_private.grade_goal enable row level security;
revoke all on app96_private.grade_goal from public,anon,authenticated;

-- Empty subject denotes the whole selected semester. Null target with a
-- revision is only a deletion when the caller explicitly requests one.
create function app96_private.grade_target(
 p_owner uuid,p_scale integer,p_year integer,p_semester integer,p_subject text,
 p_expected integer,p_target integer,p_delete boolean
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 u uuid:=auth.uid();
 g app96_private.grade_goal%rowtype;
begin
 if u is null or p_owner is distinct from u or public.account_service_allowed() is not true then
  raise insufficient_privilege;
 end if;
 perform 1 from app96_private.qa where owner_id=u for update;
 if not found then raise insufficient_privilege; end if;
 if p_scale is null or p_scale not in (5,9) or p_semester is null or p_semester not in (1,2)
    or p_year is null or p_year not between 2018 and 2100 or p_subject is null
    or p_subject<>btrim(p_subject) or length(p_subject)>100 or p_subject ~ '[[:cntrl:]]'
    or p_delete is null then raise invalid_parameter_value; end if;
 select * into g from app96_private.grade_goal
 where owner_id=u and scale=p_scale and academic_year=p_year
   and semester=p_semester and subject_group=p_subject order by revision desc limit 1;
 if p_expected is null and p_target is null and not p_delete then
  if not found then return jsonb_build_object('revision',0); end if;
  return to_jsonb(g)-'owner_id';
 end if;
 if p_expected is null or p_delete<>(p_target is null) or p_target not between 100 and p_scale*100 then
  raise invalid_parameter_value;
 end if;
 if p_expected<>coalesce(g.revision,0) then
  raise exception 'GRADE_GOAL_REVISION_CONFLICT' using errcode='40001';
 end if;
 if p_delete and coalesce(g.deleted,true) then raise invalid_parameter_value; end if;
 insert into app96_private.grade_goal(owner_id,scale,academic_year,semester,subject_group,revision,target_hundredths,deleted)
 values(u,p_scale,p_year,p_semester,p_subject,p_expected+1,p_target,p_delete) returning * into g;
 return to_jsonb(g)-'owner_id';
end$$;
revoke all on function app96_private.grade_target(uuid,integer,integer,integer,text,integer,integer,boolean) from public,anon,authenticated;
grant execute on function app96_private.grade_target(uuid,integer,integer,integer,text,integer,integer,boolean) to authenticated;
create function public.app96_grade_goal(
 p_owner uuid,p_scale integer,p_year integer,p_semester integer,p_subject text,
 p_expected integer default null,p_target integer default null,p_delete boolean default false
) returns jsonb language sql security invoker set search_path='' as $$
 select app96_private.grade_target(p_owner,p_scale,p_year,p_semester,p_subject,p_expected,p_target,p_delete);
$$;
revoke all on function public.app96_grade_goal(uuid,integer,integer,integer,text,integer,integer,boolean) from public,anon,authenticated;
grant execute on function public.app96_grade_goal(uuid,integer,integer,integer,text,integer,integer,boolean) to authenticated;

create or replace function app96_private.erase() returns trigger language plpgsql security definer set search_path='' as $$
begin
 delete from app96_private.qa where owner_id=old.subject_id;
 delete from app96_private.study_goal where owner_id=old.subject_id;
 delete from app96_private.grade_goal where owner_id=old.subject_id;
 return null;
end$$;
revoke all on function app96_private.erase() from public,anon,authenticated;
commit;
