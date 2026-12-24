"""Synthetic local PG17. Print base before the chain, --journey after D4."""
import sys
import runpy
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path

from journey_fixture import items, setup

if '--journey' in sys.argv:
    sql = Path('tool/track_d/journey.sql').read_text()
    attempts = [s for s in setup(items,lambda: []) if s.startswith('insert into public.mock_exam_attempts')]
    assert len(attempts)==5
    sql = sql.replace('do $$\ndeclare', '\n'.join(attempts)+'\ndo $$\ndeclare')
    sql = sql[:sql.index(' insert into public.universities')] + ' insert into app96_private.qa(owner_id) values(u);\n' + sql[sql.index(' insert into public.admission_tracks'):]
    sql = sql.replace("전형)',true);","전형)',true,'수시');").replace('uni,2026,null,',"uni,2026,'9fd61f46-78fb-5a4c-86a6-249a35cc8b34',")
    sql = sql.replace('d2_rules','d4_rules').replace('d2_inputs','d4_inputs')
    sql = sql[:sql.index(' assert public.admissions_score(q||')] + """
 foreach x in array array['{"campus_id":"8c88fa60-cb4a-5089-933a-2b0152ae1339"}'::jsonb,'{"campus_id":"8c88fa60-cb4a-5089-933a-2b0152ae1339","unit_id":"786fd671-737e-5fa7-b9cf-f13bd875596e"}'::jsonb,
   '{"year":2027}'::jsonb,jsonb_build_object('track_ids',array[gen_random_uuid()])]
 loop
   begin perform public.admissions_score(q||x);raise exception 'scope exposed';
   exception when raise_exception then if sqlerrm<>'D4_SCOPE' then raise; end if;end;
 end loop;
 """ + sql[sql.index(' b:=public.admissions_progress(follow);'):]
    print(sql)
else:
    stream = StringIO()
    with redirect_stdout(stream):
        runpy.run_path('tool/track_d/d3_fixture.py')
    sql=stream.getvalue().replace('unit_id uuid,name text,is_active boolean);','unit_id uuid,name text,is_active boolean,phase text);')
    goals=Path('supabase/candidates/track_c/goals.sql').read_text()
    for name in ('save','delete'):
        rpc='public.admissions_goal_'+name
        marker='create function '+rpc+'('
        fragment=goals[goals.index(marker):].split('$$;',1)[0]+'$$;'
        start=sql.index(marker)
        end=sql.index('to authenticated;',start)+len('to authenticated;')
        guard="if auth.uid() is distinct from '00000000-0000-0000-0000-000000000001'::uuid then raise insufficient_privilege; end if;"
        fragment=fragment.replace('\nbegin\n','\nbegin\n '+guard+'\n',1)
        sql=sql[:start]+fragment+f'\nrevoke all on function {rpc} from public,anon; grant execute on function {rpc} to authenticated;'+sql[end:]
    print(sql)
    print('alter table public.admissions_goals add column updated_at timestamptz default now();')
