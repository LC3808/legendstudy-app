"""Server-authoritative admissions service; no AI, result persistence, or grade writes.

Inject a trusted owner-scoped backend for isolated review. Real transport uses the
same authenticated user's bearer for Auth and RPC; no service-role credentials.
Run behind an HTTPS reverse proxy; the supplied listener binds loopback only.
"""
from decimal import Decimal
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit
from urllib.request import Request, build_opener, HTTPRedirectHandler
from urllib.error import HTTPError, URLError
import argparse
import base64
import re
import copy
import json
import os
try:
    from .adapter import RequestError, snapshot, adapt, scenario_rows, csat_input, fingerprint, uid, grade_integer
    from .rules_2028 import catalog, entry, compiled
    from .rule_v2 import RuleError
except ImportError:
    from adapter import RequestError, snapshot, adapt, scenario_rows, csat_input, fingerprint, uid, grade_integer
    from rules_2028 import catalog, entry, compiled
    from rule_v2 import RuleError

RPC_ARGS={
 'internal_admissions_catalog':set(), 'internal_admissions_goal_list':set(),
 'internal_admissions_goal_save':{'p_id','p_expected','p_request','p_catalog_id'},
 'internal_admissions_goal_remove':{'p_id','p_expected','p_request'},
 'internal_admissions_analyze':{'p_catalog_id','p_scenario','p_csat'},
}
LABELS={'grade_a':'교과 A 환산 성분','curricular':'교과 환산 성분'}


def verified_catalog(backend):
    live=backend.rpc('internal_admissions_catalog',{})
    if not isinstance(live,list):raise RequestError('CATALOG_UNAVAILABLE')
    known={c['id']:c for c in catalog()};result=[]
    for item in live:
        if not isinstance(item,dict) or item.get('id') not in known:continue
        expected=known[item['id']]
        # Binding includes every executable field and source hash, never a client assertion.
        if any(item.get(k)!=v for k,v in expected.items()):raise RequestError('CATALOG_REVISION_MISMATCH')
        result.append(copy.deepcopy(expected))
    return result


def calculate(c,rows,csat,source_kind):
    courses,issues,excluded=adapt(rows,c)
    engine=compiled(c['id'])
    inputs=dict(courses=courses,csat=csat,csat_source_kind=source_kind)
    result=engine.evaluate(inputs,application=engine.binding.application,input_revision=fingerprint(rows))
    result.pop('trace',None)
    if issues:
        for component in result['components'].values():
            component.update(status='unknown',value=None,reasons=issues,missing_fields=[])
        result['calculation_status']='unavailable'
    for key,component in result['components'].items():
        component.update(label=LABELS[key],unit='점',max_value='100',
                         rounding='display_half_up_4_not_official_final')
    result['primary_component_id']=c['primary_component_id']
    result['excluded_course_ids']=excluded
    result['input_snapshot']=[dict(id=r['id'],revision=r['revision'],context=copy.deepcopy(r['context'])) for r in rows]
    result['source']=copy.deepcopy(c['source'])
    result['partial_notice']='시행계획의 일부 교과 성분입니다. 최종 전형 총점·지원자격·합격 가능성이 아닙니다.'
    condition=result['csat_minimum']
    value=condition['value']
    result['csat']=dict(status='met' if value is True else 'not_met' if value is False else 'unknown',
        source_kind=source_kind,simulation=True,
        summary='입력한 모의/가정 등급의 조건 검토' if source_kind else '수능 등급 미입력',
        conditions=[condition],reasons=condition['reasons'])
    return result


