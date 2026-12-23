\set ON_ERROR_STOP on
begin;
set local lock_timeout='5s';
\ir preflight.sql
\ir catalog.sql
\ir registry.sql
\i :seed
\ir calendar.sql
\ir goals.sql
\ir postflight.sql
commit;
