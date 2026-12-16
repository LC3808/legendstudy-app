"""Offline transport exercise. Only call from the disposable PostgreSQL journey."""
import json,time
from io import BytesIO
from worker import deliver,prepare_generation
from tool.essay_lab.school_content_v2 import _question,block
from tool.essay_lab.school_model_v2 import SchoolExecutionPermit,CHECKS


def exercise(db,job,check):
    objects={}
    calls=[]
    class Store:
        def from_(self,name):
            assert name=='school-exam-results'
            return self
        def upload(self,name,data,file_options):
            assert data.startswith(b'%PDF-') and name not in objects
            objects[name]=data
    def fake(req,timeout):
        body=json.loads(req.data)
        value=json.loads(body['input'])
        kind=body['text']['format']['name']
        calls.append(kind)
        if kind=='school_content_v2':
            src=value['sources'][-1]
            items=[]
            for n in range(1,value['spec']['count']+1):
                item=_question(src,n,'다음 방정식의 해는?',list(map(str,range(n,n+4))),1,
                    f'양변에서 3을 빼면 x는 {n}이다.','일차방정식',blocks=[block('math',latex=f'$x+3={n+3}$')])
                items.append(item)
            output=dict(schema_version=2,analyses=[dict(source_id=s['id'],source_sha256=s['sha256'],
                evaluated_skills=['일차방정식'],intent='이항') for s in value['sources']],passages=[],items=items)
        else:
            answers=[]
            for item in value['candidate']['items']:
                if kind=='school_content_blind_v2':
                    assert 'answer' not in item
                expected=int(item['stem'][1]['latex'].strip('$').split('=')[1])-3
                answer=next(c['id'] for c in item['choices'] if int(c['text'])==expected)
                row=dict(item_id=item['id'],independent_answer=answer)
                if kind=='school_content_blind_v2':
                    row.update(justification='Subtract three from both sides.',verdict='pass')
                else:
                    row.update(checks={k:dict(verdict='pass',reason='Local fixture transport only') for k in CHECKS})
                answers.append(row)
            output=dict(items=answers)
        return BytesIO(json.dumps(dict(status='completed',model=body['model'],usage=dict(input_tokens=100,output_tokens=50,total_tokens=150),output=[dict(type='message',content=[dict(type='output_text',text=json.dumps(output))])])).encode())
    with db.transaction():
        db.execute("update public.school_exam_jobs set status='queued',entitlement='fixture' where id=%s",(job,))
    spec=prepare_generation(db,job)['spec']
    permit=SchoolExecutionPermit(approved=True,expires_at=time.time()+120,max_calls=3,budget_usd=1,
        source_hashes=frozenset(s['sha256'] for s in spec['sources']))
    for _ in range(2):
        assert deliver(db,Store(),job,permit=permit,audit=lambda _:None,transport=fake)=='ready'
    check('mock generation, blind solve, review once',len(calls)==3 and 'school_content_blind_v2' in calls)
    check('two stored documents',len(objects)==2 and len(set(objects.values()))==2)
    check('analysis reuse',bool(prepare_generation(db,job)['spec']['sources'][0]['analysis']))
