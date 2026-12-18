-- GENERATED; CANDIDATE ONLY. No seed/backfill; interest gate defaults OFF.
begin;
-- Metadata only. Separate candidate; do not append to the LAB release bundle.
do $$begin
 if to_regprocedure('admissions_private.interest_calendar_enabled()') is not null then raise exception 'INTEREST_CALENDAR_ALREADY_INSTALLED';end if;
 if to_regclass('public.student_target_universities') is null then raise exception 'TARGET_DEPENDENCY_MISSING';end if;
 if not(select relrowsecurity from pg_class where oid='public.student_target_universities'::regclass) then raise exception 'TARGET_RLS_REQUIRED';end if;
 if md5(pg_get_functiondef('admissions_private.sync_owner(uuid)'::regprocedure))<>'4180f4e50cacf179e36466b08ddfa481' then raise exception 'CALENDAR_PREIMAGE_CHANGED: admissions_private.sync_owner(uuid)';end if;
 if md5(pg_get_functiondef('admissions_private.event_metadata(uuid,uuid)'::regprocedure))<>'10584e9eb972fac26aa3cf6c1e7e342a' then raise exception 'CALENDAR_PREIMAGE_CHANGED: admissions_private.event_metadata(uuid,uuid)';end if;
 if md5(pg_get_functiondef('public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)'::regprocedure))<>'140c93a464e4f50b059e6d15589aa981' then raise exception 'CALENDAR_PREIMAGE_CHANGED: public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)';end if;
end $$;

-- A private constant gate: only the database owner may replace its definition.
create function admissions_private.interest_calendar_enabled()returns boolean language sql stable security definer set search_path='' as $$select false$$;
create function admissions_private.interest_match(p_owner uuid,p_event uuid)returns boolean language plpgsql stable security definer set search_path='' as $$
declare found_match boolean;
begin
 if not admissions_private.interest_calendar_enabled() then return false;end if;
 -- Interest is not an application. An explicit year is mandatory. If the user
 -- specified a division, do not broaden it; unknown campus/track are shown as
 -- source scope, never asserted as the student's actual application context.
 select exists(select 1 from public.student_target_universities t join public.admission_schedule_events s on s.university_id=t.university_id and s.academic_year=t.admission_year
 where t.user_id=p_owner and s.id=p_event and t.status in ('interested','considering','planned')
 and (t.admission_type is null or t.admission_type='수시')
 and (nullif(btrim(t.intended_division),'') is null or exists(select 1 from unnest(s.division_names)d where admissions_private.normalized(d)=admissions_private.normalized(t.intended_division)))) into found_match;
 if found_match then return true;end if;
 -- Optional LAB goals supply an EXPLICIT catalog context even when the older
 -- target header has no year. No birth/grade/current-year inference is permitted.
 if to_regclass('public.internal_admissions_goals') is not null and to_regclass('public.internal_admissions_rule_catalog') is not null then
  execute $query$select exists(select 1 from public.internal_admissions_goals g join public.internal_admissions_rule_catalog c on c.id=g.catalog_id join public.student_target_universities t on t.id=g.target_university_id and t.user_id=g.user_id join public.admission_schedule_events s on s.university_id=c.university_id
   where g.user_id=$1 and not g.deleted and c.active and s.id=$2
   and c.metadata->>'admission_year'=s.academic_year::text
   and nullif(btrim(c.metadata->>'campus'),'') is not null
   and admissions_private.normalized(c.metadata->>'campus')=admissions_private.normalized(s.campus)
   and exists(select 1 from unnest(s.admission_names)n where admissions_private.normalized(n)=admissions_private.normalized(c.metadata->>'track'))
   and exists(select 1 from unnest(s.division_names)n where admissions_private.normalized(n)=admissions_private.normalized(c.metadata->>'unit')))$query$ into found_match using p_owner,p_event;
  return coalesce(found_match,false);
 end if;
 return false;
end $$;
create or replace function admissions_private.sync_owner(p_owner uuid) returns void
language plpgsql security definer set search_path='' as $$
declare e public.admission_schedule_events; p public.student_schedule_preferences; before_row jsonb;
 target uuid; eligible boolean; has_match boolean; today date=(clock_timestamp() at time zone 'Asia/Seoul')::date;
