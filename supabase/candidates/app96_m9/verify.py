"""Disposable socket-only PostgreSQL. Uses local pilot metadata, real keys and synthetic owners.
Run with PG 17 binaries on PATH. No remote options or environment secrets are used.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from uuid import UUID
from seed import seed

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / 'tool'))
from m9_pilot import pilot_data, read, document_pairs  # noqa: E402


def fixture():
    source = read(ROOT / 'data/m9/verified.json')
    tags = source['items']
    keys, questions = pilot_data()
    pairs = document_pairs()
    engine = (HERE.parent / 'task03_scoring_v2/candidate.sql').read_text()
    def routine(name):
        block = engine.split('create function public.' + name + '(', 1)[1]
        return 'create function public.' + name + '(' + block.split('end $$;', 1)[0] + 'end $$;'
    yield (HERE / 'fixture.sql').read_text()
    yield routine('scoring_typed_question_valid')
    yield routine('scoring_mixed_v2')
    yield (HERE.parent / 'app96/goals.sql').read_text()
    yield (HERE / 'candidate.sql').read_text()
    for j in (1,2):
        yield f"insert into auth.users values('{UUID(int=j)}');"
    yield f"insert into app96_private.qa values('{UUID(int=1)}');"
    for key in sorted({x['answer_key_version_id'] for x in tags}):
        t = next(x for x in tags if x['answer_key_version_id']==key)
        exam, subject = t['exam_id'], t['subject']
        k = keys[exam,subject]
        assert k['id']==key and t['exam_subject_id']==k['exam_subject_id']
        month = int(pairs[exam,subject]['question']['exam_month'])
        es=k['exam_subject_id']
        yield f"""insert into public.content_items values('{exam}','m{month}','2024년 {month}월 고1 학력평가',true) on conflict do nothing;
        insert into public.exam_subjects values('{es}','{exam}',true);
        insert into public.resources values('{t["paper_id"]}','{exam}','{es}',true,'question'),
        ('{t["solution_id"]}','{exam}','{es}',true,'answer_explanation');
        insert into public.mock_exam_scoring_availability_v4 values('{key}','{es}','공통','scoring_available');"""
        for q in questions[key].values():
            accepted = 'array[' + ','.join(map(str,q['accepted_answers'])) + ']::smallint[]'
            yield f"""insert into public.exam_questions values('{q['question_id']}','{key}',{q['question_number']},
             {q['points']},{accepted},'{q['answer_type']}',{q['all_credit']});"""
        if subject=='수학' and month in (6,10):
            for attempt in ([6,7] if month==6 else [10]):
                a = UUID(int=attempt)
                yield f"""insert into public.mock_exam_attempts values('{a}','{UUID(int=1)}','{es}',
                  '2024-{attempt:02}-15','{key}',{k['question_count']});
                insert into public.mock_exam_answers select '{a}',question_id,
                 case when question_number=2 then null else 1 end,question_number>3,points,
                 case when question_number>3 then points else 0 end from public.exam_questions
                 where answer_key_version_id='{key}';"""
    yield seed()
    yield (HERE / 'checks.sql').read_text()


def run():
    with tempfile.TemporaryDirectory(prefix='m9-') as d:
        env = {'PATH':os.environ['PATH'],'LC_ALL':'C'}
        def pg(*args, **kw):
            return subprocess.run(args, check=True, env=env, text=True, **kw)
        pg('initdb','-D',d,'-U','localqa','-A','trust','-E','UTF8',stdout=subprocess.DEVNULL)
        pg('pg_ctl','-D',d,'-l',d+'/log','-o',f"-k {d} -h ''",'-w','start',stdout=subprocess.DEVNULL)
        try:
            resp = pg('psql','-XqAt','-h',d,'-U','localqa','-d','postgres','-v','ON_ERROR_STOP=1',
                      input='\n'.join(fixture()),stdout=subprocess.PIPE).stdout
            payload = json.loads(resp.splitlines()[-1])
            assert payload['tests']==2 and payload['total']==60 and payload['coverage']>0
            print('PASS',payload['tests'],payload['covered'],len(payload['groups']))
            if len(sys.argv)>1:
                dest = Path(sys.argv[1]).resolve()
                if ROOT in dest.parents or dest.exists():
                    raise ValueError('new external path required')
                dest.write_text(json.dumps(payload,ensure_ascii=False))
        finally:
            pg('pg_ctl','-D',d,'-m','fast','-w','stop',stdout=subprocess.DEVNULL)


if __name__=='__main__':
    os.umask(0o077)
    run()
