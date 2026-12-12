"""Pilot v2: layout candidates, shared blocks and revision-addressed review input.
No automatic visual approval, content publication or production writes.
"""
import argparse, collections, hashlib, json, re, time
from pathlib import Path
import pymupdf as fitz
from map_catalog import clean
VERSION='layout-v3.6'
ELECTIVES=['화법과 작문','언어와 매체','확률과 통계','미적분','기하']
def point_evidence_status(extracted, expected):
 if expected is None:return 'NOT_VERIFIED'
 if not extracted:return 'NOT_EXTRACTED'
 values={float(x) for x in extracted}
 # An embedded worksheet can contain its own [1점]. Conflicting markers
 # require source review; they do not prove that the official DB is wrong.
 if len(values)!=1:return 'NOT_VERIFIED'
 return 'MATCH' if next(iter(values))==float(expected) else 'MISMATCH'

def digest(value):return hashlib.sha256(json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()).hexdigest()
HEADING_TRANSLATION=str.maketrans('０１２３４５６７８９．','0123456789.')
def lines(page):
 return [dict(text=''.join(s['text'] for s in l['spans']).strip().translate(HEADING_TRANSLATION),x=l['bbox'][0],right=l['bbox'][2],y=l['bbox'][1],end=l['bbox'][3]) for b in page.get_text('dict',flags=fitz.TEXTFLAGS_TEXT)['blocks'] for l in b.get('lines',[])]
def trim_math_segment(page,rect,role,history_footer=False):
 """Trim proven two-column math furniture, retaining text, vector and image ink.
 Also used for the audited history two-column question / one-column explanation profile.
 """
 x0,y0,x1,y1=rect;w=page.rect.width;h=page.rect.height
 drawings=page.get_drawings()
 rules=[d['rect'] for d in drawings if d['rect'].width>w*.65 and d['rect'].height<2]
 top=[r.y1+2 for r in rules if r.y1<h*.22]
 bottom=[r.y0-2 for r in rules if r.y0>h*.85]
 if top:y0=max(y0,max(top))
 if bottom:y1=min(y1,min(bottom))
 ll=lines(page)
 if role=='question' or history_footer:
  # Printed folio is centred below the writing area. End-of-section instructions
  # are not question conditions (their heading is explicitly labelled).
  footer=[l['y']-10 for l in ll if l['y']>h*.88 and w*(.42 if history_footer else .46)<l['x']<w*.54 and l['text'].isdigit()]
  notice=[l['y']-8 for l in ll if l['y']>h*.7 and x0<=l['x']<x1 and '확인 사항' in l['text']]
  if footer:y1=min(y1,min(footer))
  if notice:
   y1=min(y1,min(notice))
   # The notice heading may sit below its enclosing box's top rule. Exclude
   # that rule too; otherwise it retains a page of whitespace in the crop.
   headings=[l for l in ll if l['y']>h*.7 and x0<=l['x']<x1 and '확인 사항' in l['text']]
   boxes=[d['rect'] for d in drawings if d['rect'].y0>h*.7 and d['rect'].height>2
          and d['rect'].x0>=x0 and d['rect'].x1<=x1
          and any(d['rect'].contains(fitz.Point((l['x']+l['right'])/2,(l['y']+l['end'])/2)) for l in headings)]
   # Some PDF writers emit four independent strokes instead of one rectangle.
   for d in drawings:
    r=d['rect']
    if r.height>1 or r.width<20 or r.x0<x0 or r.x1>x1:continue
    for l in headings:
     if not (0<l['y']-r.y0<40 and r.x0<=l['x'] and r.x1>=l['right']):continue
     sides=[a['rect'] for a in drawings if a['rect'].width<1 and abs(a['rect'].y0-r.y0)<1 and a['rect'].y1>l['end']]
     if all(any(abs(side.x0-edge)<1 for side in sides) for edge in (r.x0,r.x1)):boxes.append(r)
   if boxes:y1=min(y1,min(r.y0-2 for r in boxes))
 if y1<=y0:return None
 clip=fitz.Rect(x0,y0,x1,y1)
 # Span line boxes can extend far above a radical/fraction. Actual glyph boxes
 # avoid mistaking header text for part of an equation's first line.
 ink=[]
 for span in page.get_texttrace():
  for char in span['chars']:
   if chr(char[0]).isspace():continue
   r=fitz.Rect(char[3]);cx=(r.x0+r.x1)/2;cy=(r.y0+r.y1)/2
   if x0<=cx<x1 and y0<=cy<y1:ink.append(r & clip)
 if not ink:return None
 for d in drawings:
  r=d['rect']
  # Exclude page/column rules and boxes extending outside this question.
  if r.width>w*.65 or (r.width<2 and r.height>h*.5):continue
  if r.x0>=x0 and r.x1<=x1 and r.y0>=y0 and r.y1<=y1:
   ink.append(r)
 for info in page.get_image_info():
  r=fitz.Rect(info['bbox'])
  if r.x0>=x0 and r.x1<=x1 and r.y0>=y0 and r.y1<=y1:ink.append(r)
 return [x0,max(y0,min(r.y0 for r in ink)-4),x1,min(y1,max(r.y1 for r in ink)+4)]

