-- ISOLATED EMPTY DB ONLY. Never production. Synthetic identities, no user records.
\set ON_ERROR_STOP on
do $$ begin if not exists(select 1 from pg_roles where rolname='anon') then create role anon;end if;if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated;end if;if not exists(select 1 from pg_roles where rolname='service_role') then create role service_role;end if;end $$;
create schema auth; create schema account_private;
create table auth.users(id uuid primary key);
create table account_private.fixture_blocked(user_id uuid primary key);
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
create function account_private.allowed(u uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from auth.users where id=u) and not exists(select 1 from account_private.fixture_blocked where user_id=u) $$;
insert into auth.users values ('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002'),('00000000-0000-0000-0000-000000000003');
insert into account_private.fixture_blocked values ('00000000-0000-0000-0000-000000000003');
create function public.notice_list(p_channel text,p_offset integer default 0,p_limit integer default 20) returns jsonb language sql as $$select '{"items":[],"total":0,"unread":0}'::jsonb$$;
create temp table before_notice as select md5(pg_get_functiondef('public.notice_list(text,integer,integer)'::regprocedure)) h;
\ir 20261130113342_personal_notification_consumer.sql
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
do $$ begin if jsonb_array_length(public.user_notifications_list()->'items')<>0 then raise exception 'EMPTY'; end if; end $$;
reset role;
insert into public.user_notifications(user_id,type,title,body,dedupe_key) values ('00000000-0000-0000-0000-000000000001','account_notice','fixture','fixture','one'),('00000000-0000-0000-0000-000000000002','account_notice','fixture','fixture','two');
do $$ begin
 begin insert into public.user_notifications(user_id,type,title,body,dedupe_key) values ('00000000-0000-0000-0000-000000000001','account_notice','fixture','fixture','one'); raise exception 'DEDUPE'; exception when unique_violation then null; end;
 if has_table_privilege('authenticated','public.user_notifications','SELECT') or has_function_privilege('anon','public.user_notifications_list(integer,integer,boolean)','EXECUTE') then raise exception 'PRIVILEGES'; end if;
end $$;
set role authenticated;
do $$ declare x jsonb; begin
 x:=public.user_notifications_list();
 if jsonb_array_length(x->'items')<>1 or public.user_notifications_unread_count()<>1 then raise exception 'ISOLATION';end if;
 if not public.user_notification_mark_read((x->'items'->0->>'id')::uuid) then raise exception 'READ';end if;
 if public.user_notifications_unread_count()<>0 then raise exception 'UNREAD';end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$ begin if public.user_notifications_unread_count()<>1 or public.user_notifications_mark_all_read()<>1 or public.user_notifications_mark_all_read()<>0 then raise exception 'ALL_READ';end if; end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
do $$ begin begin perform public.user_notifications_list();raise exception 'BLOCKED_ACCOUNT';exception when sqlstate 'PT403' then null;end;end $$;
select set_config('request.jwt.claim.sub','',false);
do $$ begin begin perform public.user_notifications_list();raise exception 'NO_AUTH';exception when sqlstate 'PT401' then null;end;end $$;
reset role;
-- User A cannot mark User B's notification read, even knowing its UUID.
select id as other_id from public.user_notifications where user_id='00000000-0000-0000-0000-000000000002' \gset
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
select public.user_notification_mark_read(:'other_id') as cross_owner_read \gset
\if :cross_owner_read
 \quit 1
\endif
reset role;
do $$ begin if (select h from before_notice)<>md5(pg_get_functiondef('public.notice_list(text,integer,integer)'::regprocedure)) then raise exception 'NOTICE_CHANGED';end if;end $$;
\ir rollback.review.sql
do $$ begin if (select count(*) from public.user_notifications)<>2 or has_function_privilege('authenticated','public.user_notifications_list(integer,integer,boolean)','EXECUTE') then raise exception 'ROLLBACK';end if;end $$;
select 'LOCAL_CONSUMER_CHECKS_PASS' result;
