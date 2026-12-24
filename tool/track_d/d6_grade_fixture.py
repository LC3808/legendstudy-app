"""Emit the pinned APP93 grade RPCs only for an empty local D6 scoring clone."""
from hashlib import sha256
from pathlib import Path
import sys

release = Path(sys.argv[1])
sql = release.read_bytes()
if sha256(sql).hexdigest() != '0d270fc3a83005cee23a2585c5b2f0077565bab9dcf21d77ea8e95f96822c067':
    raise ValueError('Pass free_install.py output from 089ab4d9')
text = sql.decode()
grades = text.split('-- SOURCE: supabase/candidates/internal_grades_phase1/candidate.sql')[1].split('-- SOURCE:')[0]
locks = text.split('do $patch$')[1].split(' if patched<>9')[0]
# The remaining four entry points in the original patch are legacy admissions.
locks = locks.split(",'internal_admissions_goal_save'")[0] + "]) loop" + locks.split("]) loop",1)[1]
gate = (release.parent/'observed-lifecycle.sql').read_text()
gate = gate[gate.index('CREATE OR REPLACE FUNCTION account_private.personal_write_gate'):gate.index('CREATE OR REPLACE FUNCTION account_private.allowed')]
print(r"""\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_database() not like 'd6r4%' or inet_server_addr() is not null
    or current_setting('listen_addresses')<>'' or exists(select from public.internal_grade_records)
    or to_regclass('stubs.exam_questions') is null or to_regprocedure('public.internal_grade_list()') is not null
 then raise exception 'empty isolated clone only';end if;
end$$;
alter table public.internal_grade_records set schema stubs;
alter table stubs.internal_grade_records disable trigger d2_grade;
alter table public.internal_grade_revisions set schema stubs;
alter table public.internal_grade_drafts set schema stubs;
alter table public.internal_grade_scenarios set schema stubs;
grant usage on schema auth to authenticated;
""", grades, gate, "do $patch$", locks, """
 if patched<>5 then raise exception 'grade lifecycle count'; end if;
 for r in select c.relname from pg_class c where relnamespace='public'::regnamespace and c.relkind='r'
    and c.relname like 'internal_grade_%' and exists(select from pg_attribute a where a.attrelid=c.oid and a.attname='user_id' and not a.attisdropped)
 loop
   execute format('create trigger internal_lab_account_write_gate before insert on public.%I for each row execute function account_private.personal_write_gate()',r.relname);
 end loop;
end $patch$;
create trigger d2_grade after insert or delete or update of revision, deleted on public.internal_grade_records
 for each row execute function app96_private.d2_changed();
commit;""")