def elective_banner(text):
 """Explicit section titles only, never an incidental mention in a solution."""
 return any(clean(e) in clean(text) for e in ELECTIVES) and (
  '선택' in text or '영역' in text or
  any(clean(text)==clean('['+e+']') for e in ELECTIVES))

def column_at(x,centres):
 # Centred section banners belong to the column containing them, not the
 # nearest heading start (which could be the following column).
 return max((i for i,start in enumerate(centres) if start-5<=x),default=0)

def extract(doc,role,variant,subject,count):
 nodes=[]; rejected=[]; current=None
 for p in doc:
  ll=lines(p);text=p.get_text();header=' '.join(l['text'] for l in ll if l['y']<p.rect.height*.15)
  labels=[e for e in ELECTIVES if clean(e) in clean(header)]
  if len(labels)==1:current=labels[0]
  # EBS explanation section labels also occur below the first-page answer table.
  sectionlines=[l for l in ll if elective_banner(l['text'])]
  raw=[]
  for l in ll:
   m=re.match(r'^([1-9]\d?)\.(?!\d)\s*(.*)$',l['text'])
   if not m and role=='explanation':
    # Some official solutions omit the period, e.g. '13 [출제의도]'.
    # Require this explicit heading so answer grids/prose are not promoted.
    m=re.match(r'^([1-9]\d?)\s+(\[출제의도\].*)$',l['text'])
   g=re.search(r'\[(\d{1,2})\s*[~～∼－-]\s*(\d{1,2})\]',l['text'])
   if m and int(m[1])<=count:
    # Leading-zero answer tables are excluded. Inline rows with multiple answers too.
    if re.search(r'\d{1,2}\.(?!\d)\s*[①②③④⑤\ue000-\uf8ff]',m[2]) or re.fullmatch(r'[①②③④⑤\s]+',m[2]):continue
    raw.append(dict(l,kind='question',number=int(m[1])))
   elif g and int(g[1])<=int(g[2])<=count:
    raw.append(dict(l,kind='shared',start=int(g[1]),stop=int(g[2])))
  # Answer grids have >=3 numbered headings on one baseline.
  if role=='explanation':
   raw=[l for l in raw if l['kind']=='shared' or sum(bool(re.fullmatch(r'[①②③④⑤]?\d{1,2}\.\s*[①②③④⑤0-9\s]*',v['text'])) and abs(v['y']-l['y'])<3 for v in ll)<3]
  # Cluster actual heading starts; one-, two-, three-column layouts stay distinct.
  xs=sorted(l['x'] for l in raw);centres=[]
  for x in xs:
   if not centres or x-centres[-1]>p.rect.width*.18:centres.append(x)
  if not centres:centres=[min([l['x'] for l in raw],default=25)]
  for l in raw:
   c=min(range(len(centres)),key=lambda i:abs(centres[i]-l['x']))
   if l['kind']=='question' and abs(l['x']-centres[c])>14:
    rejected.append(dict(page=p.number,reason='INDENTED_BODY_NUMBER',text=l['text']));continue
   sec=current
   preceding=sorted((s for s in sectionlines if (column_at(s['x'],centres),s['y'])<=(c,l['y'])),key=lambda s:(column_at(s['x'],centres),s['y']))
   if preceding:
    sec=next((e for e in ELECTIVES if clean(e) in clean(preceding[-1]['text'])),sec)
   boundary=34 if subject=='국어' else 22 if subject=='수학' else count
   if role=='question' and sec is not None and l.get('number',count)>0 and l.get('number',count)<=boundary:
    rejected.append(dict(page=p.number,reason='ELECTIVE_BODY_NUMBER',text=l['text']));continue
   # All sections still delimit regions; only selection is filtered later.
   nodes.append(dict(l,page=p.number,col=c,cols=centres,section=sec if l.get('number',l.get('start',0))>boundary else '공통',width=p.rect.width,height=p.rect.height))
  if sectionlines:
   last_section=max(sectionlines,key=lambda s:(column_at(s['x'],centres),s['y']))
   current=next((e for e in ELECTIVES if clean(e) in clean(last_section['text'])),current)
 # Carry document column geometry across pages lacking an anchor in one column.
 # Shared-passage headings are first-class anchors, not body text.
 centres=[]
 for x in sorted(n['x']/n['width'] for n in nodes):
  if not centres or x-centres[-1]>.18:centres.append(x)
 for n in nodes:
  n['cols']=[x*n['width'] for x in centres]
  n['col']=min(range(len(centres)),key=lambda c:abs(centres[c]-n['x']/n['width']))
  # Superscripts/fraction numerators may rise above the number's baseline.
  left=n['cols'][n['col']]-5;right=n['cols'][n['col']+1]-5 if n['col']+1<len(centres) else n['width']-20
  inline=[l['y'] for l in lines(doc[n['page']]) if left<=l['x']<right and n['y']-20<=l['y']<n['y'] and l['end']>=n['y']-5]
  # A prose solution heading has no raised equation. Nearby numerators belong
  # to the preceding explanation, not this heading.
  if role=='explanation' and '[출제의도]' in n['text']:inline=[]
  n['y']=min([n['y']]+inline)
 nodes.sort(key=lambda a:(a['page'],a['col'],a['y']))
 # Repeated shared headings on same line are one block.
 unique=[]
 for n in nodes:
  if unique and n['kind']=='shared' and unique[-1]['kind']=='shared' and (n['page'],n['col'],n.get('start'),n.get('stop'))==(unique[-1]['page'],unique[-1]['col'],unique[-1].get('start'),unique[-1].get('stop')) and n['y']-unique[-1]['y']<28:continue
  unique.append(n)
 nodes=unique;out=[]
 for i,n in enumerate(nodes):
  nxt=nodes[i+1] if i+1<len(nodes) else None;segments=[];stopped=False
  lastpage=nxt['page'] if nxt else len(doc)-1
  for pi in range(n['page'],lastpage+1):
   if stopped:break
   # A different elective begins a fresh question page, never a continuation.
   if role=='question' and subject=='수학' and nxt and nxt['section']!=n['section'] and pi==nxt['page'] and pi>n['page']:break
   p=doc[pi];page_nodes=[a for a in nodes if a['page']==pi];xs=page_nodes[0]['cols'] if page_nodes else n['cols']
   start=n['col'] if pi==n['page'] else 0;end=nxt['col'] if nxt and pi==lastpage else len(xs)-1
   for c in range(start,end+1):
    column_left=xs[c]-5;column_right=xs[c+1]-.5 if c+1<len(xs) else p.rect.width-20
    # A first-column answer grid/subject banner must not truncate continuation
    # text at the top of another column. Only the document title spans columns.
    header_lines=[l for l in lines(p) if l['y']<p.rect.height*.22 and (
     (l['x']<column_right and l['right']>column_left and re.search(r'영역|문제지|홀수형|짝수형|제[1-5]교시',l['text']))
     or re.fullmatch(r'정답\s*및\s*해설',l['text'])
     or ('학력평가' in l['text'] and l['y']<p.rect.height*.14))]
    body_top=max([l['end']+3 for l in header_lines],default=45)
    y0=n['y']-3 if pi==n['page'] and c==n['col'] else body_top
    y1=nxt['y']-3 if nxt and pi==nxt['page'] and c==nxt['col'] else p.rect.height-40
    # Parallel question starts beneath an exam header delimit empty leading
    # columns. Never apply to explanations: their top may continue the prior item.
    header_rules=[a['rect'].y1 for a in p.get_drawings() if a['rect'].width>p.rect.width*.65 and a['rect'].height<2 and a['rect'].y0<p.rect.height*.22]
    if role=='question' and (header_lines or header_rules) and nxt and pi==nxt['page'] and c==nxt['col'] and not (pi==n['page'] and c==n['col']):
     firsts=[min(a['y'] for a in page_nodes if a['col']==cc) for cc in sorted({a['col'] for a in page_nodes})]
     ruled_top=any(0<min(firsts)-v<20 for v in header_rules)
     if len(firsts)>1 and max(firsts)-min(firsts)<3 and abs(nxt['y']-min(firsts))<3 and (header_lines or ruled_top):
      y0=y1
    x0=max(0,xs[c]-5);x1=xs[c+1]-.5 if c+1<len(xs) else p.rect.width-20
    # A new elective's answer grid belongs to neither the previous question nor its explanation.
    boundaries=[l['y']-3 for l in lines(p) if x0<=l['x']<x1 and y0<l['y']-3<y1 and ((role=='explanation' and elective_banner(l['text'])) or (role=='question' and re.fullmatch(r'단답형',l['text'])))]
    if boundaries:y1=min(boundaries);stopped=True
    if y1-y0<2:
     if stopped:break
     continue
    if (subject=='수학' and len(xs)==2) or (subject=='한국사' and ((role=='question' and len(xs)==2) or (role=='explanation' and len(xs)==1))):
     if c==0 and len(xs)==2:x1=min(x1,p.rect.width/2-2) if role=='question' else xs[1]-4
     trimmed=trim_math_segment(p,[x0,y0,x1,y1],role,history_footer=subject=='한국사')
     if trimmed is None:continue
     x0,y0,x1,y1=trimmed
    segments.append(dict(page=pi,rect=[round(x0/p.rect.width,6),round(max(0,y0)/p.rect.height,6),round(x1/p.rect.width,6),round(min(p.rect.height,y1)/p.rect.height,6)]))
    if stopped:break
  item={k:v for k,v in n.items() if k in ['kind','number','start','stop','section','text']};item['segments']=segments
  elective=next((e for e in ELECTIVES if e in variant),None)
  item['selected']=n['section'] in (None,'공통',elective) if elective else True
  item['section_verified']=not elective or n['section'] is not None
  out.append(item)
 return out,rejected

