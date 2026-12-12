-- Read-only; current production hashes must match before installation.
select p.oid::regprocedure::text signature,md5(pg_get_functiondef(p.oid)) hash
from pg_proc p where p.oid in ('public.my_home_configuration()'::regprocedure,'public.save_my_home_configuration(jsonb,bigint)'::regprocedure);
select column_name,data_type from information_schema.columns where table_schema='public' and table_name='home_configuration_revisions';
