import sys,re,json,hashlib
from pathlib import Path
from bs4 import BeautifulSoup
import pymupdf
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'));from fetch_app90_official_guides import hwp_text
from extract_three_year_mock_sources import parse_pairs
from review_app90_answer_packages import vector
D=R/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers');f=C/'official-1572293-884650e5cc.hwp';html=C/'may2026-hwp-html/index.xhtml';pdf=C/'may2026-hwp-html/index.pdf'
source=next(s for s in json.loads((D/'current_official_answers.json').read_text())['sources'] if s['cache_file']==f.name);raw=hwp_text(f);rawcompact=re.sub(r'\s','',raw);assert '2026학년도5월고3' in rawcompact
s=BeautifulSoup(html.read_text(),'html.parser');tables=[]; fragments=[]
for i,t in enumerate(s.find_all('table')):
 try:qs=parse_pairs([[td.get_text(' ',strip=True) for td in tr.find_all('td',recursive=False)] for tr in t.find_all('tr',recursive=False)])
 except ValueError:continue
 if len(qs) not in (20,45):continue
 heading=None
 for p in t.find_all_previous('p'):
  z=p.get_text(' ',strip=True)
  if re.fullmatch(r'\[\s*[가-힣ⅠⅡㆍ· ]+\s*\]',z):heading=z.strip('[] ').replace(' ','');break
  if '교시' in z and '영어 영역' in z:heading='영어';break
  if '교시' in z and '한국사 영역' in z:heading='한국사';break
 assert heading
 compact=''.join(str(q['number'])+q['raw_answer'] for q in qs)
 assert compact in rawcompact,(heading,'independent HWP record text mismatch')
 fragments.append('<h1>'+heading+'</h1>'+str(t));tables.append({'year':2026,'month':5,'grade':3,'subject':heading,'questions':qs,'question_count':len(qs),'source':source|{'hwp_table_index':i,'independent_readers':['HWP binary paragraph records','pyhwp XML/HTML table cells'],'html_sha256':hashlib.sha256(html.read_bytes()).hexdigest()},'status':'CURRENT_OFFICIAL_TWO_READERS_MATCH'})
# A derivative review layout retains exact answer cell values, not the original HWP page layout.
import html as html_module,subprocess
review=C/'may2026-hwp-html/answer-review.html';parts=['<html><head><meta charset="utf-8"></head><body>']
for t in tables:
 parts.append('<p style="page-break-before:always;font-family:Arial;font-size:18pt">'+html_module.escape(t['subject'])+'</p><table border="1" cellspacing="0" cellpadding="8">')
 for i,q in enumerate(t['questions']):
  if i%5==0:parts.append('<tr>')
  parts.append('<td>'+str(q['number'])+'</td><td>'+q['raw_answer']+'</td>')
  if i%5==4:parts.append('</tr>')
 parts.append('</table>')
parts.append('</body></html>');review.write_text(''.join(parts))
pdf=review.with_suffix('.pdf')
if not pdf.exists():subprocess.run(['soffice','-env:UserInstallation=file:///private/tmp/app90-review-lo','--headless','--convert-to','pdf','--outdir',str(review.parent),str(review)],check=True,timeout=60)
doc=pymupdf.open(pdf);assert len(doc)==len(tables)
for i,t in enumerate(tables):
 pts=doc[i].find_tables().tables;assert len(pts)==1;assert vector(parse_pairs(pts[0].extract()))==vector(t['questions'])
 t['source']['render_evidence']={'cache_file':'may2026-hwp-html/answer-review.pdf','sha256':hashlib.sha256(pdf.read_bytes()).hexdigest(),'page':i+1,'table_bbox':list(pts[0].bbox),'conversion':'Independent binary/HTML HWP table cells rendered in a review layout via LibreOffice; not an original PDF or original page layout.'}
(D/'official_hwp_tables_incremental.json').write_text(json.dumps({'tables':tables,'operational_apply':False},ensure_ascii=False,indent=2)+'\n');print('HWP verified',len(tables),[t['subject'] for t in tables])
