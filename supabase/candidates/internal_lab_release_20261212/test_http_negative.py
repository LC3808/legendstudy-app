"""Read-only live Auth rejection checks. No valid user token/account operation.

Accepts ONLY a publishable/anon key, not a service role key. No user rows are
requested successfully. This cannot attest positive Auth/owner/erasure behavior.
"""
import base64
import datetime
import json
import os
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request,build_opener,HTTPRedirectHandler

class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self,*_args,**_kwargs):return None

def run():
    key=os.environ['LEGENDSTUDY_TEST_PUBLISHABLE_KEY']
    if not key.startswith('sb_publishable_'):
        part=key.split('.')[1]
        assert json.loads(base64.urlsafe_b64decode(part+'='*(-len(part)%4)))['role']=='anon','publishable key only'
    opener=build_opener(NoRedirect());results=[]
    for label,bearer in [('missing_bearer',None),('malformed_bearer','not-a-valid-jwt')]:
        headers={'apikey':key}
        if bearer:headers['Authorization']='Bearer '+bearer
        request=Request('https://stlhijzpjfgwwdgunlsd.supabase.co/auth/v1/user',headers=headers,method='GET')
        try:
            with opener.open(request,timeout=20) as response:status=response.status
        except HTTPError as error:status=error.code
        assert status in (401,403),(label,status)
        results.append({'case':label,'status':status,'result':'REJECTED'})
    report={'scope':'LIVE_AUTH_NEGATIVE_ONLY_NO_VALID_ACCOUNT_NO_STUDENT_ROWS','verified_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'status':'PASS','checks':results,'positive_jwt':'NOT_TESTED','owner_isolation':'NOT_TESTED','storage_api':'NOT_TESTED','account_worker':'NOT_TESTED','writes':0}
    Path(__file__).with_name('http-negative-result.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report))
if __name__=='__main__':run()
