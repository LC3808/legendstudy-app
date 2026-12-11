-- OWNER EXECUTION ONLY. NOT APPLIED by Codex.
-- Additive rows from subjects.py; no schema/RLS/occurrence/publication changes.
-- Run subjects_taxonomy_v1_foreign_verify.sql first. STOP on any conflict.
-- Atomic/idempotent: nine inserts on original23; zero on exact rerun.
begin;
with expected(id, code, name, category, sort_order) as (values
  ('ca112bb3-b9c4-58ef-a75e-3b0d4b14c7cf'::uuid, 'german', '독일어', '제2외국어·한문', 310),
  ('c14b50c1-19c4-5bf3-af45-60866ed210ee'::uuid, 'french', '프랑스어', '제2외국어·한문', 320),
  ('73045989-058d-53da-80f0-4c4c5bf05a31'::uuid, 'spanish', '스페인어', '제2외국어·한문', 330),
  ('6b2f0103-37e7-5180-8974-d452dfa12d4b'::uuid, 'chinese', '중국어', '제2외국어·한문', 340),
  ('9142f2a5-340e-5073-a535-ecc3c0910ed2'::uuid, 'japanese', '일본어', '제2외국어·한문', 350),
  ('a236b63d-ce8e-5867-bbfb-3fcc8b90376d'::uuid, 'russian', '러시아어', '제2외국어·한문', 360),
  ('107d1541-17ec-566b-92da-a754583535da'::uuid, 'arabic', '아랍어', '제2외국어·한문', 370),
  ('1ad5fb42-9594-5ac1-9c29-c672ecf85d6d'::uuid, 'vietnamese', '베트남어', '제2외국어·한문', 380),
  ('75c94f0b-e570-5607-9a8c-0517f96a6b95'::uuid, 'classical_chinese', '한문', '제2외국어·한문', 390)
)
insert into public.subjects
  (id, code, name, category, sort_order, taxonomy_version, curriculum_version, parent_id, is_active)
select id, code, name, category, sort_order, 'v1', null, null, true from expected
on conflict (taxonomy_version, code) do nothing;

-- Conflicting pre-existing rows must roll back rather than silently succeed.
do $$
declare matched integer;
begin
with expected(id, code, name, category, sort_order) as (values
  ('ca112bb3-b9c4-58ef-a75e-3b0d4b14c7cf'::uuid, 'german', '독일어', '제2외국어·한문', 310),
  ('c14b50c1-19c4-5bf3-af45-60866ed210ee'::uuid, 'french', '프랑스어', '제2외국어·한문', 320),
  ('73045989-058d-53da-80f0-4c4c5bf05a31'::uuid, 'spanish', '스페인어', '제2외국어·한문', 330),
  ('6b2f0103-37e7-5180-8974-d452dfa12d4b'::uuid, 'chinese', '중국어', '제2외국어·한문', 340),
  ('9142f2a5-340e-5073-a535-ecc3c0910ed2'::uuid, 'japanese', '일본어', '제2외국어·한문', 350),
  ('a236b63d-ce8e-5867-bbfb-3fcc8b90376d'::uuid, 'russian', '러시아어', '제2외국어·한문', 360),
  ('107d1541-17ec-566b-92da-a754583535da'::uuid, 'arabic', '아랍어', '제2외국어·한문', 370),
  ('1ad5fb42-9594-5ac1-9c29-c672ecf85d6d'::uuid, 'vietnamese', '베트남어', '제2외국어·한문', 380),
  ('75c94f0b-e570-5607-9a8c-0517f96a6b95'::uuid, 'classical_chinese', '한문', '제2외국어·한문', 390)
)
select count(*) into matched from expected e
join public.subjects s on s.taxonomy_version = 'v1' and s.code = e.code
where s.id = e.id and s.name = e.name and s.category = e.category and s.sort_order = e.sort_order and s.is_active and s.curriculum_version is null and s.parent_id is null;
  if matched <> 9 then
    raise exception 'subject seed mismatch; transaction rolled back';
  end if;
end $$;
commit;
