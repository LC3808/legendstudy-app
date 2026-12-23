-- Separate approval required. Legacy interest/onboarding searches will include both.
-- Review any new essay visibility before changing catalog eligibility.
begin;
set local lock_timeout='3s';
do $activation$
declare changed integer;
begin
 if exists (select from public.essay_exams where university_id in
    ('eba1d65c-5bb6-5454-afd4-82a18c57262a','881976e7-8e3d-53e3-8bd8-4ebe5d3a0445')
    and is_active) then raise exception 'ESSAY_REVIEW_REQUIRED'; end if;
 update public.universities u set is_active=true
 from (values ('eba1d65c-5bb6-5454-afd4-82a18c57262a'::uuid,'서울여자대학교','swu'),
              ('881976e7-8e3d-53e3-8bd8-4ebe5d3a0445'::uuid,'한국항공대학교','kau')) v(id,name,slug)
 where u.id=v.id and u.name=v.name and u.slug=v.slug and u.is_active=false;
 get diagnostics changed=row_count;
 if changed<>2 then raise exception 'IDENTITY_OR_STATUS_CHANGED'; end if;
end $activation$;
commit;
