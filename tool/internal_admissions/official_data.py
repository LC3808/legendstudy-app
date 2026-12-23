"""Versioned public aggregate facts. No student input, guessing or 9→5 conversion.

The importer maps the existing official_outcome_statistics comparison_contract.
Original HTML/PDF stays in the existing hash archive, never copied into Git.
"""
from html.parser import HTMLParser
from decimal import Decimal
from hashlib import sha256
from pathlib import Path
from uuid import uuid5,NAMESPACE_URL
import json,re

VERSION='adiga-table-v1'
DATA=Path(__file__).resolve().parents[2]/'data/internal_admissions'

def compact(value):return re.sub(r'\s+','',value).replace('％','%')

class PublicTables(HTMLParser):
 def __init__(self):
  super().__init__();self.tables=[];self.stack=[];self.section='';self.sections={};self.section_prefix={};self.skip=0
 def handle_starttag(self,tag,attrs):
  a=dict(attrs)
  if tag in ('script','style'):self.skip+=1
  if a.get('id','').startswith('con_'):
   self.section_prefix[a['id']]=self.sections.get(self.section,'')[-500:]
   self.section=a['id'];self.sections.setdefault(self.section,'')
  if tag=='table':
   if self.stack:self.stack[-1]['nested']=True
   self.stack.append(dict(section=self.section,rows=[],cell=None,nested=False))
  if not self.stack:return
  t=self.stack[-1]
  if tag=='tr':t['rows'].append([])
  if tag in ('td','th'):
   rs=int(a.get('rowspan','1'));cs=int(a.get('colspan','1'))
   if not(1<=rs<=500 and 1<=cs<=100):raise ValueError('TABLE_SPAN_BUDGET')
   t['cell']=dict(text='',rowspan=rs,colspan=cs)
  if tag=='br' and t['cell'] is not None:t['cell']['text']+=' '
 def handle_data(self,data):
  if self.skip:return
  self.sections[self.section]=self.sections.get(self.section,'')+data
  if self.stack and self.stack[-1]['cell'] is not None:self.stack[-1]['cell']['text']+=data
 def handle_endtag(self,tag):
  if tag in ('script','style'):self.skip=max(0,self.skip-1)
  if tag in ('td','th') and self.stack:
   t=self.stack[-1];cell=t['cell']
   if cell is not None and t['rows']:
    cell['text']=re.sub(r'\s+',' ',cell['text']).strip();t['rows'][-1].append(cell);t['cell']=None
  if tag=='table' and self.stack:
   t=self.stack.pop();t.pop('cell');self.tables.append(t)
 @staticmethod
 def grid(table):
  pending={};result=[]
  for raw in table['rows']:
   row={k:v[0] for k,v in pending.items()};pending={k:(v[0],v[1]-1) for k,v in pending.items() if v[1]>1};col=0
   for cell in raw:
    while col in row:col+=1
    for c in range(col,col+cell['colspan']):
     if c in row:raise ValueError('TABLE_OVERLAP')
     row[c]=cell['text']
     if cell['rowspan']>1:pending[c]=(cell['text'],cell['rowspan']-1)
    col+=cell['colspan']
   result.append([row.get(i,'') for i in range(max(row,default=-1)+1)])
  return result

def value(text,metric_key=None):
 raw=text.strip().replace(',','')
 if metric_key=='competition_ratio':
  ratio=re.fullmatch(r'([0-9]+(?:\.[0-9]+)?)\s*:\s*1',raw)
  if ratio:raw=ratio[1]
 if raw in ('','-','–','—','*','**','미공개'):return None,'not_disclosed'
 # Do not convert suppressed/range/annotated cells or infer a numerator from a ratio.
 if not re.fullmatch(r'[0-9]+(?:\.[0-9]+)?',raw):return None,'unparsed'
 n=Decimal(raw)
 if n<0 or n>10000000:raise ValueError('VALUE_RANGE')
 return format(n,'f'),'reported'

