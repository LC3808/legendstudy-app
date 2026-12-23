"""Read-only public EBS subject inventory, reuses response cache; no database writes.
Run explicitly to refresh; verify/copy approved snapshot with report_app90_actual_scope.py.
"""
import json, urllib.request, urllib.parse, hashlib, time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
C=Path('/private/tmp/app90-scope');C.mkdir(exist_ok=True)
exams=json.loads((ROOT/'data/mock_expansion/three_year_20261206/official_exam_inventory.json').read_text())['rows']
out=[]
def get(endpoint,params):
 url='https://www.ebsi.co.kr/ebs/xip/xipa/'+endpoint+'.ajax?'+urllib.parse.urlencode(params)
 key=hashlib.sha256(url.encode()).hexdigest()[:18];p=C/(key+'.json')
 if not p.exists():
  req=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0','Referer':'https://www.ebsi.co.kr/ebs/xip/xipa/retrievePastGrdCutWrongAnswerRate.ebs?tab=1'})
  p.write_bytes(urllib.request.urlopen(req,timeout=25).read());time.sleep(.15)
 b=p.read_bytes();return json.loads(b),{'url':url,'file':p.name,'sha256':hashlib.sha256(b).hexdigest()}
for e in exams:
 p={'year':e['year'],'targetCd':f'D{e["grade"]}00','irecord':e['ebs_irecord']}
 try:
  a,src=get('retrieveWrongAnswerRateArList',p);rows=[]
  for ar in a['result']:
   s,ss=get('retrieveWrongAnswerRateSubjList',p|{'arOrd':ar['code']})
   rows.append({'area':ar,'subjects':s['result'],'source':ss})
  out.append({'exam':e,'source':src,'areas':rows});print(e['ebs_irecord'],sum(len(a['subjects']) for a in rows),flush=True)
 except Exception as err:out.append({'exam':e,'error':str(err)});print(e['ebs_irecord'],type(err).__name__,flush=True)
 (C/'ebs_subjects.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')
