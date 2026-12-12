import urllib.request,urllib.parse,http.cookiejar,json,hashlib
from pathlib import Path
from bs4 import BeautifulSoup
D=Path('/private/tmp/app90-sen-followup');op=urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()));op.addheaders=[('User-Agent','Mozilla/5.0'),('Referer','https://www.sen.go.kr/')];rows=[];evidence=[]
for page in [1,2,3,4]:
 u='https://www.sen.go.kr/user/bbs/BD_selectBbsList.do?'+urllib.parse.urlencode({'q_bbsSn':1036,'q_currPage':page,'q_rowPerPage':20})
 b=op.open(u,timeout=30).read();(D/f'archive-page-{page}.html').write_bytes(b);evidence.append({'url':u,'sha256':hashlib.sha256(b).hexdigest(),'checked_on':'2026-12-06'})
 s=BeautifulSoup(b,'html.parser')
 for tr in s.select('table tbody tr'):
  vals=[td.get_text(' ',strip=True) for td in tr.select('td')]
  if len(vals)<6:continue
  rows.append({'fields':vals[:6],'links':[urllib.parse.urljoin(u,a['href'])for a in tr.select('a.down[href]')]})
 print(page,len(rows),flush=True)
(D/'current_archive.json').write_text(json.dumps({'pages':evidence,'rows':rows},ensure_ascii=False,indent=2))
print(json.dumps([r for r in rows if ('2026' in r['fields'] and '3'==r['fields'][4]) or any(t in r['fields'][5]for t in ['정정','정오','수정'])],ensure_ascii=False,indent=2))
