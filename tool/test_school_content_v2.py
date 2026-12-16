from copy import deepcopy
from io import BytesIO
import base64,json,time,unittest
from uuid import uuid4
from urllib.error import URLError
from pathlib import Path
from unittest.mock import patch

from tool.essay_lab.school_content_v2 import *
from tool.essay_lab.school_model_v2 import *
from tool.essay_lab.school_generation_v2 import *
from tool.essay_lab.school_pdf_v2 import render_paper
from tool.essay_lab.live_worker import Unknown

class MultiContentTests(unittest.TestCase):
    def test_inline_presentation_and_unsafe_commands(self):
        self.assertEqual(inline_math(r'\(\frac{1}{2}\)'),r'\frac{1}{2}')
        self.assertEqual(inline_math('$x^2$'),'x^2')
        self.assertEqual(inline_math(r'\tfrac{1}{2}\le x\ge\dfrac{2}{3}'),
                         r'\frac{1}{2}\leq x\geq\frac{2}{3}')
        for expr in (r'\lebad',r'\tfracevil',r'\input{secret}',r'\begin{array}',r'$x$y$',r'\href{x}'):
            with self.assertRaises(Invalid): inline_math(expr)

    def setUp(self):self.sources=fixture_sources();self.paper=authored_paper(self.sources)
    def test_five_subject_typed_analysis_objective_question_answer_explanation(self):
        self.assertEqual(len(self.paper['items']),10);self.assertEqual(len(self.paper['analyses']),5)
        self.assertEqual({q['subject'] for q in self.paper['items']},set(SUBJECTS))
        status=validate_fixture_reference(self.paper,self.sources)
        self.assertEqual(status['model_semantic'],'not_run');self.assertFalse(status['publication_allowed'])
    def test_csat_unverified_rights_not_reused(self):
        self.assertTrue(all(s['provenance']['external_exam_used'] is False for s in self.sources))
        self.assertTrue(all(s['rights']['basis']=='independently_authored_fixture' for s in self.sources))
        for s in self.sources:self.assertEqual(s['sha256'],sha256(s['text'].encode()).hexdigest())
    def test_changed_answer_explanation_graph_or_passage_cannot_inherit_fixture_check(self):
        for change in [lambda p:p['items'][0].update(answer='2'),lambda p:p['items'][0]['explanation'][0].update(text='unsupported'),
                       lambda p:p['passages'][0]['blocks'][0].update(text='tampered'),lambda p:p['items'][8]['stem'][1]['graph']['points'][1].__setitem__(1,7)]:
            p=deepcopy(self.paper);change(p)
            with self.assertRaises(Invalid):validate_fixture_reference(p,self.sources)
    def test_structural_invalid_choices_passages_tables_graphs_and_math(self):
        invalids=[lambda p:p['items'][0]['choices'][1].update(text=p['items'][0]['choices'][0]['text']),
          lambda p:p['items'][0].update(passage_id='foreign'),lambda p:p['items'][6]['stem'][1]['table']['rows'][0].append('extra'),
          lambda p:p['items'][8]['stem'][1]['graph']['points'][1].__setitem__(1,float('nan')),
          lambda p:p['items'][4]['stem'][1].update(latex=r'\input{secret}'),lambda p:p['items'][9]['stem'][1].update(asset_id='https://private')]
        for mutate in invalids:
            p=deepcopy(self.paper);mutate(p)
            with self.assertRaises(Invalid):validate_paper(p,self.sources)
    def test_pdf_a4_pages_ko_fonts_formula_image_and_item_page_bindings(self):
        from pypdf import PdfReader
        for answers in [False,True]:
            out=render_paper(self.paper,self.sources,answers=answers);reader=PdfReader(BytesIO(out['bytes']))
            self.assertEqual(len(reader.pages),5);self.assertEqual(len(out['item_pages']),10)
            for number,page in enumerate(reader.pages,1):
                self.assertAlmostEqual(float(page.mediabox.width),595.2756,places=2)
                self.assertAlmostEqual(float(page.mediabox.height),841.8898,places=2)
                txt=page.extract_text();self.assertIn('레전드스터디',txt);self.assertIn(f'{number} / 5',txt)
                fonts=page['/Resources']['/Font'].get_object()
                self.assertTrue(any('/FontFile2' in f.get_object().get('/FontDescriptor',{}) for f in fonts.values()))
            if not answers:
                self.assertIn('공통 지문',reader.pages[0].extract_text())
                self.assertIn('위치(m)',reader.pages[4].extract_text())
                self.assertGreaterEqual(len(reader.pages[2].images),2)
                self.assertGreaterEqual(len(reader.pages[4].images),1)
                self.assertNotIn('정답 1',reader.pages[0].extract_text())
    def test_shared_worker_v2_api_and_app_web_same_job_result(self):
        s=SchoolGenerationMultiReviewService(isolated_fixture=True,owner='shared-user')
        catalog=s.dispatch('POST','/school-generation/v2/catalog',{});self.assertTrue(catalog['enabled'])
        source=catalog['sources'][2]
        payload=dict(request_id=str(uuid4()),scope='authored_subject',difficulty='standard',count=2,sources=[dict(id=source['id'],revision=1,content_revision=2,rights_revision=1,sha256=source['sha256'])])
        job=s.dispatch('POST','/school-generation/v2/jobs',payload)
        self.assertEqual(s.submit('shared-user',payload)['id'],job['id'])
        self.assertEqual(s.run('shared-user',job['id'])['state'],'completed')
        app=s.result('shared-user',job['id']);web=s.dispatch('POST',f"/school-generation/v2/jobs/{job['id']}/result",{})
        self.assertEqual(app,web);self.assertEqual(app['validation']['model_semantic'],'not_run')
        self.assertEqual(len(app['content']['items']),2)
        self.assertIs(SchoolContentWorker.execution_steps,Worker.execution_steps)
        with self.assertRaises(Invalid):s.result('other-user',job['id'])
        s.sources[source['id']]['rights']['generation']=False
        with self.assertRaises(Invalid):s.result('shared-user',job['id'])
    def test_renderer_failure_no_result_and_bounded_existing_retry(self):
        s=SchoolGenerationMultiReviewService(isolated_fixture=True);source=list(s.sources.values())[0]
        p=dict(request_id=str(uuid4()),scope='authored_subject',difficulty='standard',count=1,sources=[dict(id=source['id'],revision=1,content_revision=2,rights_revision=1,sha256=source['sha256'])])
        job=s.submit(s.owner,p)
        with patch.object(s,'render',side_effect=ValueError('render')):
            with self.assertRaisesRegex(Invalid,'PDF_RENDER_FAILED'):s.run(s.owner,job['id'])
        self.assertEqual(s.status(s.owner,job['id'])['state'],'failed')
        with self.assertRaises(Invalid):s.result(s.owner,job['id'])

