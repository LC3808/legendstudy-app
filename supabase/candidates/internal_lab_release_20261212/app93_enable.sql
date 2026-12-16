-- Historical template. Set the two UUID placeholders locally after real JWT checks.
-- For a new rollout, verify OFF state first. Never replay against enabled features.
-- APP93 Owner decision: ordinary member access, core checks in transaction.
-- Preserve other checks as separate operational evidence without marking them passed.
begin;
set local lock_timeout='3s';
do $$begin
 if exists(select from internal_lab_release.features where enabled) then raise exception 'unexpected live state'; end if;
 if (select count(*) from public.internal_admissions_rule_catalog where active)<>7 then raise exception 'catalog'; end if;
end$$;
update internal_lab_release.features set required_checks=array[name||'.auth_jwt'] where name in ('grades','targets');
update internal_lab_release.evidence set status='PASS_REAL',reference='APP93 verified Supabase Auth /user JWT before activation',verified_at=now() where check_name in ('grades.auth_jwt','targets.auth_jwt');
select internal_lab_release.set_feature('grades',true);
select internal_lab_release.set_feature('targets',true);
set local role authenticated;
do $$
declare g uuid:=gen_random_uuid(); t uuid:=gen_random_uuid(); cat uuid; c jsonb:='{"entry_year":2025,"academic_year":2026,"grade":2,"semester":1,"school_office":"QA","school_code":"QA93","curriculum":"2022"}'; v jsonb:='{"subject_name":"QA93","subject_group":"수학","scheme":"rank5","credits":3,"rank_grade":2}';
begin
 begin
 perform set_config('request.jwt.claim.sub','QA_SUBJECT',true);
 select id into cat from public.internal_admissions_rule_catalog where active order by id limit 1;
 perform public.internal_grade_save(g,0,gen_random_uuid(),c,v);
 perform public.internal_grade_save(g,1,gen_random_uuid(),c,v||'{"rank_grade":3}'::jsonb);
 perform public.internal_admissions_goal_save(t,0,gen_random_uuid(),cat);
 if not public.internal_grade_list() @> jsonb_build_array(jsonb_build_object('id',g,'revision',2)) or not public.internal_admissions_goal_list() @> jsonb_build_array(jsonb_build_object('id',t)) then raise exception 'readback'; end if;
 perform set_config('request.jwt.claim.sub','SECOND_SUBJECT',true);
 if public.internal_grade_list() @> jsonb_build_array(jsonb_build_object('id',g)) or public.internal_admissions_goal_list() @> jsonb_build_array(jsonb_build_object('id',t)) then raise exception 'isolation'; end if;
 perform set_config('request.jwt.claim.sub','QA_SUBJECT',true);
 perform public.internal_grade_remove(g,2,gen_random_uuid());
 perform public.internal_admissions_goal_remove(t,1,gen_random_uuid());
 if public.internal_grade_list()<>'[]'::jsonb or public.internal_admissions_goal_list()<>'[]'::jsonb then raise exception 'delete'; end if;
 raise sqlstate 'Z0093';
 exception when sqlstate 'Z0093' then null;
 end;
end $$;
reset role;
notify pgrst,'reload schema';
select public.internal_lab_capabilities();
commit;
