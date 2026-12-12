"""Conservative offline mapping. Filename proposes; content/hash confirms. No publisher."""
import json,re,unicodedata,hashlib
from pathlib import Path
from collections import Counter,defaultdict
import argparse

def clean(t):
 t=unicodedata.normalize('NFKC',t).lower().replace('ⅱ','2').replace('ⅰ','1').replace('ii','2')
 t=re.sub(r'(?<=[가-힣])i(?![a-z])','1',t);return re.sub(r'[\s·,._()\-]','',t)
VOC=['성공적인직업생활','농업기초기술','공업일반','상업경제','수산해운산업기초','인간발달','직업탐구']
FOREIGN=['독일어','프랑스어','스페인어','중국어','일본어','러시아어','아랍어','베트남어','한문']
SOC=['생활과윤리','윤리와사상','한국지리','세계지리','동아시아사','세계사','경제','정치와법','사회문화']
SCI=['물리학2','화학2','생명과학2','지구과학2','물리학1','화학1','생명과학1','지구과학1']
ALL=VOC+FOREIGN+SOC+SCI+['물리학','생명과학','지구과학','화학']+['통합사회','통합과학','국어','수학','영어','한국사','사회탐구','과학탐구','사회','과학']
def subject(t):
 t=clean(t).replace('물리2','물리학2').replace('물리1','물리학1')
 for a in ALL:
  if a in t:return a+'1' if a in ['물리학','생명과학','지구과학','화학'] else a
 if any(a in t for a in ['화작','언매','화법과작문','언어와매체']):return '국어'
 if any(a in t for a in ['미적','확통','기하','확률과통계']):return '수학'
 return None
def excluded(sub,typ):
 return 'VOCATIONAL' if sub in VOC else 'NON_CSAT_FOREIGN' if sub in FOREIGN and typ!='csat' else None

def file_meta(f,texts,years=(2024,2025,2026)):
 name=f['display_path'];m=re.search(r'(20\d{2})(년|학년도)',name);grade=int(name[0]) if name[0] in '123' else None
 if not m:return {'reason':'NO_YEAR'}
 year=int(m[1]);academic=year if m[2]=='학년도' else None
 csat='수능' in name or ('대학수학능력시험' in name and '모의' not in name)
 
 mo=re.search(r'(\d{1,2})월',name);month=int(mo[1]) if mo else 11 if csat else None
 typ='csat' if csat else 'evaluation_mock' if grade==3 and month in (6,9) else 'national_mock'
 if academic and typ in ('csat','evaluation_mock'):year-=1
 if not academic and typ in ('csat','evaluation_mock'):academic=year+1
 sub=subject(name.split('/',1)[-1]);n=clean(name)
 role='script' if '대본' in n else 'explanation' if '해설' in n else 'answer' if '정답' in n else 'question' if '문제' in n else 'unknown'
 h='\n'.join(texts[:2]);hc=clean(h)
 # Do not use plain filename as final exam/subject identity.
 expected=academic if typ in ('csat','evaluation_mock') else year
 year_ok=str(expected) in h and ('학년도' in h or '학력평가' in h or '능력시험' in h)
 type_ok=('모의평가' in hc) if typ=='evaluation_mock' else ('대학수학능력시험' in hc and '모의평가' not in hc) if typ=='csat' else ('전국연합' in hc or '학력평가' in hc)
 month_ok=typ=='csat' or bool(re.search(fr'(?<!\d){month}\s*월',h))
 grade_ok=typ in ('csat','evaluation_mock') or bool(re.search(fr'고\s*{grade}|{grade}\s*학년',h))
 # Subject phrase anywhere in first 2 pages is evidence candidate; visual approval remains separate.
 aliases={'사회':['사회','사회탐구'],'과학':['과학','과학탐구'],'물리학1':['물리학1','물리학i','물리학'],'화학1':['화학1','화학i','화학'],'생명과학1':['생명과학1','생명과학i','생명과학'],'지구과학1':['지구과학1','지구과학i','지구과학']}
 explicit=[subject(x) for x in re.findall(r'영역\s*[(（]([^）)]{2,40})[)）]', re.sub(r'\s+','',h))]
 mismatch=bool(sub and explicit and sub not in explicit and any(x in SOC+SCI for x in explicit))
 sub_ok=sub is not None and any(s in hc for s in aliases.get(sub,[sub]))
 role_ok=(('문제지' in hc or len(re.findall(r'(?m)^\d{1,2}\.',h))>=5) if role=='question' else (len(h)>700 and any(v in hc for v in ['해설','출제의도','오답피하기'])) if role=='explanation' else '정답표' in hc if role=='answer' else '대본' in hc if role=='script' else False)
 # All-subject files need section mapping; never use a generic bundle as every subject's explanation.
 return dict(year=year,academic_year=academic,grade=grade,month=month,exam_type=typ,subject=sub,role=role,content_exam_confirmed=year_ok and type_ok and month_ok and grade_ok,content_subject_confirmed=sub_ok,content_mismatch=mismatch,content_role_confirmed=role_ok,checks=dict(year=year_ok,type=type_ok,month=month_ok,grade=grade_ok,subject=sub_ok),exclude=excluded(sub,typ) or ('OUTSIDE_YEAR' if year not in years else None))
