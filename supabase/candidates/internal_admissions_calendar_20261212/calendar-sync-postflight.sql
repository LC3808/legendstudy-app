-- Read-only metadata; actual signed-in two-device checks follow Owner installation.
select column_name,data_type,is_nullable from information_schema.columns
 where table_schema='public' and table_name='home_configuration_revisions' and column_name='calendar_preferences';
select p.oid::regprocedure::text signature,md5(pg_get_functiondef(p.oid)) hash,p.prosecdef,p.proconfig
 from pg_proc p where p.oid in ('public.my_home_configuration()'::regprocedure,'public.save_my_home_configuration(jsonb,bigint)'::regprocedure);
select relrowsecurity from pg_class where oid='public.home_configuration_revisions'::regclass;
select r,has_table_privilege(r,'public.home_configuration_revisions','SELECT') direct_read,
 has_table_privilege(r,'public.home_configuration_revisions','INSERT') direct_write,
 has_function_privilege(r,'public.my_home_configuration()','EXECUTE') read_rpc,
 has_function_privilege(r,'public.save_my_home_configuration(jsonb,bigint)','EXECUTE') save_rpc
 from (values('anon'),('authenticated')) roles(r);
