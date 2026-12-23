-- Isolated fixture only, never use with a linked project.
begin;
do $$begin
 if current_database() not like 'tc_verify_qa_%' then raise exception 'local fixture required'; end if;
end$$;
insert into auth.users(id) values ('11111111-1111-1111-1111-111111111111');
set local role authenticated;
set local request.jwt.claim.sub='22222222-2222-2222-2222-222222222222';
do $$begin
 begin perform public.admissions_search('',2028,false);raise exception 'read exposed';
 exception when insufficient_privilege then null; end;
 begin perform public.admissions_goal_save(gen_random_uuid(),0,null,2028,null,null,null,'{}');raise exception 'write exposed';
 exception when insufficient_privilege then null; end;
end$$;
set local request.jwt.claim.sub='11111111-1111-1111-1111-111111111111';
do $$
declare r jsonb; m uuid; u uuid; k uuid:=gen_random_uuid();
begin
 r:=public.admissions_search('연대 미래 간호',2028,true)->0;
 m:=(r->>'unit_id')::uuid; u:=(r->>'university_id')::uuid;
 assert public.admissions_university_detail(u,2028) is not null;
 assert jsonb_array_length(public.admissions_unit_detail(m,2028)->'tracks')=2;
 assert jsonb_array_length(public.admissions_public_outcomes(m)->'metric_rows')=114;
 assert jsonb_array_length(public.admissions_calendar(2028))=10;
 perform public.admissions_goal_save(k,0,u,2028,null,null,null,'{}');
 assert jsonb_array_length(public.admissions_my_overview()->'goals')=1;
 perform public.admissions_goal_delete(k,1);
end$$;
rollback;
