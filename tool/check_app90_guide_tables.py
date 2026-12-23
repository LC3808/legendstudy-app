import json,subprocess,hashlib,re,html
from pathlib import Path
from bs4 import BeautifulSoup
D=Path(__file__).resolve().parents[1]/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers');data=json.loads((D/'verified_union_subset.json').read_text())['papers'];sources={p['points_proof']['official_domain_source']['cache_file']:p['points_proof']['official_domain_source'] for p in data if 'points_proof' in p};result=[];parts=['<html><head><meta charset="utf-8"></head><body>']
for filename,source in sources.items():
 if filename.endswith('.hwp'):
  out=C/(filename+'.html')
  if not out.exists():subprocess.run(['/private/tmp/legendstudy-mock-data-venv/bin/hwp5html','--output',str(out),str(C/filename)],check=True,timeout=30,stdout=subprocess.DEVNULL)
  soup=BeautifulSoup((out/'index.xhtml').read_text(),'html.parser')
 else:soup=BeautifulSoup((C/filename).read_text(),'html.parser')
 tables=[t for t in soup.find_all('table') if '배점' in t.get_text() and '국어' in t.get_text() and '문항' in t.get_text() and '시험' in t.get_text()]
 assert tables
 for j,t in enumerate(tables):
  rows=[[td.get_text(' ',strip=True) for td in tr.find_all(['td','th'],recursive=False)] for tr in t.find_all('tr',recursive=False)]
  if not rows:rows=[[td.get_text(' ',strip=True) for td in tr.find_all(['td','th'],recursive=False)] for tr in t.find_all('tr')]
  assert any('2,3' in re.sub(r'\s','',str(r)) and '국어' in str(r) for r in rows),(filename,rows)
  parts.append('<p style="page-break-before:always">'+html.escape(filename)+f' table{j+1}</p><table border="1" cellspacing="0" cellpadding="4">')
  for row in rows:parts.append('<tr>'+''.join('<td>'+html.escape(v)+'</td>' for v in row)+'</tr>')
  parts.append('</table>');result.append({'cache_file':filename,'source_sha256':source['sha256'],'table_index':j+1,'independent_reader':'pyhwp XML/HTML cells' if filename.endswith('.hwp') else 'Official HTML DOM','rows':rows})
parts.append('</body></html>');(C/'guide-domain-review.html').write_text(''.join(parts));(D/'guide_domain_extracted_tables.json').write_text(json.dumps({'sources':result,'status':'INDEPENDENT_TABLE_EXTRACTION_PASS','original_HWP_layout':'NOT_TESTED'},ensure_ascii=False,indent=2)+'\n');print('tables',len(result))
