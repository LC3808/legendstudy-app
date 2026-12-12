"""Incremental catalog hash evidence; never re-survey or relax variant gates."""
import argparse,copy,json
from collections import Counter
from pathlib import Path

def refine(manifest,resources):
 out=copy.deepcopy(manifest); fetched={r['id']:r for r in resources if r['status']=='FETCHED'}; upgrades=0
 for key in out['keys']:
  if key['status'] in ('READY','EXCLUDED'):continue
  for field in ['question_candidates','explanation_candidates']:
   for c in key[field]:
    matches=[rid for rid in c['resource_ids'] if rid in fetched and fetched[rid].get('sha256')==c['sha256']]
    if len(matches)==1:
     c['internal_identity']=True;c['resource_ids']=matches;c['resource_binding']='VERIFIED_PUBLIC_RESOURCE_SHA256';c['identity_evidence']='Scoped catalog resource bytes equal local PDF SHA256'
  def ready(field):return any(c['internal_identity'] and c['variant_confirmed'] and len(c['resource_ids'])==1 for c in key[field])
  if ready('question_candidates') and ready('explanation_candidates') and not key['catalog_gaps']:
   key['status']='READY';upgrades+=1
 out['refinement']={'previous_ready':sum(k['status']=='READY' for k in manifest['keys']),'hash_verified_upgrades':upgrades,'status_counts':dict(Counter(k['status'] for k in out['keys'])),'physical_unique_questions':'NOT_VERIFIED','publication_allowed':False}
 return out
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--manifest',type=Path,required=True);p.add_argument('--resources',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args();out=refine(json.loads(a.manifest.read_text()),json.loads(a.resources.read_text()));a.output.write_text(json.dumps(out,ensure_ascii=False,indent=2));print(json.dumps(out['refinement']))
