-- Run after d5_return.sql on a disposable QA clone only.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
 then raise exception 'local only'; end if;
 assert not has_function_privilege('anon','public.admissions_score(jsonb)','execute');
 assert not has_function_privilege('anon','public.admissions_progress(jsonb)','execute');
 assert not has_table_privilege('authenticated','app96_private.d5_path','select');
 assert not has_function_privilege('authenticated','app96_private.d4_score(jsonb)','execute');
end $$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
set local role authenticated;
do $$begin
 assert jsonb_array_length(public.admissions_score('{}')->'rules')=1222;
 assert jsonb_array_length(public.admissions_progress('{"action":"recent"}')->'items')=1;
end $$;
set local qa.allowed='false';
do $$begin
 begin perform public.admissions_score('{"action":"units","year":2028}');
 raise exception 'locked';exception when insufficient_privilege then null; end;
 begin perform public.admissions_progress('{"action":"recent"}');
 raise exception 'locked';exception when insufficient_privilege then null; end;
end $$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000002';
do $$begin
 begin perform public.admissions_score('{}');
 raise exception 'not on list';exception when insufficient_privilege then null; end;
 begin perform public.admissions_progress('{"action":"recent"}');
 raise exception 'not on list';exception when insufficient_privilege then null; end;
end $$;
reset role;
insert into app96_private.qa(owner_id) values(auth.uid());
set local role authenticated;
do $$begin
 assert public.admissions_progress('{"action":"recent"}')->'items'='[]'::jsonb;
end $$;
rollback;
