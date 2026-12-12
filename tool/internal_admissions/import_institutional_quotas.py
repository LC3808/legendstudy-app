"""Extract selected, explicit single-university pages from acquired Adiga 4-1.
Requires pdfplumber at operator time. No network; no ambiguous aggregate totals
or inference that published quota zero means no recruitment/carryover.
"""
import argparse,hashlib,json,re
from pathlib import Path
from uuid import uuid5,NAMESPACE_URL
SHA='51b01215ae6492fef4872d55b696a535dc454ecd0a99a305f61d3e59ab64e87d'
SCOPES={7:('가천대학교','a9e38cdc-9593-4c60-b8a6-698133f48518'),26:('건국대학교','77fe30b2-f693-4612-a6d3-50e8be5c8f6c'),234:('연세대학교','9076637b-d827-5bb6-8e4e-954bd2a05805'),295:('중앙대학교','ffad67a6-107f-47b7-a1cb-ab61687ffb9f')}
def parse_units(text):
 text=text.replace('\n','').strip();result=[];end=0
 for match in re.finditer(r'([^:]+):(\d+)(?:,|$)',text):
  if match.start()!=end:raise ValueError('AMBIGUOUS_UNIT_QUOTA')
  result.append((match[1],int(match[2])));end=match.end()
 if end!=len(text) or not result:raise ValueError('AMBIGUOUS_UNIT_QUOTA')
 return result

def extract(path):
 import pdfplumber
 if hashlib.sha256(path.read_bytes()).hexdigest()!=SHA:raise ValueError('SOURCE_HASH_MISMATCH')
 records=[];skipped=[]
 with pdfplumber.open(path) as pdf:
  for page_no,(university,university_id) in SCOPES.items():
   page=pdf.pages[page_no-1]
   names={w['text'] for w in page.extract_words() if '대학교' in w['text']}
   if names!={university}:raise ValueError('PAGE_UNIVERSITY_AMBIGUOUS')
   for ti,table in enumerate(page.extract_tables()):
    if table[0]!=['대학명','지역','캠퍼스','모집시기','정원구분','전형유형','전형명','모집단위별 모집인원','합계']:continue
    region=campus=None
    for ri,row in enumerate(table[1:],1):
     if len(row)!=9 or not row[6] or not row[7]:continue
     region=row[1] or region;campus=row[2] or campus
     if not region or not campus:skipped.append(dict(page=page_no,row=ri,reason='SOURCE_CAMPUS_UNKNOWN'));continue
     try:units=parse_units(row[7])
     except ValueError:skipped.append(dict(page=page_no,row=ri,reason='UNIT_QUOTA_PARSE'));continue
     for ui,(unit,quota) in enumerate(units):
      locator=dict(pdf_page=page_no,table_index=ti,row_index=ri,column_index=7,unit_index=ui,source_cell=unit+':'+str(quota))
      records.append(dict(id=str(uuid5(NAMESPACE_URL,SHA+json.dumps(locator,sort_keys=True,ensure_ascii=False))),university_id=university_id,university_name=university,region_as_published=region,campus_as_published=campus,campus_mapping_status='NOT_INFERRED_FROM_MAIN_BRANCH_LABEL',admission_year=2028,phase=row[3],quota_scope=row[4],selection_type=row[5].replace('\n',''),track=row[6],unit=unit,metric_key='planned_recruitment_places',value=str(quota),metric_unit='명',applicant_scope='rural' if '농어촌' in row[6] else 'other_route_as_published',source_id='adiga-2028-summary-1',source_sha256=SHA,locator=locator,verification_status='INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED',university_original_crosscheck='PENDING',rule_catalog_enabled=False))
 return dict(schema_version=1,synthetic=False,admission_year=2028,source_id='adiga-2028-summary-1',data_as_of='2026-10-20',published_on='2026-12-10',collected_on='2026-12-12',records=records,skipped=skipped,zero_quota_notice='Published zero may represent unannounced/carryover recruitment; never infer no recruitment.',coverage='Four selected pages only; not university-wide totals or all-university coverage.')
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--pdf',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args();data=extract(a.pdf);a.output.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n');print(json.dumps(dict(records=len(data['records']),skipped=len(data['skipped'])),ensure_ascii=False))
