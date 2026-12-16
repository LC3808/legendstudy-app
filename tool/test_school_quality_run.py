"""No paid calls: injected transport only, with real shared Worker and PDF renderer."""
import json,tempfile,time,unittest
from pathlib import Path
from copy import deepcopy
from io import BytesIO
from urllib.error import URLError
from unittest.mock import patch
from tool.essay_lab.school_quality_run import *
from tool.essay_lab.school_content_v2 import authored_paper
from tool.essay_lab.school_model_v2 import CHECKS
from tool.essay_lab.live_worker import Unknown

class QualityRunTests(unittest.TestCase):
    def test_internal_key_isolation(self):
        with patch.dict('os.environ', {'OPENAI_API_KEY': 'other', 'ESSAY_PILOT_OPENAI_API_KEY': 'essay'}, clear=True):
            with self.assertRaises(Invalid):
                internal_lab_key()
            with patch.dict('os.environ', {'INTERNAL_LAB_OPENAI_API_KEY': 'dedicated'}):
                self.assertEqual(internal_lab_key(), 'dedicated')

    def test_bounded_remaining_subjects(self):
        plan=execution_plan(['social','science'],2)
        self.assertEqual((plan['max_calls'],plan['total_questions'],plan['budget_usd']),(6,4,2))
        with self.assertRaises(Invalid):validate_approval(self.approval,plan)
        for subjects in ([],['math','math'],['unlisted']):
            with self.assertRaises(Invalid):execution_plan(subjects)
        with self.assertRaises(Invalid):execution_plan(['math'],6)
        plan=execution_plan(['math'],1)
        report=execute_quality_run(dict(self.approval,plan_sha256=digest(plan)),self.path,api_key='SYNTHETIC',transport=self.transport,synthetic_transport=True,subjects=['math'],budget=1)
        self.assertEqual((report['calls'],[x['subject'] for x in report['subjects']]),(3,['math']))

    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.path=Path(self.temp.name)/'run';self.calls=[];self.fail=None
        self.approval=dict(approved=True,approved_by='Owner',approval_reference='SYNTHETIC UNIT TEST ONLY',plan_sha256=digest(execution_plan()),expires_at=time.time()+120)
    def transport(self,request,timeout):
        body=json.loads(request.data);value=json.loads(body['input']);name=body['text']['format']['name'];self.calls.append((name,value))
        if self.fail=='unknown':raise URLError('synthetic')
        if name=='school_content_v2':
            output=authored_paper(value['sources'],count=value['spec']['count'])
        else:
            paper=authored_paper(value['package']['sources'],count=2)
            if name=='school_content_blind_v2':
                for item in value['candidate']['items']:
                    self.assertNotIn('answer',item);self.assertNotIn('explanation',item);self.assertNotIn('evidence',item)
                output=dict(items=[dict(item_id=q['id'],independent_answer=q['answer'],justification='Synthetic transport solution evidence.',verdict='uncertain' if self.fail=='blind_uncertain' else 'pass') for q in paper['items']])
                if self.fail=='blind_wrong':output['items'][0]['independent_answer']='2'
                if self.fail=='blind_coverage':output['items']=output['items'][:1]
            else:
                output=dict(items=[dict(item_id=q['id'],independent_answer=q['answer'],checks={k:dict(verdict='uncertain' if self.fail=='review_uncertain' else 'pass',reason='Synthetic transport evidence.') for k in CHECKS}) for q in paper['items']])
        return BytesIO(json.dumps(dict(status='completed',model=body['model'],usage=dict(input_tokens=100,output_tokens=50,total_tokens=150),output=[dict(type='message',content=[dict(type='output_text',text=json.dumps(output))])])).encode())
    def run_quality(self):return execute_quality_run(self.approval,self.path,api_key='SYNTHETIC',transport=self.transport,synthetic_transport=True)
    def test_plan_is_five_subjects_15_calls_10_questions_no_external_actions(self):
        plan=execution_plan();self.assertEqual(len(plan['subjects']),5);self.assertEqual(plan['max_calls'],15);self.assertEqual(plan['total_questions'],10);self.assertEqual(plan['cost']['total_estimate_usd'],2.72);self.assertFalse(plan['publication']);self.assertFalse(plan['automatic_retry'])
    def test_owner_approval_rejected_before_transport_and_output(self):
        for key,value in [('approved',False),('approved_by','agent'),('approval_reference',''),('plan_sha256','old'),('expires_at',0),('expires_at',time.time()+90000)]:
            with self.subTest(key=key):
                bad=deepcopy(self.approval);bad[key]=value
                with self.assertRaises(Invalid):execute_quality_run(bad,self.path,api_key='SYNTHETIC',transport=self.transport)
                self.assertFalse(self.path.exists());self.assertEqual(self.calls,[])
    def test_full_five_subject_worker_blind_review_pdf_no_live_quality_claim(self):
        report=self.run_quality();self.assertEqual(report['calls'],15);self.assertEqual(len(report['subjects']),5)
        self.assertTrue(all(s['state']=='completed' and s['model_semantic']=='mock_transport_only' for s in report['subjects']))
        self.assertEqual(len(list(self.path.glob('*.pdf'))),10);self.assertFalse(report['publication_allowed'])
        from pypdf import PdfReader
        for p in self.path.glob('*.pdf'):
            text=''.join(x.extract_text() for x in PdfReader(p).pages)
            self.assertIn('전문가',text);self.assertNotIn('모델 검증은 아직 실행',text)
        events=[json.loads(line) for line in (self.path/'audit.jsonl').read_text().splitlines()]
        self.assertEqual(sum(e.get('component')=='school_blind_solve' for e in events),5)
    def test_run_directory_prevents_duplicate_calls(self):
        self.path.mkdir()
        with self.assertRaises(FileExistsError):self.run_quality()
        self.assertEqual(self.calls,[])
    def test_unknown_retains_reservation_and_stops_all_remaining_subjects(self):
        self.fail='unknown';report=self.run_quality();self.assertEqual(report['calls'],1);self.assertGreater(report['reserved_usd'],0)
        self.assertEqual(report['subjects'][0]['state'],'reconciling');self.assertEqual(list(self.path.glob('*.pdf')),[])
    def test_blind_uncertain_coverage_and_disagreement_exclude_pdf(self):
        for failure in ['blind_uncertain','blind_coverage','blind_wrong']:
            with self.subTest(failure=failure):
                self.path=Path(self.temp.name)/failure;self.fail=failure;report=self.run_quality()
                self.assertEqual(report['subjects'][0]['state'],'failed');self.assertEqual(list(self.path.glob('*.pdf')),[])
                self.assertLessEqual(report['calls'],3)
    def test_review_uncertain_excludes_pdf_after_blind_pass(self):
        self.fail='review_uncertain';report=self.run_quality();self.assertEqual(report['calls'],3);self.assertEqual(report['subjects'][0]['state'],'failed');self.assertEqual(list(self.path.glob('*.pdf')),[])
    def test_pdf_failure_stops_remaining_subjects_with_private_report(self):
        with patch('tool.essay_lab.school_quality_run.render_paper',side_effect=RuntimeError('synthetic renderer failure')):
            with self.assertRaisesRegex(Invalid,'PDF_RENDER_FAILED'):self.run_quality()
        report=json.loads((self.path/'report.json').read_text());self.assertEqual(report['calls'],3);self.assertEqual(list(self.path.glob('*.pdf')),[])
    def test_default_cli_plan_never_reads_key_or_network(self):
        from io import StringIO
        with patch('sys.argv',['quality','--plan']),patch.dict('os.environ',{},clear=True),patch('tool.essay_lab.school_quality_run.execute_quality_run',side_effect=AssertionError('network')),patch('sys.stdout',new_callable=StringIO) as out:
            main();self.assertFalse(json.loads(out.getvalue())['approval_template']['approved'])
    def test_command_consumed_approval_refuses_network(self):
        approval=Path(self.temp.name)/'approval.json';approval.write_text(json.dumps(self.approval));Path(str(approval)+'.consumed').write_text('used')
        with patch('sys.argv',['quality','--approval',str(approval),'--output',str(self.path)]),patch.dict('os.environ',{'INTERNAL_LAB_OPENAI_API_KEY':'SYNTHETIC'}),patch('tool.essay_lab.school_quality_run.execute_quality_run',side_effect=AssertionError('network')):
            with self.assertRaises(FileExistsError):main()

if __name__=='__main__':unittest.main()
