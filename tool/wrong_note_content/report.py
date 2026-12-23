"""Publishable metadata only; no PDF text, images, credentials or student data."""
import argparse,json,csv,hashlib
from pathlib import Path
from collections import Counter,defaultdict
from inventory import sha

def main():
 a=argparse.ArgumentParser();a.add_argument('--work',type=Path,required=True);a.add_argument('--output',type=Path,required=True);a.add_argument('--observed-at',required=True);a=a.parse_args();w=a.work;o=a.output;o.mkdir(parents=True,exist_ok=True)
 m=json.loads((w/'manifest.json').read_text());inv=json.loads((w/'inventory.json').read_text());root=Path(inv['source']);summary=m['summary'];keys=[k for k in m['keys'] if k['status']!='EXCLUDED']
 changes=[f['path'] for f in inv['files'] if not(root/f['path']).exists() or sha(root/f['path'])!=f['sha256'] or (root/f['path']).stat().st_mtime_ns!=f['mtime_ns']]
 summary.update(source_protection=dict(original_files=len(inv['files']),original_bytes=sum(f['bytes'] for f in inv['files']),hash_or_mtime_changes=changes),observed_at_kst=a.observed_at,distinct_database_question_ids=json.loads((w/'db_aggregate.json').read_text())['distinct_question_ids'] if (w/'db_aggregate.json').exists() else 'NOT_VERIFIED',physical_unique_questions='NOT_VERIFIED',content_ready_questions=0,archive_files=sum(f['extension'] in ['.zip','.7z','.rar','.tar','.gz'] for f in inv['files']),audio_files=sum(f['extension'] in ['.mp3','.wav','.m4a','.ogg'] for f in inv['files']),low_text_pdfs=sum(f['extension']=='.pdf' and f.get('text_chars',0)<100 for f in inv['files']),damaged_pdfs=sum(f.get('pdf_status')=='ERROR' for f in inv['files']),subject_id_null=sum(k['subject_id'] is None for k in keys),by_grade_bytes={str(g):sum(f['bytes'] for f in m['files'] if f['grade']==g) for g in (1,2,3)})
 summary['source_candidate_coverage']={role:sum(bool(k[role+'_candidates']) for k in keys) for role in ['question','explanation']};summary['both_source_candidates']=sum(bool(k['question_candidates'] and k['explanation_candidates']) for k in keys)
 summary['ready_ratio_keys']=sum(k['status']=='READY' for k in keys)/len(keys)
 dup_bytes=sum(next(f['bytes'] for f in m['files'] if f['path']==v[0])*(len(v)-1) for v in summary['duplicate_groups']);summary['byte_duplicate_savings']=dup_bytes
 # Text-page identity is a review candidate, never a physical question identity.
 pg=defaultdict(list)
 for f in m['files']:
  if f.get('role')!='question' or f.get('exclude') or f['status']=='INVALID':continue
  for i,t in enumerate(json.loads((w/'text'/f"{f['sha256']}.json").read_text())):
   if len(t.strip())>200:pg[hashlib.sha256(t.encode()).hexdigest()].append((f['sha256'],i))
 groups=[list(set(v)) for v in pg.values() if len(set(v))>1];summary['identical_text_page_groups_candidate']=len(groups);summary['identical_text_page_redundancies_candidate']=sum(len(v)-1 for v in groups)
 summary['pilot_png_bytes']=sum(p.stat().st_size for p in (w/'pilot').glob('*.png'));summary['pilot_png_count']=len(list((w/'pilot').glob('*.png')))
 for name,data in [('source_manifest.jsonl',m['files']),('catalog_manifest.jsonl',m['keys'])]:
  (o/name).write_text('\n'.join(json.dumps(x,ensure_ascii=False,separators=(',',':')) for x in data)+'\n')
 (o/'summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2))
 # The snapshot carries no URLs/tokens/user records.
 (o/'catalog_snapshot.jsonl').write_text((w/'catalog.jsonl').read_text());(o/'resource_snapshot.jsonl').write_text((w/'resources.jsonl').read_text())
 with (o/'missing_candidates.csv').open('w') as fh:
  fields=['year','exam_month','grade_level','exam_type','exam_id','exam_subject_id','raw_subject_label','paper_variant','missing_question','missing_explanation'];wr=csv.DictWriter(fh,fieldnames=fields);wr.writeheader()
  for k in keys:
   if not k['question_candidates'] or not k['explanation_candidates']:wr.writerow({f:k.get(f) for f in fields[:-2]}|dict(missing_question=not bool(k['question_candidates']),missing_explanation=not bool(k['explanation_candidates'])))
 with (o/'exam_coverage.csv').open('w') as fh:
  wr=csv.writer(fh);wr.writerow(['year','month','grade','exam_type','exam_id','keys','READY','PARTIAL','UNMATCHED','question_rows'])
  for eid in sorted({k['exam_id'] for k in keys}):
   g=[k for k in keys if k['exam_id']==eid];k=g[0];c=Counter(x['status'] for x in g);wr.writerow([k['year'],k['exam_month'],k['grade_level'],k['exam_type'],eid,len(g),c['READY'],c['PARTIAL'],c['UNMATCHED'],sum(x['question_count'] for x in g)])
 pilot=json.loads((w/'pilot/manifest.json').read_text());db=json.loads((w/'pilot/db_questions.json').read_text());brief=[]
 for r in pilot['reports']:
  q=[q for q in db if q['answer_key_version_id']==r['key_id']];brief.append({k:v for k,v in r.items() if k!='files'}|dict(db_rows=len(q),db_numbers_present=all(x['question_number'] in {z['number'] for z in r['files'][0]['regions']} for x in q),files=[{k:v for k,v in f.items() if k!='regions'} for f in r['files']]))
 (o/'pilot_summary.json').write_text(json.dumps(dict(seconds=pilot['seconds'],reports=brief,publication_allowed=False,visual_review='PARTIAL; no complete item approved'),ensure_ascii=False,indent=2));print(json.dumps(summary,ensure_ascii=False,indent=2))
if __name__=='__main__':main()
