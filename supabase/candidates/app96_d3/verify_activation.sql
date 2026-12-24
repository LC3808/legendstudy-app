-- Read-only. Never included in APP96/D3. Use before and after the separately
-- approved Track C activation_pending.sql. Expected states: false/false then true/true.
begin isolation level repeatable read read only;
do $verify$
declare a record; u public.universities; enabled boolean;
begin
 for a in select * from (values
 ('eba1d65c-5bb6-5454-afd4-82a18c57262a'::uuid,'서울여자대학교','swu',11),
 ('881976e7-8e3d-53e3-8bd8-4ebe5d3a0445'::uuid,'한국항공대학교','kau',15)
 ) t(id,name,slug,exam_count) loop
  select * into strict u from public.universities where id=a.id or name=a.name or slug=a.slug;
  if u.id is distinct from a.id or u.name is distinct from a.name or u.slug is distinct from a.slug
   or u.is_active is null or (enabled is not null and enabled<>u.is_active)
   or (select count(*) from public.essay_exams where university_id=a.id)<>a.exam_count
   or exists(select from public.essay_exams where university_id=a.id and is_active)
  then raise exception 'REVIEW_IDENTITY_OR_ESSAY_STATE'; end if;
  enabled:=u.is_active;
 end loop;
end $verify$;
select slug,id,name,is_active,
 (select count(*) from public.admission_campuses where university_id=u.id) campuses,
 (select count(*) from public.admission_units where university_id=u.id) units,
 (select count(*) from public.admission_university_info where university_id=u.id) info,
 (select count(*) from public.admissions_goals where university_id=u.id) goals,
 (select count(*) from public.student_target_universities where university_id=u.id) interests,
 (select count(*) from public.student_applications where university_id=u.id) applications,
 (select count(*) from public.admission_schedule_events where university_id=u.id) schedules,
 (select count(*) from public.internal_admissions_rule_catalog where university_id=u.id) rules
 from public.universities u where slug in ('swu','kau') order by slug;
rollback;