def main():
 a=argparse.ArgumentParser();a.add_argument('--work',type=Path,required=True);a.add_argument('--canonical',type=Path,required=True);a.add_argument('--years',type=int,nargs='+',default=[2024,2025,2026]);a=a.parse_args();w=a.work
 inv=json.loads((w/'inventory.json').read_text());ks=[json.loads(l) for l in (w/'catalog.jsonl').read_text().splitlines()];rs=[json.loads(l) for l in (w/'resources.jsonl').read_text().splitlines()];units=json.loads(a.canonical.read_text())['units'];files=[]
 for f in inv['files']:
  if f['extension']!='.pdf':continue
  texts=json.loads((w/'text'/f"{f['sha256']}.json").read_text()) if f.get('pdf_status')=='PARSED_RENDERED' else []
  f={k:v for k,v in f.items() if k not in ['header','pages']};f.update(file_meta(f,texts,a.years));f['status']='INVALID' if f.get('pdf_status')!='PARSED_RENDERED' or f.get('content_mismatch') else 'EXCLUDED' if f.get('exclude') else 'UNMATCHED';files.append(f)
 rows=[]
 for k in ks:
  sub=subject(k['raw_subject_label']);k['subject_normalized']=sub;k['excluded_reason']=excluded(sub,k['exam_type']);k['question_candidates']=[];k['explanation_candidates']=[];k['answer_candidates']=[];k['script_candidates']=[]
  for f in files:
   if f['status'] in ('INVALID','EXCLUDED'):continue
   if (f.get('year'),f.get('grade'),f.get('month'),f.get('exam_type'),f.get('subject')) != (k['year'],k['grade_level'],k['exam_month'],k['exam_type'],sub):continue
   role=f.get('role');field={'question':'question_candidates','explanation':'explanation_candidates','answer':'answer_candidates','script':'script_candidates'}.get(role)
   if not field:continue
   digest_match=f['sha256'] in [k.get('source_digest'),k.get('points_source_digest')]
   verified=(f.get('content_exam_confirmed') and f.get('content_subject_confirmed') or digest_match) and f.get('content_role_confirmed',False)
   # Variant identity is not inferred from a common subject filename.
   txt=clean('\n'.join(json.loads((w/'text'/f"{f['sha256']}.json").read_text())))
   v=k['paper_variant'];elective=next((x for x in ['화법과 작문','언어와 매체','확률과 통계','미적분','기하'] if x in v),None)
   variant_ok=not elective or clean(elective) in txt
   if '짝수형' in v and '짝수형' not in txt:variant_ok=False
   if '홀수형' in v and '홀수형' not in txt:variant_ok=False
   filename_elective=next((z for z in ['화작','언매','확통','미적','기하'] if z in clean(f['display_path'])),None)
   if elective and filename_elective and {'화작':'화법과 작문','언매':'언어와 매체','확통':'확률과 통계','미적':'미적분','기하':'기하'}[filename_elective]!=elective:variant_ok=False
   resource_type={'question':['question'],'explanation':['explanation','answer_explanation'],'answer':['answer','answer_explanation'],'script':['listening_script']}.get(role,[])
   r_candidates=[r for r in rs if r['exam_id']==k['exam_id'] and r['resource_type'] in resource_type and (r['exam_subject_id']==k['exam_subject_id'] or (r['exam_subject_id'] is None and subject(r['title'] or r['source_label'] or '')==sub))]
   resource_ids=[r['id'] for r in r_candidates]
   entry=dict(path=f['path'],sha256=f['sha256'],internal_identity=bool(verified),variant_confirmed=variant_ok,resource_ids=resource_ids,resource_binding='CANDIDATE_ONLY' if len(resource_ids)!=1 else 'EXACT_CATALOG_SCOPE',answer_key_revision_match='SOURCE_HASH_MATCH' if digest_match else 'NOT_TESTED')
   k[field].append(entry)
  def ready(field):return any(x['internal_identity'] and x['variant_confirmed'] and len(x['resource_ids'])==1 for x in k[field])
  k['catalog_gaps']=['SUBJECT_ID_NULL'] if k['subject_id'] is None else []
  k['status']='EXCLUDED' if k['excluded_reason'] else 'READY' if not k['catalog_gaps'] and ready('question_candidates') and ready('explanation_candidates') else 'PARTIAL' if ready('question_candidates') or ready('explanation_candidates') else 'UNMATCHED'
  k['question_content_status']='NOT_BUILT';k['rights_status']='NOT_VERIFIED';k['publication_allowed']=False;rows.append(k)
  for field in ['question_candidates','explanation_candidates','answer_candidates','script_candidates']:
   for e in k[field]:
    f=next(f for f in files if f['path']==e['path']);f.setdefault('key_candidates',[]).append(k['key_id'])
    if f['status'] not in ('INVALID','EXCLUDED') and e['internal_identity'] and e['variant_confirmed'] and len(e['resource_ids'])==1:f['status']='READY' if k['status']=='READY' else ('READY' if f['status']=='READY' else 'PARTIAL')
 included=[k for k in rows if k['status']!='EXCLUDED'];ids={k['key_id'] for k in included};groups=defaultdict(list)
 for f in files:groups[f['sha256']].append(f['path'])
 summary=dict(files=len(files),pdf_bytes=sum(f['bytes'] for f in files),unique_pdf_hashes=len(groups),duplicate_groups=[v for v in groups.values() if len(v)>1],by_grade=dict(Counter(f.get('grade') for f in files)),by_year=dict(Counter(f.get('year') for f in files)),by_role=dict(Counter(f.get('role') for f in files)),by_subject=dict(Counter(str(f.get('subject')) for f in files)),by_exam=dict(Counter(f"{f.get('year')}-{f.get('month'):02} G{f.get('grade')} {f.get('exam_type')}" for f in files)),file_status=dict(Counter(f['status'] for f in files)),key_status=dict(Counter(k['status'] for k in rows)),included_keys=len(included),included_exams=len({k['exam_id'] for k in included}),included_exam_subject_ids=len({k['exam_subject_id'] for k in included}),included_canonical_units=sum(bool(ids.intersection(u['operational_key_ids'])) for u in units),included_question_rows=sum(k['question_count'] for k in included),excluded_keys=len(rows)-len(included),excluded_question_rows=sum(k['question_count'] for k in rows if k['status']=='EXCLUDED'),source_seconds=inv['duration_seconds'],pages=sum(f.get('page_count',0) for f in files),rights='NOT_VERIFIED',published=0)
 (w/'manifest.json').write_text(json.dumps(dict(schema_version=1,files=files,keys=rows,summary=summary),ensure_ascii=False,indent=2));(w/'summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2));print(json.dumps(summary,ensure_ascii=False,indent=2))
if __name__=='__main__':main()
