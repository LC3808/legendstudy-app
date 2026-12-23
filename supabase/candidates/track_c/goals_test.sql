-- Isolated fixtures only. Never apply on a linked project.
begin;
do $$begin assert current_database() like 'tc_verify%';end$$;
insert into auth.users(id) values ('11111111-0000-0000-0000-000000000000'),('22222222-0000-0000-0000-000000000000');
set local request.jwt.claim.sub='11111111-0000-0000-0000-000000000000';
do $$
declare u uuid:=auth.uid(); v uuid; c uuid; m uuid; item jsonb; key uuid:=gen_random_uuid(); x jsonb;
 ids uuid[]; ev jsonb; result jsonb; k uuid:=gen_random_uuid(); i int;
begin
 assert not has_function_privilege('anon','public.admissions_my_overview()','execute');
 assert not has_table_privilege('authenticated','public.admissions_goals','update');
 item:=public.admissions_search('연대 미래 간호',2028,true)->0;
 v:=(item->>'university_id')::uuid; c:=(item->>'campus_id')::uuid; m:=(item->>'unit_id')::uuid;
 ids:=array(select id from public.admission_tracks where unit_id=m);
 assert cardinality(ids)=2;
 insert into public.student_target_universities(user_id,university_id,status) values(u,v,'interested');
 insert into public.internal_admissions_rule_catalog values(gen_random_uuid(),v,'{}');
 insert into public.internal_admissions_goals select gen_random_uuid(),u,s.id,r.id,true from public.student_target_universities s cross join public.internal_admissions_rule_catalog r;
 insert into public.student_applications values(gen_random_uuid(),u,v,'연세대학교',2028,'간호학과','수시','일반');
 x:=public.admissions_goal_save(key,0,v,2028,c,m,null,ids);
 assert x=public.admissions_goal_save(key,0,v,2028,c,m,null,ids);
 assert public.admissions_my_overview()->'internal'='[]';
 assert jsonb_array_length(public.admissions_my_overview()->'goals'->0->'track_phases')=2;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,c,m,null,ids||ids||ids);assert false;
 exception when raise_exception then assert sqlerrm='INVALID_SCOPE';end;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,v,2027,c,m,null,ids); assert false;
 exception when raise_exception then assert sqlerrm='INVALID_SCOPE';end;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,m,null,ids); assert false;
 exception when raise_exception then assert sqlerrm='INVALID_SCOPE';end;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,c,m,null,'{}'); assert false;
 exception when raise_exception then assert sqlerrm='GOAL_DUPLICATE';end;
 begin perform public.admissions_goal_save(key,0,v,2028,c,m,null,'{}'); assert false;
 exception when raise_exception then assert sqlerrm='REVISION_CONFLICT';end;
 perform public.admissions_goal_save(key,1,v,2028,c,m,null,'{}');
 perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,null,null,'{}');
 perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,null,'  A  과 ','{}');
 perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,null,'B 과','{}');
 begin perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,null,'a 과','{}');assert false;
 exception when raise_exception then assert sqlerrm='GOAL_DUPLICATE';end;
 assert jsonb_array_length(public.admissions_my_overview()->'goals')=4;
 perform set_config('request.jwt.claim.sub','22222222-0000-0000-0000-000000000000',true);
 assert public.admissions_my_overview()->'goals'='[]';
 begin perform public.admissions_goal_delete(key,2);assert false;
 exception when raise_exception then assert sqlerrm='REVISION_CONFLICT';end;
 perform set_config('request.jwt.claim.sub',u::text,true);
 perform public.admissions_goal_delete(key,2);
 perform public.admissions_goal_delete(key,2);
 assert jsonb_array_length(public.admissions_my_overview()->'goals')=3;
 assert jsonb_array_length(public.admissions_my_overview()->'applications')=1;
 assert jsonb_array_length(public.admissions_my_overview()->'interests')=1;
 for i in 1..38 loop perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,null,'학과'||i,'{}');end loop;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,v,2028,null,null,'초과','{}');assert false;
 exception when raise_exception then assert sqlerrm='GOAL_LIMIT';end;
 insert into public.account_deletion_requests values(u,'PERSONAL');
 update public.account_deletion_requests set phase='STORAGE' where subject_id=u;
 assert not exists(select from public.admissions_goals where user_id=u);
 for i in 1..20 loop
  perform public.admissions_goal_save(gen_random_uuid(),0,(select id from public.universities where is_active order by id offset i limit 1),2028,null,null,null,'{}');
 end loop;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,(select id from public.universities where is_active order by id limit 1),2028,null,null,null,'{}');assert false;
 exception when raise_exception then assert sqlerrm='GOAL_LIMIT';end;
 begin insert into public.student_target_universities(user_id,university_id,status)
  select u,id,'interested' from public.universities where is_active and id<>v limit 5;assert false;
 exception when raise_exception then assert sqlerrm='INTEREST_LIMIT';end;
 ev:=jsonb_build_object('academic_year',2028,'university_id',v,'event_type','APPLICATION_PERIOD',
   'campus','미래','start_date','2027-09-21','event_date','2027-09-23','title','원서접수 테스트',
   'admission_names',array['일반'],'division_names',array['간호학과'],'verification_status','PENDING','is_published',false);
 result:=public.admin_admission_schedule_save(null,0,k,ev);
 assert result=public.admin_admission_schedule_save(null,0,k,ev);
 assert jsonb_array_length(public.admissions_calendar(2028))=10;
 ev:=ev||'{"verification_status":"VERIFIED","is_published":true,"source_url":"https://example.invalid/test","source_note":"격리검증용 자료"}';
 result:=public.admin_admission_schedule_save((result->>'id')::uuid,1,gen_random_uuid(),ev);
 assert result->>'start_date'='2027-09-21' and result->>'revision'='2';
 assert jsonb_array_length(public.admissions_calendar(2028))=11;
 begin perform public.admin_admission_schedule_save(null,0,gen_random_uuid(),ev);assert false;
 exception when sqlstate 'PT409' then assert sqlerrm='DUPLICATE_EVENT_SCOPE_USE_EXISTING';end;
end$$;
rollback;
