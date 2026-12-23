-- Run using psql -X -f from a fresh session. Does not persist changes.
\ir start.sql
\ir check.sql
rollback;
