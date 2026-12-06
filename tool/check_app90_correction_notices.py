"""Timestamped bounded publisher-index search; absence is not a universal no-errata claim."""
import urllib.request,urllib.parse,json,hashlib
from pathlib import Path
from bs4 import BeautifulSoup
D=Path(__file__).resolve().parents[1]/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers')
out=[]
for term in ['정정','정오','전국연합']:
 u='https://www.cbe.go.kr/cbe/na/ntt/selectNttList.do?'+urllib.parse.urlencode({'bbsId':1762,'mi':11576,'searchType':'sj','searchValue':term,'currPage':1,'listCo':100})
 p=C/('cbe-check-'+str(['정정','정오','전국연합'].index(term))+'.html')
 try:
  if not p.exists():p.write_bytes(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0'}),timeout=15).read())
  s=BeautifulSoup(p.read_bytes(),'html.parser');rows=[{'title':a.get_text(' ',strip=True),'post_id':a.get('data-id')} for a in s.select('a.nttInfoBtn')]
  out.append({'query':term,'url':u,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'records':rows,'status':'READ','retrieved_on':'2026-12-06','has_more_pages':bool(s.select('.page_next'))})
 except Exception as e:out.append({'query':term,'url':u,'status':'ERROR','error':str(e)})
(D/'correction_notice_checks.json').write_text(json.dumps({'checks':out,'scope':'Current CBE publisher notice index only. No worldwide completeness or future finality claim.','decision':'Pair current authoritative answer file and exact exam comparison with per-paper visual review before release eligibility.'},ensure_ascii=False,indent=2)+'\n')
print([(x['query'],x['status'],len(x.get('records',[]))) for x in out])
