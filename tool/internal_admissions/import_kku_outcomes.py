"""One university-authored three-year public table. No inference of absent values.
PDF header/cell contract is deliberately narrow. Import time needs pdfplumber;
normal authenticated service only reads the structured source-matched artifact.
"""
import hashlib,json
from uuid import uuid5,NAMESPACE_URL
from official_data import value
SHA='2ed4ad70108073a0c1c8b5f06e22e8c1d22fd661dcb7f49978d0b4e968883328'

def extract(path,source):
 import pdfplumber
 if hashlib.sha256(path.read_bytes()).hexdigest()!=SHA or source['source_sha256']!=SHA:raise ValueError('SOURCE_HASH_MISMATCH')
 with pdfplumber.open(path) as pdf:
  if len(pdf.pages)!=1:raise ValueError('PAGE_CONTRACT')
  tables=pdf.pages[0].extract_tables()
  if len(tables)!=1:raise ValueError('TABLE_CONTRACT')
  table=tables[0]
  if len(table)!=36 or any(len(row)!=22 for row in table):raise ValueError('TABLE_SHAPE')
  if [table[0][x] for x in (4,10,16)]!=['2026학년도','2025학년도','2024학년도']:raise ValueError('YEAR_HEADER')
  if [table[2][x] for x in (7,8,13,14,19,20)]!=['50%cut','최저']*3:raise ValueError('METRIC_HEADER')
  return from_table(table,source),[]

def from_table(table,source):
 records=[]
 for ri,row in enumerate(table[3:],3):
  published_unit=row[1];unit=published_unit.replace('*','').strip()
  if not unit:raise ValueError('UNIT_REQUIRED')
  for year,base in ((2026,4),(2025,10),(2024,16)):
   route=dict(university_id=source['university_id'],university_name=source['university_name'],campus='GLOCAL',unit=unit,track='지역인재(정시)' if '지역인재' in unit else '정시모집(세부전형 미분리)',admission_year=year,phase='정시',selection_type='수능/실기(원문 미분리)',applicant_scope='regional' if '지역인재' in unit else 'other_route_as_published')
   route_id=str(uuid5(NAMESPACE_URL,json.dumps(route,ensure_ascii=False,sort_keys=True)))
   scale='csat_standard_score' if unit.startswith('의예과') else 'csat_percentile'
   metrics=[('recruitment_places','명','announced_recruitment'),('applicant_count','명','applicants'),('competition_ratio','대1','applicants_per_recruitment_place'),(scale+'_cut_50','점' if scale=='csat_standard_score' else '백분위','final_enrolled'),(scale+'_minimum','점' if scale=='csat_standard_score' else '백분위','final_enrolled'),('supplementary_last_rank','순위','final_enrolled_last_supplementary_number')]
   for offset,(key,label,population) in enumerate(metrics):
    ci=base+offset;number,status=value(row[ci] or '',key)
    locator=dict(section='PDF page 1',pdf_page=1,table_index=0,row_index=ri,column_index=ci,header=key,source_cell=row[ci],unit_as_published=published_unit)
    contract=dict(admission_year=year,curriculum=None,grade_regime=scale,applicant_scope=route['applicant_scope'],campus='GLOCAL',unit=unit,track=route['track'],population=population,metric_definition=key,metric_unit=label,denominator=None,rule_revision_id=None,source_stage='published_aggregate',comparison_allowed=False,blocked_reasons=['CSAT_OUTCOME_NOT_SCHOOL_GRADE','EXACT_RULE_REVISION_AND_POPULATION_DENOMINATOR_NOT_VERIFIED'])
    records.append(dict(id=str(uuid5(NAMESPACE_URL,route_id+':'+key+':'+source['source_sha256'])),route_id=route_id,route=route,source_id=source['id'],source_sha256=source['source_sha256'],metric_key=key,value=number,value_status=status,unit=label,population={'kind':population,'count':None},scheme_revision_id=None,revision=1,comparison_contract=contract,locator=locator,extraction_version='kku-pdf-1',verification_status='EXTRACTED_SOURCE_CELL_MATCHED'))
 return records