def analyze(backend,params):
    uid(params['p_catalog_id'])
    c=next((c for c in verified_catalog(backend) if c['id']==params['p_catalog_id']),None)
    if c is None:raise RequestError('CATALOG_NOT_FOUND')
    rows=snapshot(backend.rpc('internal_grade_list',{}))
    csat,source_kind=csat_input(params['p_csat'])
    actual=calculate(c,rows,csat,source_kind)
    changed,labels=scenario_rows(rows,params['p_scenario'])
    scenario=None if changed is None else calculate(c,changed,csat,source_kind)
    if scenario is not None:scenario['assumption_kinds']=labels
    primary=c['primary_component_id'];improvements=[]
    baseline=actual['components'].get(primary,{})
    excluded=set(actual['excluded_course_ids'])
    for row in rows:
        v=row['values'];g=v.get('rank_grade')
        if row['id'] in excluded or v.get('scheme')!='rank5' or g is None:continue
        g=grade_integer(g)
        if g==1:continue
        variant=copy.deepcopy(rows)
        next(r for r in variant if r['id']==row['id'])['values']['rank_grade']=g-1
        tested=calculate(c,variant,csat,source_kind)['components'].get(primary,{})
        delta=None
        if baseline.get('value') is not None and tested.get('value') is not None:
            delta=format(Decimal(tested['value'])-Decimal(baseline['value']),'f')
        improvements.append(dict(course_id=row['id'],subject_name=v.get('subject_name',''),from_grade=g,to_grade=g-1,
            delta=delta,component_id=primary,status='calculated' if delta is not None else 'unknown',
            reason=None if delta is not None else ','.join(tested.get('reasons',['COMPONENT_UNAVAILABLE'])),
            assumption_kind='existing_course_one_grade_counterfactual',
            rounding='difference_of_display_half_up_4_components'))
    improvements.sort(key=lambda x:(x['delta'] is None,-Decimal(x['delta'] or '0'),x['course_id']))
    # A second read rejects mixed snapshots when another client edited during computation.
    if fingerprint(snapshot(backend.rpc('internal_grade_list',{})))!=fingerprint(rows):
        raise RequestError('GRADE_SNAPSHOT_CHANGED_RETRY')
    if not any(item['id']==c['id'] for item in verified_catalog(backend)):raise RequestError('CATALOG_NOT_FOUND')
    return dict(catalog=c,actual=actual,scenario=scenario,improvements=improvements,
                comparison={'status':'unavailable','reason':'OUTCOME_NOT_AVAILABLE'},
                prediction={'status':'unavailable','reason':'MODEL_NOT_READY'},
                actual_records_modified=False)


def dispatch(name,params,backend):
    if name not in RPC_ARGS or not isinstance(params,dict) or set(params)!=RPC_ARGS[name]:raise RequestError('INVALID_REQUEST')
    if len(json.dumps(params,default=str).encode())>100000:raise RequestError('INPUT_TOO_LARGE')
    if name=='internal_admissions_analyze':return analyze(backend,params)
    if name=='internal_admissions_catalog':return verified_catalog(backend)
    if name=='internal_admissions_goal_save':
        if not any(c['id']==params['p_catalog_id'] for c in verified_catalog(backend)):raise RequestError('CATALOG_NOT_FOUND')
    return backend.rpc(name,copy.deepcopy(params))


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self,req,fp,code,msg,headers,newurl):
        raise RequestError('REDIRECT_FORBIDDEN')


