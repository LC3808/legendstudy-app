from pathlib import Path
import urllib.request,urllib.parse,json,re,hashlib,time,concurrent.futures
R=Path('/Users/woojinchang/.codex/worktrees/student-activation-precision-neon/legendstudy-app');C=Path('/private/tmp/ebs-exact-grades');C.mkdir(exist_ok=True)
rs=json.loads((R/'data/mock_expansion/app90_release_20261206/scoring_live_summary/coverage.json').read_text())['units'];exs={r['ebs_exam_id'] for r in rs if not r['operational_ready']}
def fetch(url,params=None):
 ident=url+'?'+urllib.parse.urlencode(params or {});f=C/(hashlib.sha256(ident.encode()).hexdigest()[:20]+'.html')
 if not f.exists():
  req=urllib.request.Request(url,data=urllib.parse.urlencode(params).encode() if params is not None else None,headers={'User-Agent':'Mozilla/5.0','Referer':'https://www.ebsi.co.kr/ebs/xip/xipa/retrieveSCVMainInfo.ebs'});b=urllib.request.urlopen(req,timeout=35).read();f.write_bytes(b);time.sleep(.15)
 b=f.read_bytes();return b.decode('utf8'),{'url':url,'method':'POST' if params is not None else'GET','parameters':params,'file':str(f),'sha256':hashlib.sha256(b).hexdigest()}
def work(ex):
 try:
  html,src=fetch('https://www.ebsi.co.kr/ebs/xip/xipa/retrieveGrdCut.ajax?irecord='+ex+'&confYn=N');tabs=re.findall(r"grdCutList\('([^']+)', '(\d+)', '(\d+)'\)",html);out=[]
  for sub,ord,irecord in tabs:
   if ord=='999':continue
   assert irecord==ex
   txt,s=fetch('https://www.ebsi.co.kr/ebs/xip/xipa/retrieveGrdCutList.ajax',{'subjectId':sub,'ord':ord,'irecord':ex});out.append({'ord':ord,'source':s,'confirmed':"grdTypCng('Y')"in txt})
  print(ex,len(out),flush=True);return {'ebs_exam_id':ex,'index_source':src,'tabs':out}
 except Exception as e:return {'ebs_exam_id':ex,'error':str(e)}
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:out=list(pool.map(work,sorted(exs)))
(C/'manifest.json').write_text(json.dumps({'rows':out},ensure_ascii=False,indent=2)+'\n');print('DONE',len(out),'errors',sum('error'in x for x in out))