def region_text(doc,regions):
 return '\n'.join(doc[s['page']].get_text(clip=fitz.Rect(*[v*(doc[s['page']].rect.width if i%2==0 else doc[s['page']].rect.height) for i,v in enumerate(s['rect'])])) for s in regions)

def build(work,output):
 start=time.monotonic();old=json.loads((work/'pilot/manifest.json').read_text());root=Path(json.loads((work/'inventory.json').read_text())['source']);db=json.loads((work/'pilot/db_questions.json').read_text());by={(d['answer_key_version_id'],d['question_number']):d for d in db};items=[];sources={};stats=[]
 catalog={k['key_id']:k for k in json.loads((work/'manifest.json').read_text())['keys']}
 for r in old['reports']:
  k=catalog[r['key_id']];exam_title=f"{k['year']}년 {k['exam_month']}월 고{k['grade_level']} "+{'csat':'수능','evaluation_mock':'모의평가','national_mock':'학력평가'}[k['exam_type']]
  parsed={};docs={};roles={}
  for f in r['files']:
   sid=f['sha256'];path=root/f['path'];actual=hashlib.sha256(path.read_bytes()).hexdigest()
   if actual!=sid:raise ValueError('SOURCE_CHANGED')
   doc=fitz.open(path);docs[f['role']]=doc;roles[f['role']]=sid
   sources[sid]=dict(path=str(path),sha256=sid,pages=len(doc),role=f['role'],revision_evidence=f['source_revision_match'])
   parsed[f['role']],rejected=extract(doc,f['role'],r['variant'],r['subject'],r['question_count'])
   stats.append(dict(subject=r['subject'],role=f['role'],rejected=len(rejected),headings=sum(x['kind']=='question' and x['selected'] for x in parsed[f['role']])))
  for number in range(1,r['question_count']+1):
   d=by[(r['key_id'],number)];regions={};shared={};issues=[]
   for role in ['question','explanation']:
    ns=[n for n in parsed[role] if n['kind']=='question' and n['selected'] and n['number']==number]
    regions[role]=ns[0]['segments'] if len(ns)==1 else []
    if len(ns)!=1:issues.append(role.upper()+'_AMBIGUOUS_OR_MISSING')
    if any(not n['section_verified'] for n in ns):issues.append(role.upper()+'_ELECTIVE_UNCONFIRMED')
    shared[role]=[dict(id=digest([roles[role],n['segments']]),segments=n['segments'],start=n['start'],stop=n['stop']) for n in parsed[role] if n['kind']=='shared' and n['selected'] and n['start']<=number<=n['stop']]
   et=region_text(docs['explanation'],regions['explanation']);qt=region_text(docs['question'],regions['question'])
   found=re.findall(r'(?:정답|㛫⇋)\s*([①②③④⑤])',et)
   answers=[ord(c)-ord('①')+1 for c in found]
   answer_check='MATCH' if answers and set(answers)==set(d['accepted_answers']) else 'MISMATCH' if answers else 'NOT_EXTRACTED'
   points=re.findall(r'\[\s*(\d+(?:\.\d+)?)\s*점\s*\]',qt);point_check=point_evidence_status(points,d.get('points'))
   if answer_check!='MATCH':issues.append('ANSWER_'+answer_check)
   if point_check=='MISMATCH':issues.append('POINTS_MISMATCH')
   if r['subject']=='영어' and number<=17:issues.append('AUDIO_SEGMENT_NOT_VERIFIED')
   item=dict(id=d['question_id'],exam_id=r['exam_id'],exam_title=exam_title,key_id=r['key_id'],subject=r['subject'],variant=r['variant'],number=number,db=d,sources=roles,regions=regions,shared=shared,answer_check=answer_check,points_check=point_check,issues=issues,rights='NOT_VERIFIED',status='PENDING',publication_allowed=False,pipeline=VERSION)
   item['content_revision']=digest(item);items.append(item)
  for doc in docs.values():doc.close()
 output.mkdir(parents=True,exist_ok=True);payload=dict(pipeline=VERSION,items=items,sources=sources,stats=stats,seconds=time.monotonic()-start,publication_allowed=False)
 target=output/'review-input.json';target.write_text(json.dumps(payload,ensure_ascii=False,indent=2));print(json.dumps(dict(items=len(items),paired=sum(bool(i['regions']['question'] and i['regions']['explanation']) for i in items),answer_match=sum(i['answer_check']=='MATCH' for i in items),stats=stats,seconds=payload['seconds']),ensure_ascii=False))
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--work',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args();build(a.work,a.output)
