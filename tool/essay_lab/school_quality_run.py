"""Bounded, local-only 5-subject model QA. Default --plan never reads a key.
No production queue/RPC, publishing or automatic retry is installed.
Run: python -m tool.essay_lab.school_quality_run --plan
"""
import argparse,base64,json,os,secrets,time
from copy import deepcopy
from pathlib import Path
from uuid import uuid4
from .live_worker import require,digest,encoded,shape,Invalid
from .school_content_v2 import fixture_sources,validate_paper
from .school_generation_v2 import SchoolGenerationMultiReviewService,PreparedSchoolModelWorker
from .school_model_v2 import SchoolExecutionPermit,SchoolModelProvider,SchoolSemanticReview,SchoolBlindSolver,GENERATOR,REVIEWER,budget_proposal
from .school_pdf_v2 import render_paper,ready


def execution_plan(subjects=None, budget=5):
    sources=fixture_sources()
    if subjects is not None:
        by_code={s['subject_code']:s for s in sources}
        require(subjects and len(set(subjects))==len(subjects) and set(subjects)<=set(by_code),'INVALID_SUBJECTS')
        sources=[by_code[x] for x in subjects]
    require(0 < budget <= 5,'INVALID_BUDGET')
    n=len(sources)
    return dict(version=1,purpose='private_five_subject_quality_evaluation',generator=GENERATOR,reviewer=REVIEWER,
      subjects=[s['subject_code'] for s in sources],sources=[dict(id=s['id'],sha256=s['sha256'],revision=s['revision'],rights_revision=s['rights']['revision']) for s in sources],
      questions_per_subject=2,total_questions=2*n,max_calls=3*n,budget_usd=budget,output_tokens_per_call=4096,
      stages=['source_analysis_and_generation','blind_solve_without_answer_explanation','independent_eight_check_review','private_A4_PDF'],
      source_rights='independently_authored_fixture_only',publication=False,production_writes=False,automatic_retry=False,
      cost=dict(previous_two_stage_estimate_usd=1.84,blind_per_item_input_tokens=6000,blind_per_item_output_tokens=1000,blind_10_items_estimate_usd=0.88,total_estimate_usd=2.72,
        scope='per-item token scenario; 5 two-item jobs; estimate not invoice or vendor hard cap',price_source=budget_proposal()['source'],verified_on='2026-12-12'),
      source_code_hashes={p.name:digest(p.read_text()) for p in [Path(__file__),*sorted(Path(__file__).parent.glob('school_*v2.py')),Path(__file__).parent/'live_worker.py']})


def validate_approval(approval,plan,clock=time.time):
    shape(approval,'approved approved_by approval_reference plan_sha256 expires_at')
    require(approval['approved'] is True and approval['approved_by']=='Owner' and isinstance(approval['approval_reference'],str) and approval['approval_reference'].strip(),'OWNER_APPROVAL_REQUIRED')
    require(approval['plan_sha256']==digest(plan),'APPROVAL_PLAN_CHANGED')
    require(type(approval['expires_at']) in (int,float) and clock()<approval['expires_at']<=clock()+86400,'APPROVAL_EXPIRED')


class QualityRunService(SchoolGenerationMultiReviewService):
    """Reuses isolated school job/owner/source/lease adapter + existing Worker.
    This is an explicit local evaluation runner, never a production route.
    """
    def __init__(self,generator,reviewer,permit,path,expires):
        super().__init__(isolated_fixture=True,owner='local-owner-approved-quality')
        self.provider=generator;self.reviewer=reviewer;self.permit=permit;self.path=path;self.expires=expires;self.receipts={}
    def journal(self,event):
        with (self.path/'audit.jsonl').open('ab') as f:
            f.write(encoded(event)+b'\n');f.flush();os.fsync(f.fileno())
    def make_worker(self,owner,job):
        def receipt_sink(receipt):
            job['receipts'].append(deepcopy(receipt));self.journal(dict(job=job['id'],receipt=receipt))
        def checkpoint(args):
            job['checkpoint']=deepcopy(args)
            (self.path/(job['id']+'-checkpoint.json')).write_bytes(encoded(args))
        def review(e,v,o):
            receipt=self.reviewer(e,v,o);self.receipts[e]=deepcopy(receipt);self.journal(dict(job=e,semantic_receipt=receipt));return receipt
        return PreparedSchoolModelWorker(lambda n,a:self.rpc(owner,n,a),self.provider,{},self.reviewer,review,receipt_sink,checkpoint,
            isolated_fixture=True,authorized=True,job_id=job['id'],expires_at=self.expires)
    def validate_output(self,job,output):
        shape(output,'paper validation');paper=validate_paper(output['paper'],job['input']['spec']['sources'])
        require(len(paper['items'])==job['input']['spec']['count'],'ITEM_COUNT')
        value=dict(domain='school_exam',sources=job['input']['spec']['sources'],spec=job['input']['spec'])
        require(job['id'] in self.receipts,'SIGNED_REVIEW_REQUIRED')
        verified=self.reviewer.verify(self.receipts[job['id']],job['id'],value,paper)
        require(output['validation']==verified,'VALIDATION_REQUIRED')
    def render(self,job,output):
        docs=[]
        for answers in (False,True):
            pdf=render_paper(output['paper'],job['input']['spec']['sources'],answers=answers,validation_mode='model_reviewed')
            name=job['input']['spec']['sources'][0]['subject_code']+('-answers.pdf' if answers else '-questions.pdf')
            (self.path/name).write_bytes(pdf['bytes'])
            docs.append(dict(role='answer_explanation' if answers else 'question',name=name,sha256=pdf['sha256'],page_count=pdf['page_count']))
        return dict(content=output['paper'],validation=output['validation'],documents=docs,publication_allowed=False,human_review='PENDING')
    def retry(self,*args):raise Invalid('QUALITY_RETRY_DISABLED')


