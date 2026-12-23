-- Read-only. Run after G OFF installation. Any absent prerequisite or collision stops H.
begin read only;
select to_regprocedure('badge_private.process_ready(integer,timestamp with time zone)')process_ready,to_regprocedure('badge_private.deliver_notifications(integer)')deliver,to_regprocedure('badge_private.dry_run(uuid,integer,timestamp with time zone,integer)')dry_run;
select enabled,notifications_enabled,policy_version from badge_private.control;
select extname,extversion from pg_extension where extname='pg_cron';
select current_setting('cron.use_background_workers',true)background_workers,current_setting('cron.host',true)host;
select p.oid::regprocedure signature,md5(pg_get_functiondef(p.oid))definition_md5,p.prosecdef,p.proconfig from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='badge_private'and p.proname in('process_ready','process_one','deliver_notifications','dry_run');
select jobid,jobname,active,username,database from cron.job where jobname='legendstudy-badge-v1';
select rolname,rolcanlogin,rolsuper,rolcreaterole,rolbypassrls from pg_roles where rolname='legend_badge_executor';
select to_regclass('badge_private.executor_control')existing_h;
select version,approved,definition from badge_private.policies;
select count(*)catalog,count(*)filter(where not hold)eligible from badge_private.catalog;
commit;
