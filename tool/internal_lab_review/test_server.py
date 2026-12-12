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
    def test_review_token_required(self): self.assertEqual(self.call('internal_grade_list',token='')[0],403)
    def test_external_origin_denied(self): self.assertEqual(self.call('internal_grade_list',origin='https://example.com')[0],403)
    def test_loopback_browser_allowed(self): self.assertEqual(self.call('internal_grade_list',origin='http://localhost:9080')[0],200)
    def test_unknown_rpc_denied(self): self.assertEqual(self.call('delete_users')[0],400)
    def test_extra_arguments_denied(self): self.assertEqual(self.call('internal_grade_list',{'user_id':'fake'})[0],400)
    def test_id_injection_denied(self): self.assertEqual(self.call('internal_grade_remove',{'p_id':"'; drop table auth.users;--",'p_expected':1,'p_request':str(uuid.uuid4())})[0],400)

if __name__=='__main__': unittest.main()
