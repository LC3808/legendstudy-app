"""Produce a private QA-only variant of the reviewed installation, without executing it.
Pass the authenticated QA student's user ID via stdin. Keep the result outside Git.
"""
from hashlib import sha256
from pathlib import Path
from uuid import UUID
import sys

PIN = '16a0b8019f75761790d07a4edbf6f18ce627d6c871f511cddfa76094951c3b63'
NAMES = ('search','university_detail','unit_detail','public_outcomes','calendar',
         'goal_save','goal_delete','my_overview')


def prepare(source, uid):
    if sha256(source).hexdigest() != PIN:
        raise ValueError('Unreviewed installation')
    sql = source.decode()
    guard = f"if auth.uid() is distinct from '{UUID(uid)}'::uuid then raise insufficient_privilege; end if;"
    for name in NAMES:
        marker = 'create function public.admissions_'+name+'('
        if sql.count(marker) != 1:
            raise ValueError(name)
        start = sql.index(marker)
        head = sql.index('as $$', start)+5
        end = sql.index('$$;', head)
        header, body = sql[start:head], sql[head:end]
        if 'language sql stable security definer' in header:
            header = header.replace('language sql stable','language plpgsql stable')
            body = '\nbegin\n '+guard+'\n return (\n'+body+'\n );\nend\n'
        elif 'language plpgsql' in header and '\nbegin\n' in body:
            body = body.replace('\nbegin\n','\nbegin\n '+guard+'\n',1)
        else:
            raise ValueError('Unexpected RPC body')
        sql = sql[:start]+header+body+sql[end:]
    if sql.count('to anon,authenticated;') != 2 or sql.count(guard) != 8:
        raise ValueError('Unexpected grants')
    sql = sql.replace('to anon,authenticated;', 'to authenticated;')
    checks = """
do $gates$
declare f record; n integer:=0;
begin
 for f in select oid,prosrc from pg_proc where pronamespace='public'::regnamespace
   and proname=any(array[%s]) loop
   n:=n+1;
   execute format('revoke execute on function %%s from public, anon',f.oid::regprocedure);
   if has_function_privilege('anon',f.oid,'execute') or
      not has_function_privilege('authenticated',f.oid,'execute') or
      position('auth.uid() is distinct from' in f.prosrc)=0 then
     raise exception 'TRACK_C_QA_GATE_FAILED';
   end if;
 end loop;
 if n<>8 then raise exception 'TRACK_C_RPC_SET_CHANGED'; end if;
end $gates$;
""" % ','.join("'admissions_"+name+"'" for name in NAMES)
    if not sql.rstrip().endswith('commit;'):
        raise ValueError('Missing transaction')
    return sql.rstrip()[:-7] + checks + 'commit;\n'


if __name__ == '__main__':
    path = Path(sys.argv[2]).resolve()
    if any((p/'.git').exists() for p in path.parents):
        raise ValueError('No QA identifiers in Git')
    result = prepare(Path(sys.argv[1]).read_bytes(), sys.stdin.readline().strip())
    with path.open('x') as f:
        path.chmod(0o600)
        f.write(result)