begin
 perform account_private.lock_subject(p_owner);
 if not account_private.allowed(p_owner) or not exists(select 1 from public.profiles where id=p_owner) then return;end if;
 -- Recompute only derived links; never rewrite application headers or their event history.
 delete from public.application_schedule_links l where l.owner_id=p_owner and not exists(
  select 1 from public.student_applications a join public.admission_schedule_events s
   on s.university_id=a.university_id and s.academic_year=a.admission_year
  where a.id=l.application_id and s.id=l.official_event_id and a.admission_type='수시'
   and exists(select 1 from unnest(s.admission_names) n where admissions_private.normalized(n)=admissions_private.normalized(a.admission_name))
   and exists(select 1 from unnest(s.division_names) n where admissions_private.normalized(n)=admissions_private.normalized(a.intended_division)));
 insert into public.application_schedule_links(owner_id,application_id,official_event_id,application_revision,schedule_revision,sync_status,match_basis)
 select a.user_id,a.id,s.id,a.revision,s.revision,
  case when s.verification_status='VERIFIED' and s.is_published then 'MATCHED' else 'PENDING' end,
  jsonb_build_object('version',1,'university_id',a.university_id,'academic_year',a.admission_year,'admission_name',a.admission_name,'intended_division',a.intended_division,'campus',s.campus)
 from public.student_applications a join public.admission_schedule_events s
  on s.university_id=a.university_id and s.academic_year=a.admission_year
 where a.user_id=p_owner and a.admission_type='수시'
  and exists(select 1 from unnest(s.admission_names) n where admissions_private.normalized(n)=admissions_private.normalized(a.admission_name))
  and exists(select 1 from unnest(s.division_names) n where admissions_private.normalized(n)=admissions_private.normalized(a.intended_division))
 on conflict(application_id,official_event_id) do update set
  application_revision=excluded.application_revision,schedule_revision=excluded.schedule_revision,
  sync_status=excluded.sync_status,match_basis=excluded.match_basis,updated_at=clock_timestamp()
 where (application_schedule_links.application_revision,application_schedule_links.schedule_revision,application_schedule_links.sync_status,application_schedule_links.match_basis)
  is distinct from (excluded.application_revision,excluded.schedule_revision,excluded.sync_status,excluded.match_basis);

 for e in select s.* from public.admission_schedule_events s where exists(
  select 1 from public.application_schedule_links l where l.owner_id=p_owner and l.official_event_id=s.id)
  or admissions_private.interest_match(p_owner,s.id)
  or exists(select 1 from public.student_schedule_preferences x where x.owner_id=p_owner and x.official_event_id=s.id) order by s.id loop
  select exists(select 1 from public.application_schedule_links l where l.owner_id=p_owner and l.official_event_id=e.id and l.sync_status='MATCHED') or admissions_private.interest_match(p_owner,e.id) into has_match;
  insert into public.student_schedule_preferences(owner_id,official_event_id,status,schedule_revision)
   values(p_owner,e.id,'CANCELLED',e.revision) on conflict do nothing;
  select * into p from public.student_schedule_preferences where owner_id=p_owner and official_event_id=e.id for update;
  before_row=to_jsonb(p);
  eligible=has_match and e.verification_status='VERIFIED' and e.is_published and e.event_date is not null
   and (e.event_date>=today or p.ever_activated);
  if p.status='DISMISSED' then
   -- Dismissal survives date/source changes and removing/re-adding applications.
   update public.student_schedule_preferences set schedule_revision=e.revision,revision=revision+1,updated_at=clock_timestamp()
    where owner_id=p_owner and official_event_id=e.id and schedule_revision<>e.revision;
  elsif eligible then
   if p.day_target_id is null then
    insert into public.day_targets(owner_id,title,event_date) values(p_owner,e.title,e.event_date) returning id into target;
    update public.student_schedule_preferences set day_target_id=target,status='ACTIVE',ever_activated=true,
     schedule_revision=e.revision,revision=revision+1,updated_at=clock_timestamp() where owner_id=p_owner and official_event_id=e.id;
   else
    update public.day_targets set title=e.title,event_date=e.event_date,updated_at=clock_timestamp()
     where id=p.day_target_id and owner_id=p_owner and (title,event_date) is distinct from (e.title,e.event_date);
    update public.student_schedule_preferences set status='ACTIVE',ever_activated=true,schedule_revision=e.revision,revision=revision+1,updated_at=clock_timestamp()
     where owner_id=p_owner and official_event_id=e.id and (status<>'ACTIVE' or schedule_revision<>e.revision);
   end if;
  else
   -- Unlink first so the old-client DELETE trigger does not record an internal removal as a user dismissal.
   update public.student_schedule_preferences set day_target_id=null,status='CANCELLED',schedule_revision=e.revision,revision=revision+1,updated_at=clock_timestamp()
    where owner_id=p_owner and official_event_id=e.id and (day_target_id is not null or status<>'CANCELLED' or schedule_revision<>e.revision);
   if p.day_target_id is not null then delete from public.day_targets where id=p.day_target_id and owner_id=p_owner;end if;
  end if;
  select * into p from public.student_schedule_preferences where owner_id=p_owner and official_event_id=e.id;
  if before_row is distinct from to_jsonb(p) then
   insert into public.student_schedule_actions(owner_id,official_event_id,action,before_state,after_state)
    values(p_owner,e.id,'SYNC',before_row,to_jsonb(p));
  end if;
 end loop;