class ModelAdapterTests(unittest.TestCase):
    def setUp(self):
        self.sources=fixture_sources()[:1];self.paper=authored_paper(self.sources)
        self.value=dict(domain='school_exam',sources=self.sources,spec=dict(count=2))
        self.requests=[]
    def permit(self,**changes):return SchoolExecutionPermit(**(dict(approved=True,expires_at=time.time()+120,max_calls=20,budget_usd=5,source_hashes=frozenset(s['sha256'] for s in self.sources))|changes))
    def transport(self,model,output,unknown=False):
        def send(request,timeout):
            self.requests.append(json.loads(request.data))
            if unknown:raise URLError('synthetic timeout')
            return BytesIO(json.dumps(dict(status='completed',model=model,usage=dict(input_tokens=100,output_tokens=50,total_tokens=150),output=[dict(type='message',content=[dict(type='output_text',text=json.dumps(output))])])).encode())
        return send
    def provider(self,permit=None,**kwargs):
        return SchoolModelProvider(api_key='SYNTHETIC-TEST-KEY',model=GENERATOR,model_version=GENERATOR,
          permit=permit or self.permit(),transport=self.transport(GENERATOR,self.paper),**kwargs)
    def test_default_paid_gate_blocks_before_transport(self):
        p=self.provider(SchoolExecutionPermit())
        with self.assertRaisesRegex(Invalid,'PAID_EXECUTION_NOT_APPROVED'):p.evaluate(self.value)
        self.assertEqual(self.requests,[])
    def test_mock_transport_uses_existing_responses_strict_json_no_tools_no_store(self):
        p=self.provider();p.evaluate(self.value);request=self.requests[0]
        self.assertFalse(request['store']);self.assertNotIn('tools',request)
        self.assertEqual(request['max_output_tokens'],4096);self.assertEqual(request['reasoning'],{'effort':'medium'})
        self.assertTrue(request['text']['format']['strict']);self.assertEqual(request['text']['format']['name'],'school_content_v2')
    def test_budget_includes_full_prompt_schema_envelope_and_protocol_allowance(self):
        permit=self.permit();p=self.provider(permit);p.evaluate(self.value)
        expected=((len(encoded(self.requests[0]))+4096)*2+4096*10)/1_000_000
        self.assertAlmostEqual(permit.reserved_usd,expected)
        old_input_only=(len(encoded(self.value))*2+4096*10)/1_000_000
        denied=self.permit(budget_usd=(expected+old_input_only)/2)
        with self.assertRaisesRegex(Invalid,'EXECUTION_BUDGET'):self.provider(denied).evaluate(self.value)
        self.assertEqual(len(self.requests),1)

    def test_expiry_rights_hash_and_budget_reject_before_call(self):
        for permit in [self.permit(expires_at=0),self.permit(source_hashes=frozenset({'bad'})),self.permit(budget_usd=0),self.permit(max_calls=0),self.permit(max_input_bytes=1)]:
            with self.assertRaises(Invalid):self.provider(permit).evaluate(self.value)
        self.assertEqual(self.requests,[])
    def test_ambiguous_transport_retains_reservation_no_auto_retry(self):
        permit=self.permit(max_calls=1)
        p=SchoolModelProvider(api_key='TEST',model=GENERATOR,model_version=GENERATOR,permit=permit,transport=self.transport(GENERATOR,self.paper,unknown=True))
        with self.assertRaises(Unknown):p.evaluate(self.value)
        with self.assertRaisesRegex(Invalid,'EXECUTION_BUDGET'):p.evaluate(self.value)
        self.assertEqual(len(self.requests),1);self.assertGreater(permit.reserved_usd,0)
    def test_model_identity_mismatch_rejected(self):
        p=SchoolModelProvider(api_key='TEST',model=GENERATOR,model_version='different-version',permit=self.permit(),transport=self.transport(GENERATOR,self.paper))
        with self.assertRaisesRegex(Invalid,'RESPONSE_IDENTITY_MISMATCH'):p.evaluate(self.value)
    def assessment(self,decision='pass'):
        return dict(items=[dict(item_id=q['id'],independent_answer=q['answer'],checks={k:dict(verdict=decision,reason='Synthetic transport evidence only; no actual model executed.') for k in CHECKS}) for q in self.paper['items']])
    def reviewer(self,assessment):
        p=SchoolModelProvider(api_key='TEST',model=REVIEWER,model_version=REVIEWER,permit=self.permit(),transport=self.transport(REVIEWER,assessment),review=True)
        audits=[]
        return SchoolSemanticReview(p,generation_model=GENERATOR,signing_key=b'SYNTHETIC-REVIEW-KEY-NOT-DEPLOYED-123',audit=audits.append),audits
    def test_independent_mock_review_signature_and_exact_candidate_binding(self):
        r,audits=self.reviewer(self.assessment());receipt=r('job',self.value,self.paper)
        self.assertEqual(r.verify(receipt,'job',self.value,self.paper)['model_semantic'],'passed')
        self.assertEqual(len(audits),1);self.assertNotIn('raw_response',audits[0])
        candidate=deepcopy(self.paper);candidate['items'][0]['answer']='2'
        with self.assertRaises(Invalid):r.verify(receipt,'job',self.value,candidate)
        receipt['signature']='forged'
        with self.assertRaises(Invalid):r.verify(receipt,'job',self.value,self.paper)
    def test_uncertain_or_wrong_independent_answer_does_not_pass_but_usage_recorded(self):
        for assessed in [self.assessment('uncertain'),self.assessment('fail')]:
            r,audits=self.reviewer(assessed)
            with self.assertRaises(Invalid):r('job',self.value,self.paper)
            self.assertEqual(len(audits),1)
        assessed=self.assessment();assessed['items'][0]['independent_answer']='2';r,_=self.reviewer(assessed)
        with self.assertRaisesRegex(Invalid,'INDEPENDENT_ANSWER_MISMATCH'):r('job',self.value,self.paper)
    def test_same_model_is_not_independent_and_prepared_worker_default_denied(self):
        p=SchoolModelProvider(api_key='TEST',model=GENERATOR,model_version=GENERATOR,permit=self.permit(),transport=self.transport(GENERATOR,{}),review=True)
        with self.assertRaises(Invalid):SchoolSemanticReview(p,generation_model=GENERATOR,signing_key=b'x'*32,audit=lambda _:None)
        w=PreparedSchoolModelWorker(None,self.provider(),{},None,None,None,None)
        with self.assertRaises(Invalid):w.authorize('job')
    def test_price_budget_per_item_assumption_arithmetic(self):
        budget=budget_proposal();self.assertEqual(budget['per_item_usd'],0.184);self.assertEqual(budget['estimated_total_usd'],1.84)
        self.assertEqual(budget['executed_paid_calls'],0);self.assertIn('PER_ITEM',budget['token_assumption'])

if __name__=='__main__':unittest.main()
