import json
import threading
import unittest
import urllib.error
import urllib.request
import uuid
from http.server import ThreadingHTTPServer
from server import synthetic_database, handler, TOKEN

class ReviewServerTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.context = synthetic_database()
        cls.sql = cls.context.__enter__()
        cls.server = ThreadingHTTPServer(('127.0.0.1', 0), handler(cls.sql))
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown(); cls.server.server_close(); cls.thread.join()
        cls.context.__exit__(None, None, None)
    def call(self, name, params=None, token=TOKEN, origin=None):
        headers={'Content-Type':'application/json','X-Lab-Review':token}
        if origin: headers['Origin']=origin
        request=urllib.request.Request(f'http://127.0.0.1:{self.server.server_port}/rpc/{name}',data=json.dumps(params or {}).encode(),headers=headers)
        try:
            with urllib.request.urlopen(request,timeout=10) as response: return response.status,json.load(response)
        except urllib.error.HTTPError as response: return response.code,json.load(response)
    def test_admissions_real_sql_goal_and_rule_flow(self):
        c=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,school_office='SYNTHETIC',school_code='SYNTHETIC-01',curriculum='2022')
        v=dict(subject_name='합성 국어',subject_group='국어',category='common',scheme='rank5',credits=3,rank_grade=2,achievement='B',assessment_scheme_revision=2)
        course=dict(p_id=str(uuid.uuid4()),p_expected=0,p_request=str(uuid.uuid4()),p_context=c,p_values=v)
        status,saved=self.call('internal_grade_save',course);self.assertEqual(status,200,saved)
        catalog=self.call('internal_admissions_catalog')[1]
        seoul=next(x for x in catalog if x['campus']=='서울' and x['university_name']=='연세대학교')
        goal=dict(p_id=str(uuid.uuid4()),p_expected=0,p_request=str(uuid.uuid4()),p_catalog_id=seoul['id'])
        status,g=self.call('internal_admissions_goal_save',goal);self.assertEqual(status,200,g)
        self.assertEqual(self.call('internal_admissions_goal_save',goal),(200,g))
        before=self.call('internal_grade_list')
        params=dict(p_catalog_id=seoul['id'],p_scenario={'next_semester':{'context':{'academic_year':2026,'grade':2,'semester':2},'courses':[dict(v,credits='3',rank_grade=1,achievement='A')]}},p_csat={'source_kind':'scenario','areas':{'korean':1,'math':1,'english':1,'history':1}})
        params['p_scenario']['next_semester']['courses'][0].pop('assessment_scheme_revision')
        status,analysis=self.call('internal_admissions_analyze',params);self.assertEqual(status,200,analysis)
        self.assertEqual(analysis['actual']['components']['grade_a']['value'],'90')
        self.assertEqual(analysis['scenario']['components']['grade_a']['value'],'95')
        self.assertEqual(analysis['actual']['csat']['status'],'met')
        self.assertEqual(before,self.call('internal_grade_list'))
        self.assertEqual(self.call('internal_admissions_goal_list')[1][0]['catalog_id'],seoul['id'])
        self.assertEqual(self.call('internal_admissions_goal_remove',dict(p_id=goal['p_id'],p_expected=1,p_request=str(uuid.uuid4()))),(200,None))
        self.call('internal_grade_remove',dict(p_id=course['p_id'],p_expected=1,p_request=str(uuid.uuid4())))

    def test_scenario_persists_across_http_clients_without_grade_writes(self):
        catalog=self.call('internal_admissions_catalog')[1][0]
        goal=dict(p_id=str(uuid.uuid4()),p_expected=0,p_request=str(uuid.uuid4()),p_catalog_id=catalog['id'])
        self.assertEqual(self.call('internal_admissions_goal_save',goal)[0],200)
        before=self.call('internal_grade_list')
        request=dict(p_id=str(uuid.uuid4()),p_expected=0,p_request=str(uuid.uuid4()),p_catalog_id=catalog['id'],
                     p_payload=dict(title='합성 목표',scenario=None,csat=dict(source_kind='scenario',areas=dict(korean=2,math=2,english=2,history=2))))
        status,saved=self.call('internal_admissions_scenario_save',request)
        self.assertEqual(status,200,saved)
        self.assertEqual(saved['revision'],1)
        self.assertEqual(self.call('internal_admissions_scenario_save',request),(200,saved))
        self.assertEqual(self.call('internal_admissions_scenario_list',dict(p_catalog_id=catalog['id'])),(200,[saved]))
        self.assertEqual(self.call('internal_admissions_scenario_save',dict(request,p_request=str(uuid.uuid4())))[0],409)
        corrected=dict(request,p_expected=1,p_request=str(uuid.uuid4()),p_payload=dict(request['p_payload'],title='수정된 합성 목표'))
        status,changed=self.call('internal_admissions_scenario_save',corrected)
        self.assertEqual(status,200,changed);self.assertEqual(changed['revision'],2)
        self.assertEqual(before,self.call('internal_grade_list'))
        self.assertEqual(self.call('internal_admissions_scenario_remove',dict(p_id=request['p_id'],p_expected=2,p_request=str(uuid.uuid4()))),(200,None))
        self.assertEqual(self.call('internal_admissions_scenario_list',dict(p_catalog_id=catalog['id'])),(200,[]))
        self.call('internal_admissions_goal_remove',dict(p_id=goal['p_id'],p_expected=1,p_request=str(uuid.uuid4())))

    def test_generation_http_two_documents_and_idempotent_job(self):
        import base64
        import hashlib
        def call(path, params):
            request=urllib.request.Request(f'http://127.0.0.1:{self.server.server_port}/school-generation/{path}',
                data=json.dumps(params).encode(),headers={'Content-Type':'application/json','X-Lab-Review':TOKEN})
            with urllib.request.urlopen(request,timeout=10) as response:return json.load(response)
        catalog=call('catalog',{})
        source=catalog['sources'][0]
        payload=dict(request_id=str(uuid.uuid4()),sources=[dict(id=source['id'],revision=source['revision'],
            content_revision=source['content_revision'],rights_revision=source['rights']['revision'],sha256=source['sha256'])],
            scope='linear_equation',difficulty='standard',count=3)
        queued=call('jobs',payload)
        self.assertEqual(call('jobs',payload),queued)
        self.assertEqual(call('jobs/'+queued['id']+'/run',{})['state'],'completed')
        result=call('jobs/'+queued['id']+'/result',{})
        self.assertEqual(len(result['documents']),2)
        self.assertEqual(len({d['role'] for d in result['documents']}),2)
        for document in result['documents']:
            data=base64.b64decode(document['data_base64'])
            self.assertTrue(data.startswith(b'%PDF-'))
            self.assertEqual(hashlib.sha256(data).hexdigest(),document['sha256'])

    def test_multi_subject_http_uses_shared_job_and_separate_korean_pdfs(self):
        from tool.essay_lab.school_pdf_v2 import ready
        if not ready():
            self.skipTest('Isolated Korean PDF runtime is not installed')
        import base64
        import hashlib
        def call(path, params):
            request = urllib.request.Request(
                f'http://127.0.0.1:{self.server.server_port}/school-generation/v2/{path}',
                data=json.dumps(params).encode(),
                headers={'Content-Type': 'application/json', 'X-Lab-Review': TOKEN})
            with urllib.request.urlopen(request, timeout=30) as response:
                return json.load(response)
        catalog = call('catalog', {})
        self.assertEqual({s['subject'] for s in catalog['sources']},
                         {'국어', '영어', '수학', '사회', '과학'})
        source = next(s for s in catalog['sources'] if s['subject'] == '수학')
        request = dict(request_id=str(uuid.uuid4()), scope='authored_subject',
                       difficulty='standard', count=2, sources=[{
                           k: source[k] for k in ('id', 'revision', 'content_revision', 'sha256')
                       } | {'rights_revision': source['rights']['revision']}])
        job = call('jobs', request)
        self.assertEqual(call('jobs', request)['id'], job['id'])
        self.assertEqual(call('jobs/' + job['id'] + '/run', {})['state'], 'completed')
        # Distinct HTTP clients restore the same owner-scoped job and artifacts.
        app = call('jobs/' + job['id'] + '/result', {})
        web = call('jobs/' + job['id'] + '/result', {})
        self.assertEqual(app, web)
        self.assertEqual(app['review_status'], 'private_fixture_review')
        self.assertTrue(app['synthetic'])
        self.assertEqual({d['role'] for d in app['documents']},
                         {'question', 'answer_explanation'})
        for document in app['documents']:
            raw = base64.b64decode(document['data_base64'])
            self.assertTrue(raw.startswith(b'%PDF-'))
            self.assertEqual(hashlib.sha256(raw).hexdigest(), document['sha256'])
            self.assertGreaterEqual(document['page_count'], 1)

    def test_full_rpc_flow(self):
        context=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,school_office='SYNTHETIC',school_code='SYNTHETIC-01',curriculum='2022')
        values=dict(subject_name='합성 수학',subject_group='수학',scheme='rank5',credits=3,rank_grade=2)
        params=dict(p_id=str(uuid.uuid4()),p_expected=0,p_request=str(uuid.uuid4()),p_context=context,p_values=values)
        status,row=self.call('internal_grade_save',params);self.assertEqual(status,200);self.assertEqual(row['revision'],1)
        self.assertEqual(self.call('internal_grade_save',params),(200,row))
        status,metrics=self.call('internal_grade_metrics');self.assertEqual(status,200)
        self.assertEqual(next(x for x in metrics if x['group']=='overall')['average'],2)
        params['p_values']['rank_grade']=3
        self.assertEqual(self.call('internal_grade_save',params)[0],409)
        params.update(p_expected=1,p_request=str(uuid.uuid4()))
        self.assertEqual(self.call('internal_grade_save',params)[1]['revision'],2)
        status,rows=self.call('internal_grade_list');self.assertEqual(rows[0]['values']['rank_grade'],3)
        self.assertEqual(self.call('internal_grade_remove',dict(p_id=params['p_id'],p_expected=2,p_request=str(uuid.uuid4()))),(200,None))
        self.assertEqual(self.call('internal_grade_list'),(200,[]))
    def test_batch_atomic_flow(self):
        c=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,school_office='SYNTHETIC',school_code='SYNTHETIC-01',curriculum='2022')
        v=dict(subject_name='합성 일괄',subject_group='수학',scheme='rank5',credits=3,rank_grade=2)
        items=[dict(id=str(uuid.uuid4()),expected_revision=0,context=c,values=v) for _ in range(2)]
        request=dict(p_request=str(uuid.uuid4()),p_items=items)
        status,rows=self.call('internal_grade_save_batch',request)
        self.assertEqual(status,200);self.assertEqual(len(rows),2)
        self.assertEqual(self.call('internal_grade_save_batch',request),(200,rows))
        bad=dict(p_request=str(uuid.uuid4()),p_items=[dict(items[0],expected_revision=1),items[1]])
        self.assertEqual(self.call('internal_grade_save_batch',bad)[0],409)
        current=self.call('internal_grade_list')[1]
        self.assertTrue(all(next(r for r in current if r['id']==x['id'])['revision']==1 for x in items))
        for row in rows:
            self.assertEqual(self.call('internal_grade_remove',dict(p_id=row['id'],p_expected=1,p_request=str(uuid.uuid4()))),(200,None))
        self.assertEqual(self.call('internal_grade_save_batch',request)[1]['error'],'RECORD_DELETED')
    def test_draft_roundtrip_privacy_and_CAS(self):
        before=self.call('internal_grade_draft_get')[1]
        payload=dict(version=1,context={},rows=[dict(id=str(uuid.uuid4()),expected_revision=0,values={'subject_name':'합성 초안'})])
        params=dict(p_request=str(uuid.uuid4()),p_expected=before['revision'],p_payload=payload)
        status,saved=self.call('internal_grade_draft_save',params)
        self.assertEqual(status,200);self.assertEqual(saved['payload'],payload)
        self.assertEqual(self.call('internal_grade_draft_save',params),(200,saved))
        self.assertEqual(self.call('internal_grade_draft_get'),(200,saved))
        self.assertEqual(self.call('internal_grade_draft_save',dict(params,p_request=str(uuid.uuid4())))[0],409)
        private=dict(payload,photo='synthetic-base64')
        self.assertEqual(self.call('internal_grade_draft_save',dict(p_request=str(uuid.uuid4()),p_expected=saved['revision'],p_payload=private))[1]['error'],'DRAFT_PAYLOAD')
        status,deleted=self.call('internal_grade_draft_remove',dict(p_request=str(uuid.uuid4()),p_expected=saved['revision']))
        self.assertEqual(status,200);self.assertIsNone(deleted['payload'])
        self.assertEqual(self.call('internal_grade_draft_save',params)[1]['error'],'RECORD_DELETED')
    def test_batch_wrong_transport_type(self):
        self.assertEqual(self.call('internal_grade_save_batch',dict(p_request=str(uuid.uuid4()),p_items={}))[0],400)
    def test_review_token_required(self): self.assertEqual(self.call('internal_grade_list',token='')[0],403)
    def test_external_origin_denied(self): self.assertEqual(self.call('internal_grade_list',origin='https://example.com')[0],403)
    def test_loopback_browser_allowed(self): self.assertEqual(self.call('internal_grade_list',origin='http://localhost:9080')[0],200)
    def test_unknown_rpc_denied(self): self.assertEqual(self.call('delete_users')[0],400)
    def test_extra_arguments_denied(self): self.assertEqual(self.call('internal_grade_list',{'user_id':'fake'})[0],400)
    def test_id_injection_denied(self): self.assertEqual(self.call('internal_grade_remove',{'p_id':"'; drop table auth.users;--",'p_expected':1,'p_request':str(uuid.uuid4())})[0],400)

if __name__=='__main__': unittest.main()
