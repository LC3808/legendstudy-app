import sys,json,re,hashlib
from pathlib import Path
import pymupdf,pdfplumber
from PIL import Image,ImageDraw
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'));from extract_three_year_mock_sources import parse_pairs;from review_app90_answer_packages import vector
C=Path('/private/tmp/app90-ebs-current');data=json.load(open(C/'comparison.json'));packages={}
for f in ['three_year_20261206/verified_math_packages.json','grade_policy_20261206/fractional_packages.json','grade_policy_20261206/unique_points_packages.json','app90_answers_20261206/point_domain_packages.json','app90_answers_20261206/incremental_extracted_packages.json']:packages.update({p['exam_subject_id']:p for p in json.load(open(R/'data/mock_expansion'/f))['papers']})
for r in data['rows']:
 if r['comparison']=='PARSER_BLOCKED':
  f=C/r['source']['cache_file'];science=r['subject']=='과학탐구';bbox=(35,190,197,252)if science else(35,210,214,282)
  page=pymupdf.open(f)[0]
  with pdfplumber.open(f)as doc:other=doc.pages[0].crop(bbox).extract_text()
  def pairs(s):
   tokens=s.split();assert len(tokens)%2==0;return parse_pairs([tokens])
  a=pairs(page.get_textbox(bbox));b=pairs(other);assert vector(a)==vector(b);r.update(questions=a,page=1,table_bbox=list(bbox),comparison='FULL_VECTOR_MATCH'if vector(a)==vector(packages[r['exam_subject_id']]['questions'])else'VECTOR_MISMATCH',parser='explicit_render_checked_bbox_two_readers');r.pop('error',None)
rows=data['rows']
for off in range(0,len(rows),4):
 board=Image.new('RGB',(1400,1000),'#f1f1f1');d=ImageDraw.Draw(board)
 for j,r in enumerate(rows[off:off+4]):
  doc=pymupdf.open(C/r['source']['cache_file']);rect=pymupdf.Rect(r['table_bbox']);rect.y0=max(0,rect.y0-28);pix=doc[r['page']-1].get_pixmap(matrix=pymupdf.Matrix(3,3),clip=rect);im=Image.frombytes('RGB',(pix.width,pix.height),pix.samples);im.thumbnail((670,440));x=j%2*700;y=j//2*500;d.text((x+15,y+10),f"{r['year']}-{r['month']:02} G{r['grade']} {r['exam_subject_id'][:8]}",fill='black');board.paste(im,(x+15,y+40));r['visual_board']=f'review-{off//4}.png';r['visual_cell']=j
 board.save(C/f'review-{off//4}.png')
(C/'reviewed_comparison.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n');print([(r['year'],r['month'],r['grade'],r['subject'],r['comparison'])for r in rows])
