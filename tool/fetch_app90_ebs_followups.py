from pathlib import Path
import json,re,urllib.request,urllib.parse,hashlib,concurrent.futures,sys
from bs4 import BeautifulSoup
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from extract_three_year_mock_sources import answers
from review_app90_answer_packages import vector
D=R/'data/mock_expansion';C=Path('/private/tmp/app90-ebs-current');C.mkdir(exist_ok=True)
read=lambda p:json.loads(p.read_text());remaining=[r for r in read(D/'app90_answers_20261206/incremental_coverage.json')['remaining_candidates']if r['year']!=2026];scope=read(D/'app90_scope_20261206/scope_report.json')['subjects'];packages={}
for f in ['three_year_20261206/verified_math_packages.json','grade_policy_20261206/fractional_packages.json','grade_policy_20261206/unique_points_packages.json','app90_answers_20261206/point_domain_packages.json','app90_answers_20261206/incremental_extracted_packages.json']:packages.update({p['exam_subject_id']:p for p in read(D/f)['papers']})
def get(u,f):
 if f.exists():return f.read_bytes()
 b=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0','Referer':'https://www.ebsi.co.kr/ebs/xip/xipc/previousPaperList.ebs'}),timeout=25).read();f.write_bytes(b);return b
lists={}
def fetchlist(k):
 y,m,g=k;rows=[];sources=[]
 for page in range(1,8):
  pars={'targetCd':f'D{g}00','yearList':str(y),'monthList':f'{m:02}','arOrd':'1,2,3,4,5,6,7,8','subjIdList':'firstEnter','sort':'recent','currentPage':page};u='https://www.ebsi.co.kr/ebs/xip/xipc/previousPaperListAjax.ajax?'+urllib.parse.urlencode(pars);f=C/f'list-{y}-{m:02}-g{g}-{page}.html';b=get(u,f);s=BeautifulSoup(b,'html.parser');boxes=s.select('.qus_box')
  if not boxes:break
  src={'url':u,'cache_file':f.name,'sha256':hashlib.sha256(b).hexdigest()};sources.append(src)
  for box in boxes:
   urls={};args={}
   for btn in box.select('button[onclick]'):
    x=btn['onclick'];mt=re.match(r'goDownLoad([PHJ])\(',x)
    if mt:
     vals=re.findall(r"'([^']*)'",x);args[mt[1]]=vals;urls[mt[1]]=vals[0]if vals[0].startswith('https://')else 'https://wdown.ebsi.co.kr/W61001/01exam'+vals[0]
   if 'P'not in args:continue
   rows.append({'ebs_subject_id':args['P'][-1],'ebs_exam_id':args['P'][2],'title':box.select_one('.qus_tit').get_text(' ',strip=True),'urls':urls,'list_source':src})
  text=s.get_text(' ',strip=True);n=re.search(r'총\s*([0-9,]+)개',text)
  if n and len(rows)>=int(n[1].replace(',','')):break
 assert len({r['ebs_subject_id']for r in rows})==len(rows),(k,'DUPLICATE_PAGING')
 return k,rows
with concurrent.futures.ThreadPoolExecutor(max_workers=3)as ex:
 for k,rows in ex.map(fetchlist,sorted(set((r['year'],r['month'],r['grade'])for r in remaining))):lists[k]=rows;print('list',k,len(rows),flush=True)
out=[]
for r in remaining:
 sid=r['exam_subject_id'];p=packages[sid];sc=next(s for s in scope if sid in s['registry_ids']);lst=[x for x in lists[(r['year'],r['month'],r['grade'])]if x['ebs_subject_id']==sc['ebs_subject_id']and x['ebs_exam_id']==sc['ebs_exam_id']];assert len(lst)==1,(sid,len(lst));x=lst[0];u=x['urls']['H'];f=C/('answer-'+hashlib.sha256(u.encode()).hexdigest()[:14]+'.pdf');b=get(u,f)
 try:
  qs,page,box=answers(f,p['question_count']);status='FULL_VECTOR_MATCH'if vector(qs)==vector(p['questions'])else'VECTOR_MISMATCH';result={'questions':qs,'page':page,'table_bbox':box}
 except Exception as e:status='PARSER_BLOCKED';result={'error':str(e)}
 out.append({'exam_subject_id':sid,'canonical_identity':sc['identity'],'year':r['year'],'month':r['month'],'grade':r['grade'],'subject':p['subject_label'],'official_list':x,'source':{'url':u,'sha256':hashlib.sha256(b).hexdigest(),'cache_file':f.name,'bytes':len(b)},'comparison':status}|result);print(r['year'],r['month'],r['grade'],p['subject_label'],status,result.get('error',''),flush=True)
(C/'comparison.json').write_text(json.dumps({'rows':out},ensure_ascii=False,indent=2)+'\n')