end$$;
create or replace function admissions_private.event_metadata(p_owner uuid,p_event uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 select jsonb_build_object('official_event_id',e.id,'day_target_id',p.day_target_id,
 'title',e.title,'university_name',u.name,'academic_year',e.academic_year,'campus',e.campus,
 'event_type',e.event_type,'event_date',e.event_date,'event_time',e.event_time,
 'status',p.status,'source_url',e.source_url,'source_note',regexp_replace(e.source_note,'^\[import_key=[^]]+\] ',''),
 'revision',p.revision,'updated_at',p.updated_at,
 'association_kind',case when admissions_private.interest_match(p_owner,e.id) then case when exists(select 1 from public.application_schedule_links l where l.owner_id=p_owner and l.official_event_id=e.id) then 'both' else 'interest' end else case when exists(select 1 from public.application_schedule_links l where l.owner_id=p_owner and l.official_event_id=e.id) then 'application' else 'unlinked' end end,
 'admission_names',e.admission_names,'division_names',e.division_names,
 'can_restore',p.status='DISMISSED' and e.verification_status='VERIFIED' and e.is_published and (admissions_private.interest_match(p_owner,e.id) or exists(
  select 1 from public.application_schedule_links l where l.owner_id=p.owner_id and l.official_event_id=e.id and l.sync_status='MATCHED')),
 'unavailable_reason',case
  when not (admissions_private.interest_match(p_owner,e.id) or exists(select 1 from public.application_schedule_links l where l.owner_id=p.owner_id and l.official_event_id=e.id)) then 'ASSOCIATION_NOT_MATCHED'
  when e.verification_status<>'VERIFIED' then 'SOURCE_'||e.verification_status
  when not e.is_published then 'NOT_PUBLISHED'
  when p.status='CANCELLED' and not p.ever_activated and e.event_date<(clock_timestamp() at time zone 'Asia/Seoul')::date then 'PAST_EVENT'
  else null end)
 from public.student_schedule_preferences p join public.admission_schedule_events e on e.id=p.official_event_id
 join public.universities u on u.id=e.university_id
 where p.owner_id=p_owner and e.id=p_event
$$;
create or replace function public.admin_admission_schedule_save(p_id uuid,p_expected_revision integer,p_request_key uuid,p_schedule jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare e public.admission_schedule_events; old_event public.admission_schedule_events;
 prior public.admission_schedule_revisions; cmd jsonb; result jsonb; u uuid; v text; names text[]; divisions text[];
begin
 perform admissions_private.require_admin();
 if p_request_key is null or p_expected_revision is null or jsonb_typeof(p_schedule) is distinct from 'object' then raise invalid_parameter_value;end if;
 -- Serialize publishers first, then caller lifecycle, then target accounts. Student sync never locks catalog rows.
 perform pg_advisory_xact_lock(6192743107261120);
 perform account_private.lock_subject(auth.uid());
 if not account_private.allowed(auth.uid()) then raise insufficient_privilege;end if;
 cmd=jsonb_build_object('id',p_id,'revision',p_expected_revision,'schedule',p_schedule);
 select * into prior from public.admission_schedule_revisions where actor_id=auth.uid() and request_key=p_request_key;
 if found then
  if prior.command is distinct from cmd then raise sqlstate 'PT409' using message='REQUEST_KEY_REUSED';end if;
  return prior.snapshot;
 end if;
 if p_id is null then
  if p_expected_revision<>0 then raise sqlstate 'PT409' using message='SCHEDULE_CHANGED';end if;
 else
  -- Publisher advisory lock already serializes edits. FOR UPDATE here would conflict
  -- with sync's FK key-share lock while we wait for its owner lock (deadlock).
  select * into old_event from public.admission_schedule_events where id=p_id;
  if not found then raise sqlstate 'PT404' using message='SCHEDULE_NOT_FOUND';end if;
  if old_event.revision<>p_expected_revision then raise sqlstate 'PT409' using message='SCHEDULE_CHANGED';end if;
 end if;
 if jsonb_typeof(p_schedule->'admission_names') is distinct from 'array' or jsonb_typeof(p_schedule->'division_names') is distinct from 'array' then
  raise invalid_parameter_value using message='EXACT_SCOPE_REQUIRED';
 end if;
 if exists(select 1 from jsonb_array_elements(p_schedule->'admission_names') x where jsonb_typeof(x)<>'string')
  or exists(select 1 from jsonb_array_elements(p_schedule->'division_names') x where jsonb_typeof(x)<>'string') then raise invalid_parameter_value;end if;
 select array_agg(distinct btrim(x)) into names from jsonb_array_elements_text(p_schedule->'admission_names') x;
 select array_agg(distinct btrim(x)) into divisions from jsonb_array_elements_text(p_schedule->'division_names') x;
 foreach v in array coalesce(names,'{}'::text[])||coalesce(divisions,'{}'::text[]) loop
  if char_length(v) not between 1 and 120 or v in ('*','전체','ALL') then raise invalid_parameter_value using message='EXACT_SCOPE_REQUIRED';end if;
 end loop;
 e.id=coalesce(p_id,gen_random_uuid());e.university_id=(p_schedule->>'university_id')::uuid;e.academic_year=(p_schedule->>'academic_year')::smallint;
 e.campus=btrim(p_schedule->>'campus');e.title=btrim(p_schedule->>'title');e.event_type=p_schedule->>'event_type';
 e.event_date=nullif(p_schedule->>'event_date','')::date;e.event_time=nullif(p_schedule->>'event_time','')::time;
 e.admission_names=names;e.division_names=divisions;e.source_url=nullif(btrim(p_schedule->>'source_url'),'');
 e.source_sha256=nullif(lower(btrim(p_schedule->>'source_sha256')),'');e.source_page=nullif(p_schedule->>'source_page','')::integer;
 e.source_note=coalesce(btrim(p_schedule->>'source_note'),'');e.verification_status=p_schedule->>'verification_status';
 e.is_published=coalesce((p_schedule->>'is_published')::boolean,false);e.revision=p_expected_revision+1;
 if p_id is not null and (old_event.university_id,old_event.academic_year,old_event.campus,old_event.event_type)
  is distinct from (e.university_id,e.academic_year,e.campus,e.event_type) then raise sqlstate 'PT409' using message='EVENT_IDENTITY_IMMUTABLE';end if;
 if not exists(select 1 from public.universities where id=e.university_id and is_active) then raise invalid_parameter_value using message='UNIVERSITY_NOT_FOUND';end if;
 if e.verification_status='VERIFIED' and (e.event_date is null or e.source_url is null or char_length(e.source_note)<5) then
  raise invalid_parameter_value using message='OFFICIAL_SOURCE_REQUIRED';end if;
 if e.is_published and exists(select 1 from public.admission_schedule_events s
  where s.id<>e.id and s.university_id=e.university_id and s.academic_year=e.academic_year
   and (s.is_published or exists(select 1 from public.student_schedule_preferences p where p.official_event_id=s.id and p.ever_activated))
   and s.campus<>e.campus
   and exists(select 1 from unnest(s.admission_names) a cross join unnest(e.admission_names) b where admissions_private.normalized(a)=admissions_private.normalized(b))
   and exists(select 1 from unnest(s.division_names) a cross join unnest(e.division_names) b where admissions_private.normalized(a)=admissions_private.normalized(b))) then
  raise sqlstate 'PT409' using message='AMBIGUOUS_CAMPUS_SCOPE';
 end if;
 -- Never bypass a dismissal by unpublishing A and publishing equivalent event B.
 -- Reuse the original identity even if it is now cancelled or a draft.
 if e.is_published and exists(select 1 from public.admission_schedule_events s
  where s.id<>e.id and s.university_id=e.university_id and s.academic_year=e.academic_year
   and s.campus=e.campus and s.event_type=e.event_type and (e.event_type<>'OTHER' or s.title=e.title)
   and exists(select 1 from unnest(s.admission_names) a cross join unnest(e.admission_names) b where admissions_private.normalized(a)=admissions_private.normalized(b))
   and exists(select 1 from unnest(s.division_names) a cross join unnest(e.division_names) b where admissions_private.normalized(a)=admissions_private.normalized(b))) then
  raise sqlstate 'PT409' using message='DUPLICATE_EVENT_SCOPE_USE_EXISTING';
 end if;
 if p_id is null then
  insert into public.admission_schedule_events(id,university_id,academic_year,campus,title,event_type,event_date,event_time,admission_names,division_names,source_url,source_sha256,source_page,source_note,verification_status,is_published)
  values(e.id,e.university_id,e.academic_year,e.campus,e.title,e.event_type,e.event_date,e.event_time,e.admission_names,e.division_names,e.source_url,e.source_sha256,e.source_page,e.source_note,e.verification_status,e.is_published) returning * into e;
 else
  update public.admission_schedule_events set title=e.title,event_date=e.event_date,event_time=e.event_time,
   admission_names=e.admission_names,division_names=e.division_names,source_url=e.source_url,source_sha256=e.source_sha256,
   source_page=e.source_page,source_note=e.source_note,verification_status=e.verification_status,is_published=e.is_published,revision=e.revision,updated_at=clock_timestamp()
   where id=p_id returning * into e;
 end if;
 result=to_jsonb(e)||jsonb_build_object('university_name',(select name from public.universities where id=e.university_id));
 insert into public.admission_schedule_revisions(event_id,revision,snapshot,actor_id,request_key,command)
  values(e.id,e.revision,result,auth.uid(),p_request_key,cmd);
 -- Catalog publication is atomic with small owner-specific projections; no external queue required.
 for u in select user_id from public.student_applications where university_id=e.university_id and admission_year=e.academic_year
  union select owner_id from public.student_schedule_preferences where official_event_id=e.id
  union select user_id from public.student_target_universities where admissions_private.interest_calendar_enabled() and university_id=e.university_id order by 1 loop
  perform admissions_private.sync_owner(u);
 end loop;
 return result;
end$$;

create function admissions_private.interest_changed()returns trigger language plpgsql security definer set search_path='' as $$
declare u uuid;
begin
 if admissions_private.interest_calendar_enabled() then
  -- No late catalog lock after existing owner locks: avoids reversal with account
  -- erasure/goal transactions. Screen-entry sync repairs concurrent uncommitted
  -- publication; unlike existing application publication this path is eventual.
  for u in select distinct v from unnest(array[case when tg_op<>'INSERT' then old.user_id end,case when tg_op<>'DELETE' then new.user_id end])v where v is not null order by v loop
   perform admissions_private.sync_owner(u);
  end loop;
 end if;
 return null;
end $$;
create trigger admission_interest_calendar_sync after insert or update or delete on public.student_target_universities for each row execute function admissions_private.interest_changed();
-- Run the optional connector again AFTER a separately approved LAB installation.
do $$begin
 if to_regclass('public.internal_admissions_goals') is not null then
  execute 'create trigger admission_goal_calendar_sync after insert or update or delete on public.internal_admissions_goals for each row execute function admissions_private.interest_changed()';
 end if;
end $$;
revoke all on function admissions_private.interest_calendar_enabled(),admissions_private.interest_match(uuid,uuid),admissions_private.interest_changed() from public,anon,authenticated,service_role;

commit;
