#!/bin/sh
set -eu
cd "$(dirname "$0")"
db=$(mktemp -d)
trap 'pg_ctl -D "$db/data" -m fast stop >/dev/null; rm -rf "$db"' EXIT
initdb -D "$db/data" -A trust -E UTF8 --locale=C >/dev/null
pg_ctl -D "$db/data" -l "$db/log" -o "-k $db -c listen_addresses='' " start
psql -X -h "$db" -d postgres -f isolated_test.sql
