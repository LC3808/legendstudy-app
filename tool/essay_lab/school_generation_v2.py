"""Multi-subject adapter atop the same Worker + isolated review RPC fixture.
The real model classes are prepared separately, never enabled by this service.
"""
from copy import deepcopy
from hashlib import sha256
import base64,json
from uuid import UUID

from .live_worker import Worker,ProviderResult,require,shape,Invalid,digest,strict_json
from .school_generation import SchoolGenerationReviewService
from .school_content_v2 import fixture_sources,authored_paper,validate_paper,validate_fixture_reference,CHECKER
from .school_pdf_v2 import render_paper,ready

BINDING=dict(policy_version='school-authored-v2',provider='synthetic',model='authored-five-subject',model_version='2',prompt_version='school-application-v2',contract_version='school-content-v2')

class AuthoredProvider:
    synthetic_only=True
    binding=BINDING
    calls=0
    def evaluate(self,value):
        self.calls+=1
        paper=authored_paper(value['sources'],count=value['spec']['count'])
        return ProviderResult(json.dumps(paper,ensure_ascii=False),'synthetic','authored-five-subject',None,None,0,None,'2')

class FixtureReviewer:
    def verify(self,receipt,evaluation,value,out):
        require(receipt==dict(job=evaluation,input=digest(value),output=digest(out),checker=CHECKER),'REVIEW_BINDING')
        return validate_fixture_reference(out,value['sources'])

class SchoolContentWorker(Worker):
    def rpc_name(self,action):return 'school_generation_'+action
    def bind_claim(self,claim):
        require(claim['provider_binding']==claim['input']['provider_binding']==self.provider.binding,'ADAPTER_BINDING_MISMATCH')
        return self.provider.binding
    def prepare_input(self,claim):
        value=deepcopy(claim['input']);sources=value['spec']['sources']
        require(value['domain']=='school_exam' and all(s['rights']['generation'] for s in sources),'SOURCE_RIGHTS')
        return dict(domain='school_exam',sources=sources,spec=value['spec'])
    def parse_output(self,raw,claim):
        paper=validate_paper(strict_json(raw),claim['input']['spec']['sources'])
        require(len(paper['items'])==claim['input']['spec']['count'],'ITEM_COUNT')
        return paper
    def build_output(self,out,local):return dict(paper=out,validation=local)

class SchoolGenerationMultiReviewService(SchoolGenerationReviewService):
    def __init__(self,*,isolated_fixture=False,owner='synthetic-owner',provider=None):
        super().__init__(isolated_fixture=isolated_fixture,owner=owner,provider=provider or AuthoredProvider())
        self.sources={s['id']:s for s in fixture_sources()}
    def dispatch(self,method,path,payload):
        if path.startswith('/school-generation/v2/'):
            path=path.replace('/school-generation/v2/','/school-generation/',1)
        if path=='/school-generation/catalog':
            require(method=='POST','INVALID_REQUEST');shape(payload,'')
            return dict(enabled=ready(),synthetic=True,production_ready=False,domain='school_exam',content_contract='school-content-v2',
                        model_semantic='not_run',sources=deepcopy(list(self.sources.values())))
        require(ready(),'PDF_RUNTIME_UNAVAILABLE')
        return super().dispatch(method,path,payload)
    def validate_spec(self,payload):
        shape(payload,'request_id sources scope difficulty count')
        try:UUID(payload['request_id'])
        except (ValueError,TypeError,AttributeError):raise Invalid('REQUEST_ID') from None
        require(payload['scope']=='authored_subject' and payload['difficulty']=='standard','SPEC')
        require(type(payload['count']) is int and 1<=payload['count']<=2,'COUNT')
        require(isinstance(payload['sources'],list) and len(payload['sources'])==1,'SOURCES')
    def make_worker(self,owner,job):
        return SchoolContentWorker(lambda n,a:self.rpc(owner,n,a),self.provider,{},FixtureReviewer(),
            lambda e,v,o:dict(job=e,input=digest(v),output=digest(o),checker=CHECKER),
            lambda receipt:job['receipts'].append(deepcopy(receipt)),lambda a:job.update(checkpoint=deepcopy(a)),isolated_fixture=True)
    def validate_output(self,job,output):
        shape(output,'paper validation')
        expected=validate_fixture_reference(output['paper'],job['input']['spec']['sources'])
        require(output['validation']==expected and len(output['paper']['items'])==job['input']['spec']['count'],'VALIDATION_REQUIRED')
    def render(self,job,output):
        paper=output['paper'];sources=job['input']['spec']['sources'];docs=[];rendered=[]
        for answers in (False,True):
            pdf=render_paper(paper,sources,answers=answers);rendered.append(pdf);raw=pdf['bytes']
            docs.append(dict(role='answer_explanation' if answers else 'question',name='독립제작-정답해설.pdf' if answers else '독립제작-문제지.pdf',
                             mime='application/pdf',sha256=pdf['sha256'],byte_size=len(raw),page_count=pdf['page_count'],data_base64=base64.b64encode(raw).decode()))
        refs={s['id']:s for s in sources}
        return dict(domain='school_exam',schema_version=1,content_contract='school-content-v2',generation_id=job['id'],engine_version='school-authored-a4-v2',
                    synthetic=True,review_status='private_fixture_review',validation=output['validation'],publication='private_review_only',
                    documents=docs,content=paper,source_revisions=deepcopy(sources),items=[dict(id=q['id'],number=q['number'],
                        question_page=rendered[0]['item_pages'][q['id']],answer_page=rendered[1]['item_pages'][q['id']],
                        sources=[{k:refs[q['source_id']][k] for k in ('occurrence_id','revision','sha256','page')}]) for q in paper['items']])

class PreparedSchoolModelWorker(SchoolContentWorker):
    """Prepared job-scoped bridge for the existing durable LAB executor.

    Production RPC implementation/queue routing is intentionally not installed.
    Both this permit and the provider budget permit must be authorized later.
    """
    def __init__(self,*args,authorized=False,job_id=None,expires_at=0,clock=None,**kwargs):
        import time
        super().__init__(*args,**kwargs)
        self.authorized=authorized;self.job_id=job_id;self.expires_at=expires_at;self.clock=clock or time.time
    def authorize(self,evaluation):
        require(self.authorized and evaluation==self.job_id and self.clock()<self.expires_at,'SCHOOL_JOB_NOT_AUTHORIZED')
        require(getattr(self.provider,'synthetic_only',True) is False,'REAL_MODEL_ADAPTER_REQUIRED')
    def check_result_identity(self,result):
        require(result.provider=='openai','PROVIDER_IDENTITY')
