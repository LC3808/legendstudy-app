"""Measure only the approved pilot scope; extraction coverage is NOT accuracy."""
import argparse,json,time
from pathlib import Path
from review import ReviewStore
from refine import digest

def measure(manifest,state):
 start=time.monotonic();s=ReviewStore(manifest,state);segments=0;shared_refs=[];items=s.data['items']
 for i in items:
  for role in ['question','explanation']:
   for n in range(len(i['regions'][role])):s.render(i['id'],role,n);segments+=1
   ss=[seg for b in i['shared'][role] for seg in b['segments']]
   for n,seg in enumerate(ss):s.render(i['id'],role,n,True);shared_refs.append(digest([i['sources'][role],seg]))
 images=list(Path(state).glob('*.png'));size=sum(p.stat().st_size for p in images)
 report=dict(items=len(items),paired=sum(all(i['regions'].values()) for i in items),answer_matches=sum(i['answer_check']=='MATCH' for i in items),point_matches=sum(i['points_check']=='MATCH' for i in items),region_segments=segments,shared_segment_references=len(shared_refs),shared_unique_segment_candidates=len(set(shared_refs)),shared_identity_status='COORDINATE_CACHE_REUSE_ONLY_NOT_PHYSICAL_APPROVAL',render_seconds=time.monotonic()-start,image_files=len(images),image_bytes=size,visual_accuracy='NOT_TESTED',shared_accuracy='NOT_TESTED',explanation_accuracy='NOT_TESTED',review_seconds_per_item='NOT_TESTED',physical_unique_questions='NOT_VERIFIED',approved=0,expansion='HOLD_FOR_PILOT_REVIEW',storage_linear_estimate_bytes=round(size/len(items)*19535),storage_estimate_basis='Pilot mix extrapolation; includes unverified regions; excludes PDF/audio, no physical dedup saving claimed')
 s.db.close();return report
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--manifest',type=Path,required=True);p.add_argument('--state',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args();r=measure(a.manifest,a.state);a.output.write_text(json.dumps(r,ensure_ascii=False,indent=2));print(json.dumps(r))
