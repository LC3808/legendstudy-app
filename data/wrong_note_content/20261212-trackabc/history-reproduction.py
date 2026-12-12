import json,sys,time
from pathlib import Path
r=Path('/Users/woojinchang/.codex/worktrees/wrong-note-phase2-quality/legendstudy-app');sys.path.insert(0,str(r/'tool/wrong_note_content'))
from refine import build
from measure_pilot import measure
b=Path('/Users/woojinchang/development/legendstudy-content-work');w=b/'20261212-trackabc/history';(w/'pilot').mkdir(parents=True,exist_ok=True)
m=json.loads((b/'20261212-audit90/mapping-manifest.json').read_text());k=next(k for k in m['keys'] if k['key_id']=='0642fe9f-003c-57b5-a322-885082812d5a')
(w/'manifest.json').write_text(json.dumps({'keys':[k]},ensure_ascii=False));(w/'inventory.json').write_text(json.dumps({'source':'/Users/woojinchang/development/legendstudy-source-materials'}))
files=[]
for role in ['question','explanation']:
 f=k[role+'_candidates'][0];files.append(dict(role=role,path=f['path'],sha256=f['sha256'],source_revision_match=f['answer_key_revision_match']))
(w/'pilot/manifest.json').write_text(json.dumps({'reports':[dict(key_id=k['key_id'],exam_id=k['exam_id'],subject='한국사',variant=k['paper_variant'],question_count=20,files=files)]},ensure_ascii=False))
(w/'pilot/db_questions.json').write_text(Path(__file__).with_name('history-db-questions.json').read_text());build(w,w/'refined');res=measure(w/'refined/review-input.json',w/'cache');(w/'metrics.json').write_text(json.dumps(res,indent=2));print(res)
import pymupdf as fitz
j=json.loads((w/'refined/review-input.json').read_text());(w/'audit').mkdir(exist_ok=True)
for role in ['question','explanation']:
 s=next(s for s in j['sources'].values() if s['role']==role);doc=fitz.open(s['path']);print(role,len(doc));
 for i,p in enumerate(doc):p.get_pixmap(matrix=fitz.Matrix(1.5,1.5)).save(w/'audit'/f'{role}-source-{i}.png')
