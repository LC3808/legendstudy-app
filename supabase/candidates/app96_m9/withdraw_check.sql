-- Disposable socket fixture after completing a practice set. Never run against hosted databases.
\set ON_ERROR_STOP on
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
    raise exception 'Disposable test cluster required'; end if;
end$$;
create temp table before_m9 as select * from app96_private.m9_practice;
create temp table before_sets as select * from app96_private.m9_sets;
create temp table before_exams as select * from public.mock_exam_attempts;
\ir withdraw.sql
do $$begin
 assert exists(select from before_m9);
 assert exists(select from before_sets);
 assert not exists(table before_m9 except table app96_private.m9_practice);
 assert not exists(table before_sets except table app96_private.m9_sets);
 assert not exists(table before_exams except table public.mock_exam_attempts);
 assert not exists(select from app96_private.m9_ready);
 assert not exists(select from pg_proc where proname like 'app96_m9%' and has_function_privilege('authenticated',oid,'execute'));
 assert exists(select from app96_private.qa);
end$$;
