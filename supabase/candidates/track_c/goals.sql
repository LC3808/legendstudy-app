-- G-1b. Stable client IDs, owner-scoped tombstones and optimistic revisions.
-- No updates to interests, grade goals, applications, preferences or home revisions.
create table public.admissions_goals (
 user_id uuid not null references auth.users(id) on delete cascade,
 id uuid not null, revision int not null check (revision>0),
 university_id uuid not null references public.universities(id),
 year int not null check (year between 1900 and 2200),
 campus_id uuid, unit_id uuid references public.admission_units(id),
 manual_unit text check (length(manual_unit) between 1 and 120),
 track_ids uuid[] not null check (cardinality(track_ids)<=5),
 updated_at timestamptz not null default clock_timestamp(), deleted boolean not null default false,
 primary key(user_id,id),
 foreign key(university_id,campus_id) references public.admission_campuses(university_id,id),
 check (unit_id is null or manual_unit is null),
 check (unit_id is not null or cardinality(track_ids)=0)
);
create unique index admissions_goal_identity on public.admissions_goals
 (user_id,university_id,year,campus_id,unit_id,lower(manual_unit)) nulls not distinct where not deleted;
alter table public.admissions_goals enable row level security;
revoke all on public.admissions_goals from public,anon,authenticated;
-- No direct client grants; private RPCs always bind owner from auth.uid().
create policy owner_read on public.admissions_goals for select to authenticated
 using (auth.uid()=user_id and public.account_service_allowed() and not deleted);

create function public.admissions_goal_save(p_id uuid,p_expected int,p_university_id uuid,
 p_year int,p_campus_id uuid,p_unit_id uuid,p_manual_unit text,p_track_ids uuid[])
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 owner_id uuid:=auth.uid(); old public.admissions_goals;
 label text:=nullif(btrim(regexp_replace(p_manual_unit,'[[:space:]]+',' ','g')),'');
 ids uuid[]; next_revision int; unis int; units int;
begin
 if owner_id is null then raise insufficient_privilege; end if;
 perform account_private.lock_subject(owner_id);
 if not public.account_service_allowed() then raise insufficient_privilege; end if;
 if p_id is null or p_expected is null or p_expected<0 or p_year is null or p_year not between 1900 and 2200
    or length(label)>120 or (label is not null and p_unit_id is not null)
    or cardinality(p_track_ids)>5 or p_track_ids is null then raise exception 'INVALID_SCOPE'; end if;
 select coalesce(array_agg(distinct x order by x),'{}') into ids from unnest(p_track_ids) x;
 select * into old from public.admissions_goals where user_id=owner_id and id=p_id for update;
 if old.deleted then raise exception 'REVISION_CONFLICT'; end if;
 if old.revision=p_expected+1 and
    (old.university_id,old.year,old.campus_id,old.unit_id,old.manual_unit,old.track_ids)
    is not distinct from (p_university_id,p_year,p_campus_id,p_unit_id,label,ids)
 then return jsonb_build_object('id',p_id,'revision',old.revision); end if;
 if coalesce(old.revision,0)<>p_expected then raise exception 'REVISION_CONFLICT'; end if;
 if not exists(select from public.universities where id=p_university_id and is_active)
 or (p_campus_id is not null and not exists(select from public.admission_campuses where id=p_campus_id and university_id=p_university_id))
 or (p_unit_id is not null and not exists(select from public.admission_units where id=p_unit_id and university_id=p_university_id
     and campus_id is not distinct from p_campus_id and year=p_year and is_active))
 or cardinality(p_track_ids)<>(select count(*) from public.admission_tracks where unit_id=p_unit_id and id=any(ids) and is_active)
 then raise exception 'INVALID_SCOPE'; end if;
 select count(distinct university_id),count(*) filter(where unit_id is not null or manual_unit is not null) into unis,units from public.admissions_goals
 where user_id=owner_id and id<>p_id and not deleted;
 if (units>=40 and (p_unit_id is not null or label is not null)) or (unis>=20 and not exists(select from public.admissions_goals where user_id=owner_id and not deleted
   and university_id=p_university_id and id<>p_id)) then raise exception 'GOAL_LIMIT'; end if;
 next_revision:=p_expected+1;
 if p_expected=0 then
  insert into public.admissions_goals(user_id,id,revision,university_id,year,campus_id,unit_id,manual_unit,track_ids)
  values(owner_id,p_id,next_revision,p_university_id,p_year,p_campus_id,p_unit_id,label,ids);
 else
  update public.admissions_goals set revision=next_revision,university_id=p_university_id,year=p_year,
   campus_id=p_campus_id,unit_id=p_unit_id,manual_unit=label,track_ids=ids,updated_at=clock_timestamp()
   where user_id=owner_id and id=p_id and revision=p_expected and not deleted;
  if not found then raise exception 'REVISION_CONFLICT'; end if;
 end if;
 return jsonb_build_object('id',p_id,'revision',next_revision);
exception when unique_violation then raise exception 'GOAL_DUPLICATE';
end$$;

