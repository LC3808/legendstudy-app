"""Offline layout pilot: candidate regions only. Every output is publication-blocked."""
import argparse,json,re,time,hashlib
from pathlib import Path
import pymupdf as fitz
from map_catalog import clean

def anchors(doc):
 result=[];shared=[]
 for p in doc:
  for b in p.get_text('dict',flags=fitz.TEXTFLAGS_TEXT)['blocks']:
   for line in b.get('lines',[]):
    text=''.join(s['text'] for s in line['spans']).strip();x0,y0,x1,y1=line['bbox'];col=0 if x0<p.rect.width/2 else 1
    n=re.match(r'^(\d{1,2})\.\s*(?!\d)',text)
    if n and 1<=int(n[1])<=50:
     result.append(dict(number=int(n[1]),page=p.number,col=col,y=y0,x=x0,text=text[:100]))
    group=re.search(r'\[(\d{1,2})\s*[~～∼－-]\s*(\d{1,2})\]',text)
    if group:shared.append(dict(start=int(group[1]),end=int(group[2]),page=p.number,col=col,y=y0,text=text[:150]))
 return sorted(result,key=lambda a:(a['page'],a['col'],a['y'])),shared

def make_regions(doc,aa):
 out=[]
 for i,a in enumerate(aa):
  nxt=aa[i+1] if i+1<len(aa) else None;segs=[]
  start=a['page']*2+a['col'];end=nxt['page']*2+nxt['col'] if nxt else start
  for pos in range(start,end+1):
   p=doc[pos//2];c=pos%2;w,h=p.rect.width,p.rect.height
   y0=max(35,a['y']-3) if pos==start else 45
   y1=nxt['y']-3 if nxt and pos==end else h-40
   if y1<=y0:continue
   right_starts=[v['x'] for v in aa if v['page']==pos//2 and v['col']==1]
   divider=min(right_starts)-5 if right_starts else w/2
   left_starts=[v['x'] for v in aa if v['page']==pos//2 and v['col']==0]
   left=min(left_starts)-5 if left_starts else 25
   rect=[max(0,left if c==0 else divider),y0,min(w,divider if c==0 else w-25),y1]
   segs.append(dict(page=pos//2,rect=[round(rect[0]/w,6),round(rect[1]/h,6),round(rect[2]/w,6),round(rect[3]/h,6)]))
  out.append(dict(number=a['number'],segments=segs,review='NOT_REVIEWED',issues=['COLUMN_BOUNDARY_AND_CONDITIONS_REQUIRE_VISUAL_REVIEW']))
 return out

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--work',type=Path,required=True);a=ap.parse_args();w=a.work;m=json.loads((w/'manifest.json').read_text());root=Path(json.loads((w/'inventory.json').read_text())['source']);dest=w/'pilot';dest.mkdir(exist_ok=True);reports=[];start=time.monotonic()
 for sub in ['국어','수학','영어','한국사','한국지리','지구과학1','통합사회','통합과학','한문','일본어']:
  keys=[k for k in m['keys'] if k['subject_normalized']==sub and k['status']!='EXCLUDED' and k['question_candidates'] and k['explanation_candidates']];keys.sort(key=lambda k:(-k['year'],k['exam_type']!='csat',-k['grade_level']))
  if not keys:reports.append(dict(subject=sub,status='NO_SOURCE_PAIR'));continue
  k=keys[0];files=[]
  for role in ['question','explanation']:
   candidates=k[role+'_candidates'];candidates.sort(key=lambda c:(not c['internal_identity'],not c['variant_confirmed']));f=candidates[0];doc=fitz.open(root/f['path']);aa,shared=anchors(doc);regions=make_regions(doc,aa);nums=[x['number'] for x in aa];slug=k['key_id']+'-'+role
   # Original-page overview plus first two question crops; no silent bulk publishing.
   doc[0].get_pixmap(matrix=fitz.Matrix(.75,.75)).save(dest/(slug+'-page.png'))
   for j,item in enumerate(regions[:2]):
    for z,seg in enumerate(item['segments']):
     page=doc[seg['page']];r=seg['rect'];clip=fitz.Rect(r[0]*page.rect.width,r[1]*page.rect.height,r[2]*page.rect.width,r[3]*page.rect.height)
     page.get_pixmap(matrix=fitz.Matrix(1.5,1.5),clip=clip).save(dest/f'{slug}-q{item["number"]}-{j}-{z}.png')
   files.append(dict(role=role,path=f['path'],sha256=f['sha256'],key_id=k['key_id'],answer_key_revision=k['answer_key_revision'],source_revision_match=f['answer_key_revision_match'],anchors=len(nums),unique_numbers=len(set(nums)),missing_numbers=sorted(set(range(1,k['question_count']+1))-set(nums)),duplicate_numbers=sorted(n for n in set(nums) if nums.count(n)>1),shared_blocks=shared,regions=regions,visual_review='NOT_REVIEWED',answer_points_comparison='NOT_TESTED',publication_allowed=False))
   doc.close()
  reports.append(dict(subject=sub,exam_id=k['exam_id'],key_id=k['key_id'],variant=k['paper_variant'],question_count=k['question_count'],files=files,status='CANDIDATE_REVIEW_REQUIRED'))
 out=dict(schema_version=1,pipeline='pdf-text-vector-candidate-v1',seconds=time.monotonic()-start,reports=reports,publication_allowed=False,requires=['source identity','shared block completeness','elective disambiguation','answer and points comparison','visual approval','rights approval'])
 (dest/'manifest.json').write_text(json.dumps(out,ensure_ascii=False,indent=2));print(json.dumps({r['subject']:[(f['role'],f['anchors'],f['missing_numbers'],f['duplicate_numbers']) for f in r.get('files',[])] for r in reports},ensure_ascii=False));print('seconds',out['seconds'])
if __name__=='__main__':main()
