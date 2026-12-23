\set ON_ERROR_STOP on
begin;
set local lock_timeout = '5s';
set local standard_conforming_strings=on;
set local search_path=pg_catalog, pg_temp;
create temporary table tmp_annual96(
 id uuid primary key, university_id uuid not null, campus_id uuid not null, campus text not null,
 history_group uuid not null, year int not null, name text not null, dto jsonb not null,
 history_id uuid unique not null, unique(history_group,year)
) on commit drop;
\ir projection.sql