create function public.admissions_goal_delete(p_id uuid,p_expected int)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();
begin
 if u is null then raise insufficient_privilege; end if;
 perform account_private.lock_subject(u);
 if not public.account_service_allowed() then raise insufficient_privilege; end if;
 update public.admissions_goals set deleted=true,manual_unit=null,track_ids='{}',revision=revision+1,updated_at=clock_timestamp()
 where user_id=u and id=p_id and revision=p_expected and not deleted;
 if not found and not exists(select from public.admissions_goals where user_id=u and id=p_id and revision=p_expected+1 and deleted)
 then raise exception 'REVISION_CONFLICT'; end if;
 return jsonb_build_object('id',p_id);
end$$;

-- Existing clients insert interests directly. Cover them as well as goal_save's legacy interest path.
create function admissions_private.enforce_interest_limit() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if new.status='interested' then
  perform account_private.lock_subject(new.user_id);
  if (select count(distinct university_id) from public.student_target_universities
      where user_id=new.user_id and status='interested')>5 then raise exception 'INTEREST_LIMIT'; end if;
 end if;
 return null;
end$$;
create trigger admissions_interest_limit after insert or update of university_id,status,user_id
 on public.student_target_universities for each row execute function admissions_private.enforce_interest_limit();

create function public.admissions_my_overview() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u uuid:=auth.uid();
begin
 if u is null or not public.account_service_allowed() then raise insufficient_privilege; end if;
 return (
 with goals as (
  select g.*,uni.name,c.name campus,coalesce(c.region,m.region,i.region) region,
   coalesce(m.campus_state,case when c.id is null then 'unspecified' else 'verified' end) campus_state,
   m.name unit,
   array(select t.name from public.admission_tracks t where t.id=any(g.track_ids) order by t.id) tracks,
   array(select t.phase from public.admission_tracks t where t.id=any(g.track_ids) order by t.id) track_phases,
   (select min(e.event_date) from public.admission_schedule_events e
    where e.university_id=g.university_id and e.academic_year=g.year and e.is_published and e.verification_status='VERIFIED'
     and e.event_date>=(now() at time zone 'Asia/Seoul')::date
     and (e.campus='' or e.campus=c.name) and (coalesce(cardinality(e.division_names),0)=0 or m.name=any(e.division_names))
     and (coalesce(cardinality(e.admission_names),0)=0 or exists(select from public.admission_tracks t where t.id=any(g.track_ids) and t.name=any(e.admission_names)))
     and not exists(select from public.student_schedule_preferences p where p.owner_id=u and p.official_event_id=e.id and p.status='DISMISSED')) next_date
  from public.admissions_goals g join public.universities uni on uni.id=g.university_id
   left join public.admission_university_info i on i.university_id=uni.id
   left join public.admission_campuses c on c.id=g.campus_id
   left join public.admission_units m on m.id=g.unit_id
  where g.user_id=u and not g.deleted
 ), changes as (
  select distinct g.university_id,g.name,t.name||' · '||t.kind title,t.url,t.checked_on
  from goals g join public.admission_tracks t on t.unit_id=g.unit_id
  where t.revision>1 and t.is_active and t.verification_status='VERIFIED'
  order by t.checked_on desc limit 10
 )
 select jsonb_build_object(
 'goals',coalesce((select jsonb_agg(to_jsonb(g)-'user_id'-'deleted' order by next_date nulls last,updated_at desc,id) from goals g),'[]'),
 'interests',coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'university_id',s.university_id,'name',v.name,'intended_division',s.intended_division) order by v.name)
  from public.student_target_universities s join public.universities v on v.id=s.university_id where s.user_id=u and s.status='interested'),'[]'),
 'internal',coalesce((select jsonb_agg(jsonb_build_object('id',g.id,'university_id',c.university_id,'name',v.name,'catalog',c.metadata))
  from public.internal_admissions_goals g join public.internal_admissions_rule_catalog c on c.id=g.catalog_id
  join public.universities v on v.id=c.university_id where g.user_id=u and not g.deleted and g.target_university_id is not null),'[]'),
 'applications',coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'university_id',a.university_id,'name',a.university_name_snapshot,
  'admission_year',a.admission_year,'intended_division',a.intended_division,'admission_type',a.admission_type,'admission_name',a.admission_name)
  order by a.admission_year desc,a.id) from public.student_applications a where a.user_id=u),'[]'),
 'changes',coalesce((select jsonb_agg(to_jsonb(ch)) from changes ch),'[]')));
end$$;
revoke all on function public.admissions_goal_save(uuid,int,uuid,int,uuid,uuid,text,uuid[]),
 public.admissions_goal_delete(uuid,int),public.admissions_my_overview() from public,anon;
grant execute on function public.admissions_goal_save(uuid,int,uuid,int,uuid,uuid,text,uuid[]),
 public.admissions_goal_delete(uuid,int),public.admissions_my_overview() to authenticated;

-- Erase in the existing PERSONAL transaction before storage cleanup, even without a profile.
create function admissions_private.erase_track_c_goals() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 delete from public.admissions_goals where user_id=old.subject_id;
 return null;
end$$;
create trigger admissions_personal_erasure after update of phase on public.account_deletion_requests
 for each row when (old.phase='PERSONAL' and new.phase='STORAGE')
 execute function admissions_private.erase_track_c_goals();
