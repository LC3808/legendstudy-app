from pathlib import Path
import json,sys
import pymupdf
from PIL import Image,ImageDraw
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion';rows=json.load(open('/private/tmp/app90-ebs-items/reconciled.json'))['papers'];ap={p['exam_subject_id']for p in json.load(open(D/'grade_policy_20261206/policies.json'))['policies']if p['minimum_scores']is not None};selected=[p for p in rows if p['exam_subject_id']in ap or p['subject_label']=='국어'];C=Path('/private/tmp/app90-ebs-items')
for off in range(0,len(selected),6):
 board=Image.new('RGB',(1800,2100),'white');draw=ImageDraw.Draw(board)
 for j,p in enumerate(selected[off:off+6]):
  a=p['answer_evidence'];doc=pymupdf.open(Path('/private/tmp/legendstudy-mock-evidence')/a['file']);rect=pymupdf.Rect(a['table_bbox']);rect.y0=max(0,rect.y0-24);pix=doc[a['page']-1].get_pixmap(matrix=pymupdf.Matrix(3,3),clip=rect);im=Image.frombytes('RGB',(pix.width,pix.height),pix.samples);im.thumbnail((865,575));x=j%2*900;y=j//2*700;draw.text((x+10,y+5),f"{p['year']}-{p['month']:02} G{p['grade']} {p['exam_subject_id'][:8]} / {p['question_count']} Q / {p['max_score']} P",fill='black');board.paste(im,(x+10,y+45));draw.text((x+10,y+630),'Points '+','.join(q['points']for q in p['questions']),fill='black');p['visual_board']=f'items-review-{off//6}.png';p['visual_cell']=j
 board.save(C/f'items-review-{off//6}.png')
(C/'selected41.json').write_text(json.dumps({'papers':selected},ensure_ascii=False,indent=2)+'\n');print('Selected',len(selected),'boards',(len(selected)+5)//6)
