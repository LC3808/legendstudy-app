"""Rebuild exact public facts from hash-validated archive; no network or pupils."""
import argparse,json
from pathlib import Path
from official_data import extract_outcomes

def build(sources,archive):
 records=[];skipped=[]
 for source in sources:
  if source.get('content_kind')!='html' and source.get('source_stage')!='outcomes_pdf':continue
  path=(archive/source['archive_relative']).resolve()
  if not path.is_relative_to(archive.resolve()):raise ValueError('ARCHIVE_PATH')
  if source.get('source_stage')=='outcomes_pdf':
   from import_kku_outcomes import extract
   rows,gaps=extract(path,source)
  else:rows,gaps=extract_outcomes(path.read_bytes(),source)
  records+=rows;skipped +=[{**g,'source_id':source['id']} for g in gaps]
 return dict(schema_version=1,synthetic=False,source_kind='official_public_aggregate',collected_on='2026-12-12',sources=sources,records=records,skipped=skipped,comparison_enabled=False,prediction_enabled=False)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--manifest',type=Path,required=True);p.add_argument('--archive',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
 data=build(json.loads(a.manifest.read_text())['sources'],a.archive)
 a.output.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n');print(len(data['records']))
