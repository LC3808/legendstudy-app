begin read only;
select c.enabled executor_enabled,g.enabled grants_enabled,g.notifications_enabled,p.approved,c.approval_reference,j.active,j.schedule,j.username,j.database,j.command
from badge_private.executor_control c cross join badge_private.control g left join badge_private.policies p on p.version=g.policy_version join cron.job j on j.jobid=c.job_id;
select r.rolname,r.rolcanlogin,r.rolsuper,r.rolcreaterole,r.rolbypassrls,
 has_function_privilege(r.rolname,'badge_private.executor_tick()','EXECUTE')tick,
 has_function_privilege(r.rolname,'badge_private.process_ready(integer,timestamptz)','EXECUTE')direct_grant,
 has_table_privilege(r.rolname,'badge_private.awards','INSERT')award_write
from pg_roles r where rolname in('legend_badge_executor','anon','authenticated','service_role');
select prosecdef,proconfig from pg_proc where oid='badge_private.executor_tick()'::regprocedure;
select count(*)awards from badge_private.awards;
select status,count(*)from badge_private.jobs group by status;
select count(*)filter(where attempts>=5 and delivered_at is null)exhausted_outbox from badge_private.notification_outbox;
select * from badge_private.executor_runs order by id desc limit 20;
commit;
