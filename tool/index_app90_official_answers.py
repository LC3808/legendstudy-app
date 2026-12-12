"""Index original authoritative answer tables without changing registry identifiers."""
import json,re,sys,hashlib,zipfile
from pathlib import Path
import pymupdf,pdfplumber
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from extract_three_year_mock_sources import parse_pairs,clean
D=R/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers')
def main():
 sources=json.loads((D/'current_official_answers.json').read_text())['sources'];out=[];errors=[]
 for s in sources:
  f=C/s['cache_file']
  if f.suffix=='.zip':
   with zipfile.ZipFile(f) as z:
    for i,n in enumerate(z.namelist()):
     if not n.lower().endswith('.pdf'):continue
     try:name=n.encode('cp437').decode('cp949')
     except Exception:name=n
     if not any(k in name for k in ['정답','해설']):continue
     b=z.read(n);p=C/f"archive-{s['post_id']}-{s['sha256'][:6]}-{i}.pdf";p.write_bytes(b)
     sources.append(s|{'cache_file':p.name,'archive_entry':name,'sha256':hashlib.sha256(b).hexdigest(),'archive_sha256':s['sha256'],'bytes':len(b),'archive_bytes':s['bytes']})
   continue
  if f.suffix!='.pdf':continue
  doc=pymupdf.open(f);full=''.join(p.get_text() for p in doc)
  scope=re.search(r'(202[456])학년도\s*(\d{1,2})월',full);gr=re.search(r'고([123])',full)
  if not scope or not gr:errors.append({'file':f.name,'reason':'HEADER_SCOPE_MISSING'});continue
  y,m,g=int(scope[1]),int(scope[2]),int(gr[1])
  with pdfplumber.open(f) as second:
   for pi,page in enumerate(doc):
    text=page.get_text().replace('ㆍ','·').replace('ᆞ','·').replace('․','·');head=re.search(r'(?m)^([가-힣ⅠⅡ· 12]{1,20})\s+정\s*답\s*\n',text) or re.search(r'•\s*([^•\n]+?)\s*•',text) or re.search(r'(?m)^([^\n]{1,15}(?:영역|통합사회|통합과학))\s*\n정\s*답',text)
    if not head or '정답' not in clean(text[:1000]):continue
    label=head[1].replace('영역','').replace(' ','').strip();count=45 if label in ('국어','영어') else 30 if label=='수학' else 25 if y==2026 and g<3 and label in ('통합사회','통합과학') else 20
    tables=[]
    for table in page.find_tables().tables:
     try:
      rows=parse_pairs(table.extract())
      if len(rows)==count:tables.append((rows,list(table.bbox)))
     except ValueError:pass
    other=[]
    for table in second.pages[pi].extract_tables():
     try:other.append(parse_pairs(table))
     except ValueError:pass
    if len(tables)!=1 or tables[0][0] not in other:
     errors.append({'year':y,'month':m,'grade':g,'subject':label,'source':s,'page':pi+1,'reason':'TABLE_NOT_UNIQUE_OR_READERS_DISAGREE','tables':len(tables)});continue
    rows,box=tables[0];out.append({'year':y,'month':m,'grade':g,'subject':label,'question_count':count,'questions':rows,'source':s|{'page':pi+1,'table_bbox':box},'status':'CURRENT_OFFICIAL_TWO_READERS_MATCH'})
  print('indexed',f.name,y,m,g,len(out),flush=True)
 (D/('official_answer_tables_incremental.json' if '--incremental' in sys.argv else 'official_answer_tables.json')).write_text(json.dumps({'tables':out,'errors':errors},ensure_ascii=False,indent=2)+'\n');print('TOTAL',len(out),'errors',len(errors))
if __name__=='__main__':main()
