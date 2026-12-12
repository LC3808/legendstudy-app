from dataclasses import replace
import base64
import copy
import json
from pathlib import Path
import unittest
from uuid import uuid4
from tool.essay_lab.school_generation import *


def payload(service):
    return dict(request_id=str(uuid4()), scope='linear_equation', difficulty='standard', count=3,
                sources=[dict(id=s['id'], revision=s['revision'], content_revision=s['content_revision'],
                              rights_revision=s['rights']['revision'], sha256=s['sha256']) for s in service.sources.values()])


class SchoolGenerationTests(unittest.TestCase):
    def setUp(self): self.s = SchoolGenerationReviewService(isolated_fixture=True)
    def job(self): return self.s.submit(self.s.owner, payload(self.s))['id']
    def test_requires_explicit_isolated_scope(self):
        with self.assertRaises(Invalid): SchoolGenerationReviewService()
    def test_shared_worker_and_pdf_pair(self):
        self.assertTrue(issubclass(SchoolGenerationWorker, Worker))
        self.assertIs(SchoolGenerationWorker.execution_steps, Worker.execution_steps)
        j = self.job(); result = self.s.run(self.s.owner, j)
        self.assertEqual(result['history'], ['queued','running','validating','completed'])
        output = self.s.result(self.s.owner, j)
        self.assertEqual(len(output['items']),3)
        docs = output['documents']; self.assertNotEqual(docs[0]['sha256'], docs[1]['sha256'])
        for d in docs:
            raw=base64.b64decode(d['data_base64']); self.assertTrue(raw.startswith(b'%PDF-'))
            self.assertEqual(sha256(raw).hexdigest(),d['sha256'])
            self.assertEqual(len(raw), d['byte_size'])
        self.assertNotIn(b'Answer: x', base64.b64decode(docs[0]['data_base64']))
        self.assertIn(b'Answer: x', base64.b64decode(docs[1]['data_base64']))
        self.assertEqual(output['publication'],'private_review_only')
        self.assertIsNone(self.s.jobs[j]['usage']['p_cost_amount'])
        self.s.run(self.s.owner,j); self.assertEqual(self.s.provider.calls,1)
    def test_idempotent_enqueue_and_payload_mismatch(self):
        p=payload(self.s); a=self.s.submit(self.s.owner,p)
        self.assertEqual(a,self.s.submit(self.s.owner,p))
        p['count']=4
        with self.assertRaisesRegex(Invalid,'REQUEST_REUSED'): self.s.submit(self.s.owner,p)
    def test_owner_and_lease_fences(self):
        j=self.job()
        with self.assertRaises(Invalid): self.s.run('other',j)
        self.s.run(self.s.owner,j)
        with self.assertRaisesRegex(Invalid,'LEASE_FENCE'):
            self.s.rpc(self.s.owner,'school_generation_finalize_success',dict(self.s.jobs[j]['checkpoint'],p_token='forged'))
    def test_stale_source_ref_and_revocation_after_completion(self):
        p=payload(self.s); p['sources'][0]['revision']=2
        with self.assertRaisesRegex(Invalid,'SOURCE_CHANGED'): self.s.submit(self.s.owner,p)
        j=self.job(); self.s.run(self.s.owner,j)
        self.s.sources['synthetic-q1']['rights']['generation']=False
        with self.assertRaises(Invalid): self.s.result(self.s.owner,j)
        self.assertEqual(self.s.status(self.s.owner,j)['state'],'revoked')
        self.assertIsNone(self.s.jobs[j]['result'])
    def test_rights_checked_before_provider_and_count_bool_rejected(self):
        p=payload(self.s); p['count']=True
        with self.assertRaises(Invalid): self.s.submit(self.s.owner,p)
        self.s.sources['synthetic-q1']['rights']['generation']=False
        with self.assertRaises(Invalid): self.s.submit(self.s.owner,payload(self.s))
        self.assertEqual(self.s.provider.calls,0)
    def test_validation_failure_no_pdf_or_publication_and_bounded_retry(self):
        class Wrong(SyntheticSchoolProvider):
            def evaluate(self,v):
                r=super().evaluate(v); o=json.loads(r.raw); o['items'][0]['answer']=99
                return replace(r,raw=json.dumps(o))
        self.s=SchoolGenerationReviewService(isolated_fixture=True,provider=Wrong()); j=self.job()
        self.assertEqual(self.s.run(self.s.owner,j)['state'],'failed')
        self.assertIsNone(self.s.jobs[j]['result'])
        self.s.retry(self.s.owner,j); self.s.run(self.s.owner,j)
        with self.assertRaises(Invalid): self.s.retry(self.s.owner,j)
        with self.assertRaises(Invalid): self.s.result(self.s.owner,j)
    def test_explanation_independent_check(self):
        class Wrong(SyntheticSchoolProvider):
            def evaluate(self,v):
                r=super().evaluate(v); o=json.loads(r.raw); o['items'][0]['after_subtraction']=999
                return replace(r,raw=json.dumps(o))
        self.s=SchoolGenerationReviewService(isolated_fixture=True,provider=Wrong()); j=self.job()
        self.assertEqual(self.s.run(self.s.owner,j)['state'],'failed')
    def test_unknown_never_auto_retries(self):
        class Ambiguous(SyntheticSchoolProvider):
            def evaluate(self,v): self.calls+=1; raise Unknown()
        self.s=SchoolGenerationReviewService(isolated_fixture=True,provider=Ambiguous()); j=self.job()
        self.assertEqual(self.s.run(self.s.owner,j)['state'],'reconciling')
        self.assertEqual(self.s.status(self.s.owner,j)['provider_call_state'],'possible')
        self.s.run(self.s.owner,j); self.assertEqual(self.s.provider.calls,1)
        with self.assertRaises(Invalid): self.s.retry(self.s.owner,j)
    def test_binding_mismatch_no_provider_call(self):
        p=SyntheticSchoolProvider();p.binding=dict(BINDING,model='wrong')
        self.s=SchoolGenerationReviewService(isolated_fixture=True,provider=p);j=self.job()
        self.assertEqual(self.s.run(self.s.owner,j)['state'],'failed');self.assertEqual(p.calls,0)
        self.assertEqual(self.s.status(self.s.owner,j)['provider_call_state'],'not_started')
    def test_completion_replay_does_not_reinvoke_provider(self):
        j=self.job();self.s.run(self.s.owner,j)
        self.assertEqual(self.s.rpc(self.s.owner,'school_generation_finalize_success',self.s.jobs[j]['checkpoint']),j)
        self.assertEqual(self.s.provider.calls,1)
    def test_source_changes_during_provider_fence_finalization(self):
        service=self.s
        class Revoking(SyntheticSchoolProvider):
            def evaluate(self,v):
                result=super().evaluate(v);service.sources['synthetic-q1']['content_revision']=2;return result
        self.s.provider=Revoking();j=self.job()
        with self.assertRaisesRegex(Invalid,'SOURCE_CHANGED'):self.s.run(self.s.owner,j)
        self.assertEqual(self.s.status(self.s.owner,j)['state'],'revoked')
    def test_dispatch_rejects_unknown_routes_methods_and_injected_owner(self):
        for method,path,p in [('GET','/school-generation/catalog',{}),('POST','/anything',{}),('POST','/school-generation/catalog',{'owner':'other'})]:
            with self.assertRaises(Invalid):self.s.dispatch(method,path,p)

if __name__=='__main__':unittest.main()
