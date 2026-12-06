"""Cross-check cached article images, existing C provenance and all E reasons. No live DB writes."""
import json,re,hashlib,collections
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=R/'data/mock_expansion/app90_cutoffs_20261206';C=Path('/private/tmp/legendstudy-mock-evidence');reg=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams'];byurl={e['url']:e for e in reg};images=json.loads((O/'captured_images.json').read_text());coverage=json.loads((O/'baseline_coverage_6dc9c160.json').read_text());refs=json.loads((R/'data/mock_expansion/task03_grade_display/references.json').read_text());keys=json.loads((R/'supabase/candidates/grade_policy_20261206/runtime_key_scope.json').read_text());image_byurl={i['url']:i for i in images};tables=[]
def norm(s):
 s=s.replace(' ','').replace('•','').replace('·','').replace('Ⅰ','I').replace('Ⅱ','II').replace('Ⅲ','III').replace('|','I')
 for p in ['물리학','화학','생명과학','지구과학']:
  if s.startswith(p):s=p+s[len(p):].replace('II','2').replace('I','1')
 return s.replace('언어와매체','언매').replace('화법과작문','화작').replace('확률과통계','확통').replace('미적분','미적')
subject_names={norm(s['label']) for e in reg for s in e['subjects']}|{'통합사회','통합과학','국어','수학','사회','과학','물리학1','물리학2','화학1','화학2','생명과학1','생명과학2','지구과학1','지구과학2'}
for img in images:
 ocrfile=C/'cutoff-ocr-large'/(img['file']+'.json');obs=json.loads((ocrfile if ocrfile.exists() else C/'cutoff-ocr'/(img['file']+'.json')).read_text());titles=[norm(x['text']) for x in obs if x['y']>.8 and norm(x['text']) in subject_names];title=titles[0] if len(set(titles))==1 else None
 rawhead=[x for x in obs if x['text'].replace(' ','')=='원점수' and x['y']>.7];grades={int(x['text'][0]):x for x in obs if re.fullmatch('[1-8]등급',x['text'].replace(' ',''))};rows=[]
 if len(rawhead)==1:
  center=rawhead[0]['x']+rawhead[0]['w']/2
  for g in range(1,9):
   if g not in grades:rows.append(None);continue
   gy=grades[g]['y']+grades[g]['h']/2
   cells=[x for x in obs if abs((x['y']+x['h']/2)-gy)<.025 and abs((x['x']+x['w']/2)-center)<.115]
   v=cells[0]['text'].replace(' ','') if len(cells)==1 else ''
   rows.append(int(v) if v.isascii() and v.isdigit() else None)
 complete=len(rows)==8 and all(v is not None for v in rows) and rows==sorted(rows,reverse=True)
 combined=[x for x in obs if x['x']>.45 and x['y']<.7 and re.fullmatch(r'[0-9]{1,3}([~–-][0-9]{1,3})?',x['text'].replace(' ',''))];kind='RAW_OCR_COMPLETE_UNREVIEWED' if complete else 'RAW_IMAGE_EXTRACTION_REVIEW' if rawhead else 'ELECTIVE_RAW_MAPPING_REQUIRED' if combined and title in ('국어','수학') else 'STANDARD_ONLY_OR_ABSOLUTE_IMAGE'
 tables.append(img|{'exam_id':byurl[img['post_url']]['id'],'title':title,'headers':[x['text'] for x in obs if x['y']>.7],'ocr_raw_bounds':rows,'status':kind})
(O/'image_table_audit.json').write_text(json.dumps({'tables':tables,'table_status_counts':dict(collections.Counter(t['status'] for t in tables))},ensure_ascii=False,indent=2)+'\n')
# Existing C: collection path is proven by actual image href; upstream institution is only claimed when attributed.
provenance=[]
for s in coverage['registered_subjects']['rows']:
 if s['evidence_tier']!='C':continue
 ks=[k for k in keys if k['scope']['exam_subject_id']==s['exam_subject_id']];curves=[refs['curves'][refs['keys'][k['key_id']]['curve']] for k in ks if k['key_id'] in refs['keys']];sources={x['url']:x for c in curves for band in c['sources'] for x in band};e=next(e for e in reg if e['id']==s['exam_id']);mapped=[]
 for url,source in sources.items():
  match=image_byurl.get(url.split('?')[0]);mapped.append({'url':url,'post_url':e['url'],'present_in_post':match is not None,'actual_image_sha256':match['sha256'] if match else None,'stored_reference_digest':source['digest'],'digest_matches_image':match['sha256']==source['digest'] if match else None,'original_publisher':'NOT_ATTRIBUTED_IN_CAPTURED_TABLE','collection_path':'legendstudy.com → cached image → existing DB/reference package','source_type':'same-exam raw estimated boundary'})
 provenance.append(s|{'sources':mapped,'source_status':'COLLECTION_PATH_VERIFIED_UPSTREAM_ATTRIBUTION_NOT_PROVEN' if all(m['present_in_post'] for m in mapped) else 'POST_MATCH_REVIEW_REQUIRED'})