def execute_quality_run(approval,path,*,api_key,transport=None,synthetic_transport=False,subjects=None,budget=5):
    plan=execution_plan(subjects,budget);validate_approval(approval,plan);require(ready(),'PDF_RUNTIME_UNAVAILABLE')
    path=Path(path);path.mkdir(mode=0o700,parents=False,exist_ok=False)
    (path/'plan.json').write_bytes(encoded(plan));(path/'approval.json').write_bytes(encoded(approval))
    audit=lambda event:service.journal(event)
    class JournalPermit(SchoolExecutionPermit):
        def reserve(self,*args,**kwargs):
            amount=super().reserve(*args,**kwargs)
            audit(dict(component='before_provider_call',model=args[0],calls=self.calls,reserved_usd=self.reserved_usd,reservation_usd=amount))
            return amount
    by_code={s['subject_code']:s for s in fixture_sources()}
    sources=[by_code[x] for x in plan['subjects']]
    permit=JournalPermit(approved=True,expires_at=approval['expires_at'],max_calls=plan['max_calls'],budget_usd=plan['budget_usd'],source_hashes=frozenset(s['sha256'] for s in sources))
    kwargs=dict(api_key=api_key,permit=permit,transport=transport)
    generator=SchoolModelProvider(model=GENERATOR,model_version=GENERATOR,**kwargs)
    blind=SchoolBlindSolver(SchoolModelProvider(model=REVIEWER,model_version=REVIEWER,review=True,blind=True,**kwargs),audit)
    reviewer=SchoolSemanticReview(SchoolModelProvider(model=REVIEWER,model_version=REVIEWER,review=True,**kwargs),generation_model=GENERATOR,signing_key=secrets.token_bytes(32),audit=audit,blind_solver=blind)
    service=QualityRunService(generator,reviewer,permit,path,approval['expires_at'])
    report=dict(plan_sha256=digest(plan),mode='synthetic_transport_test' if synthetic_transport else 'paid_model_evaluation',subjects=[],calls=0,publication_allowed=False)
    try:
        for source in sources:
            ref=dict(id=source['id'],revision=source['revision'],content_revision=source['content_revision'],rights_revision=source['rights']['revision'],sha256=source['sha256'])
            job=service.submit(service.owner,dict(request_id=str(uuid4()),sources=[ref],scope='authored_subject',difficulty='standard',count=2))
            service.journal(dict(stage='before_job',job=job['id'],subject=source['subject_code'],calls=permit.calls,reserved_usd=permit.reserved_usd))
            status=service.run(service.owner,job['id'])
            entry=dict(subject=source['subject_code'],state=status['state'],model_semantic='not_passed')
            if status['state']=='completed':
                result=service.result(service.owner,job['id']);entry.update(model_semantic='mock_transport_only' if synthetic_transport else 'passed',documents=result['documents'])
                (path/(source['subject_code']+'-result.json')).write_bytes(encoded(result))
            report['subjects'].append(entry)
            if status['state']!='completed':break
    finally:
        report.update(calls=permit.calls,reserved_usd=permit.reserved_usd)
        (path/'report.json').write_bytes(encoded(report))
    return report


def internal_lab_key():
    # Local QA and hosted runners share one dedicated credential name.
    # Never read a general OpenAI key or an essay-worker binding.
    value = os.environ.get('INTERNAL_LAB_OPENAI_API_KEY', '').strip()
    require(bool(value) and not any(c.isspace() for c in value), 'INTERNAL_LAB_API_KEY_REQUIRED')
    return value


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--plan',action='store_true');parser.add_argument('--approval');parser.add_argument('--output')
    parser.add_argument('--subjects',nargs='+',help='Explicit private QA scope, requires a matching approval hash')
    parser.add_argument('--budget',type=float,default=5)
    args=parser.parse_args()
    plan=execution_plan(args.subjects,args.budget)
    if args.plan or not args.approval:
        print(json.dumps(dict(plan=plan,plan_sha256=digest(plan),approval_template=dict(approved=False,approved_by='Owner',approval_reference='',plan_sha256=digest(plan),expires_at=0)),ensure_ascii=False,indent=2));return
    require(bool(args.output),'OUTPUT_REQUIRED');approval=json.loads(Path(args.approval).read_text());validate_approval(approval,plan)
    require(ready(),'PDF_RUNTIME_UNAVAILABLE');key=internal_lab_key()
    # Consume one exact approval once, before any external request. Unknown never replays.
    with Path(args.approval+'.consumed').open('x') as f:f.write(digest(plan))
    report=execute_quality_run(approval,args.output,api_key=key,subjects=args.subjects,budget=args.budget)
    print(json.dumps(report,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