def metric(header):
 h=compact(header)
 if '충원합격순위' in h:return 'supplementary_last_rank','순위','final_supplementary_offer_rank'
 if '경쟁률' in h:return 'competition_ratio','대1','applicants_per_recruitment_place'
 if '모집인원' in h:return 'recruitment_places','명','announced_recruitment'
 if '등록인원' in h:return 'final_enrolled_count','명','final_enrolled'
 if '지원인원' in h:return 'applicant_count','명','applicants'
 if '총점(학생부)' in h:return 'conversion_maximum','점','score_scale'
 quantile=next((q for q in ('50','70','90') if q+'%' in h),None)
 if quantile and ('등급' in h or '학생부교과성적' in h) and '환산점수' not in h:return 'school_grade_cut_'+quantile,'등급','final_enrolled'
 if quantile and ('환산' in h):return 'converted_score_cut_'+quantile,'점','final_enrolled'
 if '평균' in h and '등급' in h:return 'school_grade_mean','등급','final_enrolled'
 return None

def extract_outcomes(content,source):
 if sha256(content).hexdigest()!=source['source_sha256']:raise ValueError('SOURCE_HASH_MISMATCH')
 doc=PublicTables();doc.feed(content.decode('utf-8'));records=[];skipped=[]
 for index,table in enumerate(doc.tables):
  section=table['section']
  if section not in ('con_22','con_32') or table['nested']:continue
  rows=doc.grid(table)
  if len(rows)<4 or not rows[0] or compact(rows[0][0])!='모집단위':continue
  section_text=doc.section_prefix.get(section,'')+doc.sections.get(section,'')
  years=set(re.findall(r'(20\d{2})\s*학년도\s*전형\s*결과',section_text))
  years.update(re.findall(r'\[\s*(20\d{2})\s*학년도\s*\]',section_text))
  years.update(re.findall(r'\[\s*(20\d{2})\s*학년도\s*수시모집\s*전형',section_text))
  if len(years)!=1:skipped.append(dict(table=index,reason='OUTCOME_YEAR_NOT_EXPLICIT'));continue
  year=int(next(iter(years)))
  # Locate data by numeric quota; there may be two text columns for grouped units.
  start=next((i for i,row in enumerate(rows) if i>0 and any(re.fullmatch(r'[0-9]+',x.replace(',','')) for x in row[1:]) and compact(row[0]) not in ('모집단위','구분')),None)
  if start is None:continue
  headers=['|'.join(dict.fromkeys(row[c] for row in rows[:start] if c<len(row))) for c in range(max(map(len,rows[:start])))]
  columns={i:metric(h) for i,h in enumerate(headers) if metric(h)}
  if not columns:continue
  first_number=min(columns)
  tracks=[x for x in rows[0][first_number:] if compact(x) not in ('모집단위','구분')]
  track=next(iter(tracks),'')
  if not track:skipped.append(dict(table=index,reason='TRACK_UNKNOWN'));continue
  for ri,row in enumerate(rows[start:],start=start):
   if len(row)!=len(headers):skipped.append(dict(table=index,row=ri,reason='COLUMN_COUNT'));continue
   unit=' / '.join(dict.fromkeys(x.strip() for x in row[:first_number] if x.strip()))
   if not unit or unit in ('계','합계','소계'):continue
   route=dict(university_id=source['university_id'],university_name=source['university_name'],campus=source.get('campus'),unit=unit,track=track,admission_year=year,phase='not_explicitly_resolved',selection_type='종합' if section=='con_22' else '교과/기타(원문전형명)',applicant_scope='rural' if '농어촌' in track else 'other_route_as_published')
   route_id=str(uuid5(NAMESPACE_URL,json.dumps(route,ensure_ascii=False,sort_keys=True)))
   for ci,(key,unit_label,population) in columns.items():
    number,status=value(row[ci],key)
    locator=dict(section=section,table_index=index,row_index=ri,column_index=ci,header=headers[ci],source_cell=row[ci])
    contract=dict(admission_year=year,source_page_year=source['portal_year'],curriculum=None,grade_regime='rank9',applicant_scope=route['applicant_scope'],campus=route['campus'],unit=unit,track=track,population=population,metric_definition=key,metric_unit=unit_label,denominator=None,rule_revision_id=None,source_stage='published_aggregate',comparison_allowed=False,blocked_reasons=['HISTORICAL_RANK9_NOT_COMPARABLE_TO_2028_RANK5','EXACT_RULE_REVISION_AND_POPULATION_DENOMINATOR_NOT_VERIFIED'])
    records.append(dict(id=str(uuid5(NAMESPACE_URL,route_id+':'+key+':'+source['source_sha256'])),route_id=route_id,route=route,source_id=source['id'],source_sha256=source['source_sha256'],metric_key=key,value=number,value_status=status,unit=unit_label,population={'kind':population,'count':None},scheme_revision_id=None,revision=1,comparison_contract=contract,locator=locator,extraction_version=VERSION,verification_status='EXTRACTED_SOURCE_CELL_MATCHED'))
 unique={};conflicts=set()
 for record in records:
  key=record['id']
  if key in unique:
   prior=unique[key]
   if (prior['value'],prior['value_status'],prior['route'])!=(record['value'],record['value_status'],record['route']):
    conflicts.add(key);skipped.append(dict(reason='AMBIGUOUS_DUPLICATE_METRIC',id=key))
   else:prior.setdefault('additional_locators',[]).append(record['locator'])
  else:unique[key]=record
 records=[r for key,r in unique.items() if key not in conflicts]
 return records,skipped