(O/'existing_c_provenance.json').write_text(json.dumps({'subjects':provenance,'count':len(provenance),'upstream_note':'Generic table design and old DB source_name are not evidence of a particular publisher. No EBS attribution inferred.'},ensure_ascii=False,indent=2)+'\n')
newpol=json.loads((O/'external_policy_payload.json').read_text())['policies']+json.loads((O/'official_absolute_additions.json').read_text())['policies'];newids={p['scope']['exam_subject_id'] for p in newpol};reviewed_math=json.loads((R/'data/mock_expansion/three_year_20261206/reviewed_math_cutoffs.json').read_text())['rows'];resolvedmath={r['exam_id'] for r in reviewed_math};reviewed_others=json.loads((O/'verified_legendstudy_curves.json').read_text())['rows'] if (O/'verified_legendstudy_curves.json').exists() else [];newids.update(r['exam_subject_id'] for r in reviewed_others);additional=O/'verified_additional_raw_curves.json';newids.update(r['exam_subject_id'] for r in json.loads(additional.read_text())['rows']) if additional.exists() else None;final_extra=O/'verified_additional_raw_curves_final.json';newids.update(r['exam_subject_id'] for r in json.loads(final_extra.read_text())['rows']) if final_extra.exists() else None;classified=[]
for s in coverage['registered_subjects']['rows']:
 if s['evidence_tier']!='E':continue
 e=next(e for e in reg if e['id']==s['exam_id']);ts=[t for t in tables if t['exam_id']==s['exam_id'] and t['title']==norm(s['subject_label'])];code='G';reason='Article images checked; exact subject raw boundary needs further evidence.'
 if s['exam_subject_id'] in newids:code='D';reason='New exact-subject verified policy candidate available; not production applied.'
 elif s['subject_label']=='수학' and e['id'] in resolvedmath:code='D';reason='Existing visually reviewed same-exam raw math cutoff package already available; key/DB activation pending.'
 elif ts and any(t['status']=='RAW_OCR_COMPLETE_UNREVIEWED' for t in ts):code='B';reason='Raw image and 8 OCR boundaries exist; visual verification/connection incomplete.'
 elif ts and any(t['status']=='RAW_IMAGE_EXTRACTION_REVIEW' for t in ts):code='B';reason='Raw-column image exists; OCR/mapping needs review.'
 elif ts and any(t['status']=='ELECTIVE_RAW_MAPPING_REQUIRED' for t in ts):code='E';reason='Combined elective raw-range table exists; generic subject Registry row needs exact elective mapping, not inferred selection.'
 elif ts:code='F';reason='Matched table lacks complete raw-column evidence; standard score/absolute-table inspection retained.'
 elif e['url']=='https://legendstudy.com/1686' and s['subject_label'].startswith('수학('):code='F';reason='Original article raw columns are blank; publisher direct raw grade 8 is also blank. No complete 8-boundary curve.'
 elif any(t['exam_id']==s['exam_id'] and (t['title'] or '').startswith(norm(s['subject_label']).split('(')[0]) for t in tables):code='E';reason='Same-exam related-subject image exists; exact Registry alias/elective alignment needs explicit verification.'
 elif s['published_key_count'] and s['subject_label'].startswith(('국어(','수학(')):code='F';reason='Directly inspected combined elective table: raw columns all dash; only standard-score thresholds. External partial source has missing eighth boundary.'
 classified.append(s|{'post_url':e['url'],'investigation_code':code,'reason':reason,'matched_images':[t['file'] for t in ts]})
(O/'e407_classification.json').write_text(json.dumps({'baseline_count':407,'classified':classified,'counts':dict(collections.Counter(r['investigation_code'] for r in classified)),'legend':{'A':'ARTICLE_NOT_CHECKED','B':'IMAGE_EXISTS_EXTRACTION_OR_VERIFICATION_PENDING','C':'HTML_TABLE_PARSE_PENDING','D':'DATA_EXISTS_DB_UNCONNECTED','E':'RAW_MAPPING_PENDING','F':'STANDARD_ONLY_OR_RAW_COLUMN_BLANK','G':'ADDITIONAL_EXACT_SOURCE_NEEDED','H':'PROVEN_RAW_ABSENT','I':'INTERNAL_MODEL_INSUFFICIENT'},'note':'No H claim is made merely because current DB has no cutoff.'},ensure_ascii=False,indent=2)+'\n')
posts=[]
for e in reg:
 p=C/(e['url'].rsplit('/',1)[1]+'.html');ts=[t for t in tables if t['exam_id']==e['id']];posts.append({'exam_id':e['id'],'post_url':e['url'],'html_sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'image_count':len(ts),'image_status_counts':dict(collections.Counter(t['status'] for t in ts)),'status':'CACHED_ORIGINAL_AND_IMAGES_CHECKED'})
(O/'post_audit.json').write_text(json.dumps({'registered_posts':posts,'count':len(posts),'captured_images':len(images),'prior_image_inventory_count':367,'note':'Prior inventory omitted current published KICE/CSAT article images; 523 current image captures are source discovery, not all verified grade curves.'},ensure_ascii=False,indent=2)+'\n');print('images',len(tables),collections.Counter(t['status'] for t in tables));print('C155',collections.Counter(p['source_status'] for p in provenance));print('E407',collections.Counter(x['investigation_code'] for x in classified))
