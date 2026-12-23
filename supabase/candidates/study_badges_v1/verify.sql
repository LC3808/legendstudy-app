-- Read only. Expected: false/false/NULL;25 rows;24 eligible;1 HOLD;0 awards.
select * from badge_private.control;
select count(*)catalog,count(*)filter(where not hold)eligible,count(*)filter(where hold)hold from badge_private.catalog;
select count(*)awards from badge_private.awards;
select count(*)unprotected_tables from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='badge_private'and c.relkind='r'and not c.relrowsecurity;
select p.oid::regprocedure, p.prosecdef,p.proconfig,has_function_privilege('authenticated',p.oid,'EXECUTE')authenticated_execute,has_function_privilege('anon',p.oid,'EXECUTE')anon_execute,has_function_privilege('service_role',p.oid,'EXECUTE')service_execute from pg_proc p where p.oid in('public.my_badges()'::regprocedure,'public.badge_celebration_ack(uuid)'::regprocedure);
select status,count(*)from badge_private.jobs group by status;
select count(*)failed_notifications from badge_private.notification_outbox where delivered_at is null and attempts>=5;