def history(university_id,campus):
 data=json.loads((DATA/'official_outcomes.json').read_text())
 rows=[r for r in data['records'] if r['route']['university_id']==university_id and r['route']['campus']==campus]
 ids={r['source_id'] for r in rows}
 sources=[{k:v for k,v in s.items() if k in ('id','url','title','source_sha256','portal_year','observed_on','revision','collected_on','published_on','source_author','content_kind','institution')} for s in data['sources'] if s['id'] in ids]
 source_index={s['id']:i for i,s in enumerate(sources)}
 routes=[];route_index={};metrics=[];units={};contracts=[];contract_index={}
 for r in rows:
  if r['route_id'] not in route_index:
   route_index[r['route_id']]=len(routes);routes.append({'id':r['route_id'],**r['route']})
  units[r['metric_key']]=r['unit'];loc=r['locator']
  contract={k:v for k,v in r['comparison_contract'].items() if k in ('grade_regime','curriculum','denominator','rule_revision_id','source_stage','comparison_allowed','blocked_reasons')}
  contract.update(population=r['population'],scheme_revision_id=r['scheme_revision_id'])
  key=json.dumps(contract,sort_keys=True)
  if key not in contract_index:contract_index[key]=len(contracts);contracts.append(contract)
  metrics.append([route_index[r['route_id']],r['metric_key'],r['value'],r['value_status'],source_index[r['source_id']],loc['section'],loc['table_index'],loc['row_index'],loc['column_index'],contract_index[key],loc.get('pdf_page')])
 return dict(schema_version=3,comparison_contracts=contracts,routes=routes,sources=sources,metric_units=units,metric_rows=metrics,comparison={'status':'unavailable','reason':'HISTORICAL_REGIME_OR_RULE_NOT_COMPARABLE'},prediction={'status':'unavailable','reason':'MODEL_NOT_READY'})

def expand_history(data):
 """Lossless display fields; full raw cells and comparison contracts stay offline."""
 rows=[]
 for metric_row in data['metric_rows']:
  ri,key,value,status,si,section,table,row,column=metric_row[:9]
  route=data['routes'][ri];source=data['sources'][si]
  rows.append(dict(comparison_contract=data['comparison_contracts'][metric_row[9]] if data.get('schema_version')==3 else None,route_id=route['id'],route=route,metric_key=key,value=value,value_status=status,source_id=source['id'],source_sha256=source['source_sha256'],unit=data['metric_units'][key],locator=dict(section=section,table_index=table,row_index=row,column_index=column,pdf_page=metric_row[10] if len(metric_row)>10 else None)))
 return {'records':rows,'sources':data['sources']}
