-- KST civil dates. event_date/event_time remain the deadline for older clients.
alter table public.admission_schedule_events
 drop constraint admission_schedule_events_event_type_check,
 add constraint admission_schedule_events_event_type_check check (event_type in
 ('ESSAY','INTERVIEW','PRACTICAL','STAGE_RESULT','INITIAL_RESULT','REGISTRATION_DEADLINE','OTHER',
  'APPLICATION_PERIOD','DOCUMENT_SUBMISSION','ADDITIONAL_RESULT')),
 add column start_date date, add column start_time time, add column stage int,
 add constraint admissions_period check (
 (start_time is null or start_date is not null) and
 (start_date is null or (event_date is not null and start_date<=event_date and
   (start_date<>event_date or start_time is null or event_time is null or start_time<=event_time))) and
 (stage is null or (event_type='STAGE_RESULT' and stage between 1 and 99)));

-- Preserve the live admin RPC's owner, ACL, request ledger and publisher lock.
-- Fail closed on any upstream change. Save only function source for transactional rollback.
create table admissions_private.track_c_admin_backup(body text not null,installed_digest text);
revoke all on admissions_private.track_c_admin_backup from public,anon,authenticated;
do $patch$
declare sig regprocedure:='public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)'::regprocedure;
 body text; def text;
begin
 select prosrc,pg_get_functiondef(oid) into body,def from pg_proc where oid=sig;
 if md5(body)<>'98a81866ea0e9e3ebef2e45de4e6644b' then raise exception 'ADMIN_PREIMAGE_CHANGED'; end if;
 insert into admissions_private.track_c_admin_backup(body) values(def);
 def:=replace(def,'e.admission_names=names;', $fields$
 e.start_date=case when p_schedule?'start_date' then nullif(p_schedule->>'start_date','')::date else old_event.start_date end;
 e.start_time=case when p_schedule?'start_time' then nullif(p_schedule->>'start_time','')::time else old_event.start_time end;
 e.stage=case when p_schedule?'stage' then nullif(p_schedule->>'stage','')::int else old_event.stage end;
 e.admission_names=names;$fields$);
 def:=replace(def,'and s.event_type=e.event_type and','and s.event_type=e.event_type and coalesce(s.stage,1)=coalesce(e.stage,1) and');
 def:=replace(def,'event_time,admission_names,','event_time,start_date,start_time,stage,admission_names,');
 def:=replace(def,'e.event_time,e.admission_names,','e.event_time,e.start_date,e.start_time,e.stage,e.admission_names,');
 def:=replace(def,'set title=e.title,','set start_date=e.start_date,start_time=e.start_time,stage=e.stage,title=e.title,');
 if position('e.start_date=case' in def)=0 or position('event_time,start_date,start_time,stage' in def)=0
 or position('e.event_time,e.start_date,e.start_time,e.stage' in def)=0 or position('set start_date=e.start_date' in def)=0
 or position('coalesce(s.stage,1)' in def)=0 then raise exception 'ADMIN_PATCH_FAILED'; end if;
 execute def;
 update admissions_private.track_c_admin_backup set installed_digest=(select md5(prosrc) from pg_proc where oid=sig);
end $patch$;
create function public.admissions_calendar(p_year int) returns jsonb
language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(to_jsonb(r) order by event_date,event_time,id),'[]'::jsonb)
 from (
  -- KCUE revised 2028 basic rules p.51. Not a school's actual deadline.
  select md5('kcue-2028-'||d.title)::uuid id,null::uuid university_id,'대교협 공통 기준' name,
    null::text campus,d.title,d.event_type,d.deadline::date event_date,d.until_time::time event_time,
    d.start_day::date start_date,null::time start_time,null::integer stage,
    'https://www.kcue.or.kr/_upload/news/2026/10/20/application_ab1942705812e69b5fd5bd8277987ab3.pdf' source_url,
    51 source_page,1 revision,'{}'::text[] admission_names,'{}'::text[] division_names,'common' scope,
    'a8959bc27b4c1bebbd83d370d3024124a86c8882760255e9dc37d7e777b24b41' source_sha256
  from (values
   ('수시 원서접수 가능 기간 중 대학별 3일 이상','APPLICATION_PERIOD','2027-09-20','2027-09-23',null),
   ('수시 합격자 발표 기한','INITIAL_RESULT',null,'2027-12-21',null),
   ('수시 합격자 등록','REGISTRATION_DEADLINE','2027-12-22','2027-12-24',null),
   ('수시 미등록 충원 합격 통보','ADDITIONAL_RESULT','2027-12-26','2027-12-30','18:00'),
   ('수시 충원 등록 기한','REGISTRATION_DEADLINE',null,'2027-12-31','18:00'),
   ('정시 원서접수 가능 기간 중 대학별 3일 이상','APPLICATION_PERIOD','2028-01-03','2028-01-06',null),
   ('정시 합격자 발표 기한','INITIAL_RESULT',null,'2028-02-10',null),
   ('정시 합격자 등록','REGISTRATION_DEADLINE','2028-02-11','2028-02-14',null),
   ('정시 미등록 충원 합격 통보','ADDITIONAL_RESULT','2028-02-15','2028-02-20','18:00'),
   ('정시 충원 등록 기한','REGISTRATION_DEADLINE',null,'2028-02-21','18:00')
  ) d(title,event_type,start_day,deadline,until_time)
  where p_year=2028
  union all
  select e.id,e.university_id,u.name,e.campus,e.title,e.event_type,e.event_date,e.event_time,
   e.start_date,e.start_time,e.stage,e.source_url,e.source_page,e.revision,e.admission_names,e.division_names,'university',e.source_sha256
  from public.admission_schedule_events e join public.universities u on u.id=e.university_id and u.is_active
  where e.academic_year=p_year and e.verification_status='VERIFIED' and e.is_published
   and e.event_date is not null and e.source_url ~ '^https?://'
 ) r
$$;
revoke all on function public.admissions_calendar(int) from public;
grant execute on function public.admissions_calendar(int) to anon,authenticated;