class HttpSupabaseBackend:
    """One immutable bearer per request; tokens never logged or persisted."""
    def __init__(self,url,publishable_key,bearer):
        parsed=urlsplit(url)
        if parsed.scheme!='https' or not parsed.hostname or parsed.username or parsed.password or parsed.path not in ('','/') or parsed.query or parsed.fragment:
            raise RequestError('HTTPS_SUPABASE_ORIGIN_REQUIRED')
        if not bearer or len(bearer)>8192 or any(c in bearer for c in '\r\n'):raise RequestError('AUTH_REQUIRED')
        if not isinstance(publishable_key,str):raise RequestError('PUBLISHABLE_KEY_REQUIRED')
        if not publishable_key.startswith('sb_publishable_'):
            try:
                part=publishable_key.split('.')[1]
                role=json.loads(base64.urlsafe_b64decode(part+'='*(-len(part)%4))).get('role')
            except (ValueError,IndexError,UnicodeError):raise RequestError('PUBLISHABLE_KEY_REQUIRED') from None
            if role!='anon':raise RequestError('PUBLISHABLE_KEY_REQUIRED')
        self.base=url.rstrip('/');self.key=publishable_key;self.bearer=bearer
        self.opener=build_opener(NoRedirect())
        self.owner=uid(self._request('/auth/v1/user',None).get('id'))

    def _request(self,path,payload):
        data=None if payload is None else json.dumps(payload,default=str).encode()
        req=Request(self.base+path,data=data,headers={'Authorization':'Bearer '+self.bearer,'apikey':self.key,'Content-Type':'application/json'})
        try:
            with self.opener.open(req,timeout=15) as response:
                raw=response.read(4000001)
            if len(raw)>4000000:raise RequestError('BACKEND_RESPONSE_BUDGET')
            return json.loads(raw,parse_float=Decimal)
        except (HTTPError,URLError,TimeoutError,OSError) as error:
            if isinstance(error,HTTPError):
                if error.code in (401,403):raise RequestError('AUTH_REQUIRED') from None
                try:
                    failure=json.loads(error.read(8193))
                    code=failure.get('message')
                except (ValueError,AttributeError):code=None
                if code in {'AUTH_REQUIRED','REVISION_CONFLICT','REQUEST_REUSED','RECORD_DELETED','CATALOG_NOT_FOUND','GOAL_ALREADY_EXISTS','INTEREST_LIMIT','INTEREST_IDENTITY_CONFLICT','INVALID_REQUEST'}:
                    raise RequestError(code) from None
            raise RequestError('BACKEND_UNAVAILABLE') from None

    def rpc(self,name,params):
        if name not in RPC_ARGS.keys()|{'internal_grade_list'} or name=='internal_admissions_analyze':raise RequestError('RPC_FORBIDDEN')
        # Revalidate immutable owner/account at every RPC. SQL also gates account_service_allowed.
        if self._request('/auth/v1/user',None).get('id')!=self.owner:raise RequestError('AUTH_OWNER_CHANGED')
        return self._request('/rest/v1/rpc/'+name,params)


def serve(port,url,key):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self,*args):pass
        def do_POST(self):
            status=200
            try:
                if self.headers.get('Origin') is not None:raise RequestError('BROWSER_ORIGIN_NOT_SUPPORTED')
                host=self.headers.get('Host','')
                if host not in {f'127.0.0.1:{port}',f'localhost:{port}'}:raise RequestError('HOST_FORBIDDEN')
                length=int(self.headers.get('Content-Length','0'))
                if not 0<length<=100000:raise RequestError('INPUT_TOO_LARGE')
                if self.headers.get('Transfer-Encoding'):raise RequestError('TRANSFER_ENCODING_FORBIDDEN')
                auth=self.headers.get('Authorization','')
                if not auth.startswith('Bearer '):raise RequestError('AUTH_REQUIRED')
                name=self.path.removeprefix('/rpc/')
                if self.path!='/rpc/'+name:raise RequestError('INVALID_REQUEST')
                params=json.loads(self.rfile.read(length),parse_float=Decimal)
                result=dispatch(name,params,HttpSupabaseBackend(url,key,auth[7:]))
            except RequestError as error:
                code=str(error) if re.fullmatch('[A-Z0-9_]{1,100}',str(error)) else 'REQUEST_REJECTED'
                status=403 if code.startswith('AUTH_') else 409 if code=='GRADE_SNAPSHOT_CHANGED_RETRY' else 400
                result={'error':code}
            except (ValueError,RuleError,TypeError,KeyError):
                status=400;result={'error':'REQUEST_REJECTED'}
            body=json.dumps(result,ensure_ascii=False,default=str).encode()
            self.send_response(status);self.send_header('Content-Type','application/json');self.send_header('Cache-Control','no-store')
            self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
    ThreadingHTTPServer(('127.0.0.1',port),Handler).serve_forever()


if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--port',type=int,default=8767);args=parser.parse_args()
    serve(args.port,os.environ['LEGENDSTUDY_SUPABASE_URL'],os.environ['LEGENDSTUDY_SUPABASE_PUBLISHABLE_KEY'])
