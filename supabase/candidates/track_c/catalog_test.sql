-- After catalog.sql + generated C0 seed in an isolated database.
begin;
set local role anon;
do $$
declare p jsonb; h jsonb; x jsonb; uid uuid;
begin
 assert not has_table_privilege('anon','public.admission_units','SELECT');
 assert not has_table_privilege('authenticated','public.admission_tracks','INSERT');
 assert not has_function_privilege('anon','public.admissions_catalog_rows(int)','EXECUTE');
 assert public.admissions_search('없는대학교테스트',2028,false)='[]';
 assert public.admissions_search('%',2028,false)='[]';
 assert public.admissions_search('연대 미래',2028,false)->0->>'campus'='미래';
 assert public.admissions_search('카이스트',2028,false)->0->>'name' like '한국과학기술원%';
 assert public.admissions_search('연대 원주',2028,false)->0->>'campus'='미래';
 assert exists(select from jsonb_array_elements(public.admissions_search('건국',2028,false)) r
   where r->>'campus_state'='unspecified');
 assert public.admissions_search('글로컬',2028,false)->0->>'campus'='GLOCAL';
 assert jsonb_array_length(public.admissions_search('',2028,true))=20;
 assert not exists(select from jsonb_array_elements(public.admissions_search('',2028,true)) a
   join jsonb_array_elements(public.admissions_search('',2028,true,20)) b on a=b);
 assert not exists(select from jsonb_array_elements(public.admissions_search('간호',2028,true)) s
   where s->>'unit' not like '%간호%');
 p:=public.admissions_search('연대 국어국문',2028,true)->0;
 assert p->>'campus_state'='unknown';
 uid:=(p->>'unit_id')::uuid;
 assert public.admissions_unit_detail(uid,2025) is null;
 assert public.admissions_public_outcomes(uid)->'metric_rows'='[]';
 assert jsonb_array_length(public.admissions_unit_detail(uid,2028)->'tracks')>0;
 assert jsonb_array_length(public.admissions_university_detail((p->>'university_id')::uuid,2028)->'sources')>0;
 p:=public.admissions_search('연대 미래 간호',2028,true)->0;
 uid:=(p->>'unit_id')::uuid;
 assert jsonb_array_length(public.admissions_unit_detail(uid,2028)->'tracks')=2;
 h:=public.admissions_public_outcomes(uid);
 assert jsonb_array_length(h->'metric_rows')=114;
 assert not exists(select from jsonb_array_elements(h->'metric_rows') v
   where h->'routes'->((v->>0)::int) is null or h->'sources'->((v->>4)::int) is null
   or h->'comparison_contracts'->((v->>9)::int) is null);
 h:=public.admissions_public_outcomes(uid,2025);
 assert jsonb_array_length(h->'metric_rows')=38;
 assert h->'routes'->0->>'campus'='미래';
 assert public.admissions_public_outcomes(uid,2028)->'metric_rows'='[]';
 assert public.admissions_search('가천',2025,true)->0->>'campus_state'='unknown';
 x:=public.admissions_search('가천',2025,true)->0;
 assert public.admissions_public_outcomes((x->>'unit_id')::uuid,2024)->'metric_rows'='[]';
end $$;
rollback;
