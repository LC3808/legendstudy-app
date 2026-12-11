-- READ ONLY: run before and after the nine-row additive seed.
-- Before:9 MISSING,total23; after:9 MATCH,total32. CONFLICT => STOP.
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
select e.code, e.name,
  case when s.id is null then 'MISSING'
       when s.id = e.id and s.name = e.name and s.category = e.category and s.sort_order = e.sort_order and s.is_active and s.curriculum_version is null and s.parent_id is null then 'MATCH'
       else 'CONFLICT' end as seed_status
from expected e left join public.subjects s
  on s.taxonomy_version = 'v1' and s.code = e.code
order by e.sort_order;

select count(*) as taxonomy_v1_rows from public.subjects where taxonomy_version = 'v1';
-- Record before and after: the original23 rows must be unchanged.
select md5(string_agg(row_to_json(s)::text, '' order by s.id)) as other_subject_rows_digest
from public.subjects s where s.taxonomy_version = 'v1'
  and s.code not in ('german', 'french', 'spanish', 'chinese', 'japanese', 'russian', 'arabic', 'vietnamese', 'classical_chinese');

-- Existing1710 is NOT rewritten by a subject seed. Inspect separately, read-only.
select es.source_subject_key, es.raw_subject_label, es.subject_id,
       es.taxonomy_version, es.mapping_status
from public.exam_subjects es
join public.content_items c on c.id = es.content_item_id
where c.slug = 'legendstudy-1710-main'
order by es.source_subject_key;
