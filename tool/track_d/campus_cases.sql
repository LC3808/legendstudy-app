-- Disallow a goal on a different campus even when the university UUID matches.
begin;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
do $$
declare u uuid:='9076637b-d827-5bb6-8e4e-954bd2a05805';
 s uuid:='509b0ff1-42e8-5aeb-a3f5-ac2e9c5cfa47';
 m uuid:='658fdc61-27a3-5231-a979-1f10241ab2d2';
 gid uuid:=gen_random_uuid(); req jsonb; result jsonb; r jsonb;
begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null then raise exception 'local only'; end if;
 insert into public.universities values(u,'연세대학교',true);
 insert into public.admission_campuses values(s,u,'서울'),(m,u,'미래');
 select rule into strict r from app96_private.d2_rules where id='ys-2027-regular-0';
 assert r->>'campus'='서울';
 req:=jsonb_build_object('action','follow','goal_id',gid,'goal_revision',1,'rule_id',r->>'id',
   'revision',r->>'revision','confirmed',true,'inputs','{}'::jsonb);
 perform public.admissions_goal_save(gid,0,u,2027,m,null,null,'{}');
 begin
  perform public.admissions_progress(req);
  raise exception 'accepted a different campus';
 exception when raise_exception then if sqlerrm<>'D2_CAMPUS' then raise; end if;
 end;
 perform public.admissions_goal_save(gid,1,u,2027,s,null,null,'{}');
 result:=public.admissions_progress(req||'{"goal_revision":2}');
 assert result#>>'{items,0,pending}'='true';
 assert result#>>'{items,0,latest}' is null;
 perform public.admissions_goal_save(gid,2,u,2027,m,null,null,'{}');
 assert public.admissions_progress('{"action":"recent"}')->'items'='[]';
end $$;
rollback;
