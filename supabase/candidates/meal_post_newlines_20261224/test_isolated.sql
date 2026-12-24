-- psql -X -v ON_ERROR_STOP=1 -f test_isolated.sql
-- Use a disposable socket-only cluster owned by mealtest. No external services.
\set ON_ERROR_STOP on
do $$begin
  if session_user<>'mealtest' or inet_server_addr() is not null
    or current_setting('listen_addresses')<>'' or to_regclass('public.meal_posts') is not null
  then raise exception 'Expected an empty local mealtest cluster';end if;
end$$;
\ir ../meal_community_20261212/fixture.sql
\ir ../meal_community_20261212/apply.sql
\ir ../meal_community_20261212/image_privacy.sql
\ir ../meal_community_20261212/report_visibility.sql
update meal_private.policy set enabled=true;
set test.uid='00000000-0000-4000-8000-000000000001';
set role authenticated;
select public.meal_community('accept');
reset role;
set role service_role;
select public.meal_media_register('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000065',1000);
select public.meal_media_ready('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000065');
select public.meal_media_register('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000067',1000);
select public.meal_media_ready('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000067');
reset role;
set role authenticated;
-- Pre-existing APP95 request and photo must survive install and withdrawal.
select public.meal_community('create','{"id":"00000000-0000-4000-8000-000000000068","images":["00000000-0000-4000-8000-000000000067"],"body":"한 줄"}');
create function pg_temp.must_reject(action text, body text) returns void language plpgsql as $$
begin
  perform public.meal_community(action,jsonb_build_object('body',body));
  raise exception 'unexpected acceptance of %',action;
exception when raise_exception then
  if sqlerrm <> 'CONTENT_REJECTED' then raise;end if;
end$$;
select pg_temp.must_reject('create',E'첫 줄\n둘째 줄');
reset role;
\ir apply.sql
do $$begin
  assert not meal_private.text_ok(E'닉\n네임');
  assert meal_private.public_name(E'닉\n네임') is null;
end$$;
set role authenticated;
do $test$
declare
  target uuid:='00000000-0000-4000-8000-000000000066';
  payload jsonb:=jsonb_build_object('id',target,'images',jsonb_build_array('00000000-0000-4000-8000-000000000065'));
  body text:=E'오늘 급식\n\n스파게티!';
  edited text:=repeat('가',99)||chr(10)||repeat('나',100);
  bad text;
begin
  assert public.meal_community('edit','{"id":"00000000-0000-4000-8000-000000000068","images":["00000000-0000-4000-8000-000000000067"],"body":"한 줄 수정"}')->>'body'='한 줄 수정';
  begin
    perform public.meal_community('create',jsonb_build_object('id',gen_random_uuid(),'images','[]'::jsonb,'body',''));
    raise exception 'empty post accepted';
  exception when raise_exception then if sqlerrm<>'IMAGE_REQUIRED' then raise;end if;end;
  assert public.meal_community('create',payload||jsonb_build_object('body',body))->>'body'=body;
  -- Retry after losing the first response.
  assert public.meal_community('create',payload||jsonb_build_object('body',body))->>'body'=body;
  assert public.meal_community('detail',payload)->>'body'=body;
  perform public.meal_community('edit',payload||jsonb_build_object('body',edited));
  assert public.meal_community('detail',payload)->>'body'=edited;
  begin
    perform public.meal_community('edit',payload||jsonb_build_object('body',edited||'다'));
    raise exception 'over length';
  exception when check_violation then null;end;
  foreach bad in array array[E'첫\t줄\n둘',E'첫\r줄',E'씨\n발',E'010-12\n34-5678',E'hel\nlo@example.org',E'http\ns://example.org',E'010 \n1234 5678'] loop
    perform pg_temp.must_reject('create',bad);
    perform pg_temp.must_reject('edit',bad);
  end loop;
  perform pg_temp.must_reject('comment',body);
  perform pg_temp.must_reject('edit_comment',body);
end $test$;
set test.uid='00000000-0000-4000-8000-000000000002';
select public.meal_community('accept');
do $$begin
  perform public.meal_community('edit','{"id":"00000000-0000-4000-8000-000000000066","body":"수정"}');
  raise exception 'unexpected cross-user edit';
exception when raise_exception then if sqlerrm<>'OWNER_REQUIRED' then raise;end if;end$$;
set test.uid='00000000-0000-4000-8000-000000000001';
reset role;
do $$begin
 assert (select count(*) from public.meal_posts)=2;
 assert (select count(*) from public.meal_post_images where ready and post_id is not null)=2;
end$$;
\ir rollback.sql
set role authenticated;
select pg_temp.must_reject('create',E'첫 줄\n둘째 줄');
do $$begin
  assert public.meal_community('detail','{"id":"00000000-0000-4000-8000-000000000068"}')->>'body'='한 줄 수정';
  assert public.meal_community('detail','{"id":"00000000-0000-4000-8000-000000000068"}')#>>'{images,0,id}'='00000000-0000-4000-8000-000000000067';
  assert public.meal_community('detail','{"id":"00000000-0000-4000-8000-000000000066"}')->>'body'
         =repeat('가',99)||chr(10)||repeat('나',100);
end$$;
reset role;
select 'MEAL_NEWLINES_OK';
