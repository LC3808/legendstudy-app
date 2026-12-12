# Static design verification only. Never connects to a database or calls an API.
import pathlib,json,re,importlib.metadata as m
from pglast import parse_sql
from openapi_spec_validator import validate_spec
from jsonschema import Draft202012Validator,FormatChecker
r=pathlib.Path(__file__).resolve().parents[1]
sql=(r/'design/internal-lab-schema.draft.sql').read_text();ast=parse_sql(sql)
assert "RAISE EXCEPTION 'DESIGN_ONLY_NOT_AUTHORIZED'" in sql and sql.rstrip().endswith('ROLLBACK;')
d=json.loads((r/'design/internal-lab-schema.json').read_text());names={t['name'] for t in d['tables']};assert len(names)==50
assert len(re.findall(r'CREATE TABLE lab_private\.',sql))==50
assert len(re.findall(r'ENABLE ROW LEVEL SECURITY',sql))==50
assert len(re.findall(r'FORCE ROW LEVEL SECURITY',sql))==50
refs=re.findall(r'references\s+(lab_private|public|auth)\.(\w+)\(([^)]+)\)',sql,re.I)
columns={t['name']:{c['name'] for c in t['columns']} for t in d['tables']}
for schema,t,cs in refs:
 if schema=='lab_private':assert t in names and set(x.strip() for x in cs.split(','))<=columns[t],(t,cs)
 else:assert (schema,t) in [('auth','users'),('public','subjects'),('public','universities')],(schema,t)
a=json.loads((r/'design/internal-lab-openapi.json').read_text());validate_spec(a)
ops=json.loads((r/'design/internal-lab-api-operations.json').read_text());assert len(ops)==42
for o in ops:
 n=o['name'];p=a['paths']['/v1/internal-lab/'+n]['post'];assert p['operationId']==n
 s=a['components']['schemas'][n+'Request']
 if o['mutation']:assert 'request_id' in s['required']
 for schema in [s,a['components']['schemas'][n+'Response']]:Draft202012Validator.check_schema(schema)
def validator(name):return Draft202012Validator({'$ref':'#/components/schemas/'+name,'components':a['components']},format_checker=FormatChecker())
u=lambda n:f'00000000-0000-4000-8000-{n:012d}'
c={'course_key':u(10),'subject_revision_id':u(11),'subject_label':'합성 국어','subject_group_label':'국어','category_label':'일반','scheme_revision_id':u(12),'weight_kind':'credits','weight':3.5,'raw_score':0,'maximum_score':100,'rank_grade':2,'achievement':'B','course_mean':70.2,'standard_deviation':None,'enrollment_count':120,'achievement_distribution':None,'completion':'completed','field_states':{'raw_score':'present'},'source_regions':[]}
c.update({'recording_context':{'academic_year':2026,'category':'general','delivery':'regular','document_kind':'manual','remarks':None},'completion_mark':None,'earned_credits':3.5,'replaces_course_key':None})
context={'context_key':u(20),'entry_year':2025,'academic_year':2026,'grade':2,'semester':1,'office_code':'SYNTHETIC','school_code':'SYNTHETIC','school_name_snapshot':'합성 검증 학교','curriculum_id':u(21),'exception_basis':None}
request={'request_id':u(1),'transcript_id':u(2),'expected_revision':0,'context':context,'courses':[c],'source_asset_id':None,'source_kind':'manual','confirmation':{'all_cells_compared':False,'same_student_term':True,'comparison_issues_acknowledged':False}}
fixtures=[{'name':'valid_manual_zero','schema':'transcript_saveRequest','valid':True,'payload':request}, {'name':'missing_expected_revision','schema':'transcript_saveRequest','valid':False,'payload':{k:v for k,v in request.items() if k!='expected_revision'}},{'name':'forged_user_owner','schema':'transcript_saveRequest','valid':False,'payload':{**request,'user_id':u(999)}},{'name':'null_expected_revision','schema':'transcript_saveRequest','valid':False,'payload':{**request,'expected_revision':None}},{'name':'raw_ocr_forbidden','schema':'CourseFacts','valid':False,'payload':{**c,'raw_ocr_text':'synthetic-only'}},{'name':'missing_not_zero','schema':'CourseFacts','valid':True,'payload':{**c,'raw_score':None,'field_states':{'raw_score':'blank'}}},{'name':'unknown_completion','schema':'CourseFacts','valid':False,'payload':{**c,'completion':'guessed'}},{'name':'guest_page_limit_over','schema':'exam_searchRequest','valid':False,'payload':{'office_code':None,'school_code':None,'academic_year':None,'grade':None,'semester':None,'exam_type':None,'subject_revision_id':None,'cursor':None,'limit':101}}]
fixtures += [{'name':'zero_weight_rejected','schema':'CourseFacts','valid':False,'payload':{**c,'weight':0}},{'name':'not_taken_score_rejected','schema':'CourseFacts','valid':False,'payload':{**c,'completion':'not_taken'}},{'name':'region_out_of_page','schema':'SourceRegion','valid':False,'payload':{'page_id':u(50),'left':0,'top':0,'right':1.2,'bottom':1}}]
for f in fixtures:assert (not list(validator(f['schema']).iter_errors(f['payload'])))==f['valid'],f['name']
(r/'design/internal-lab-contract-fixtures.json').write_text(json.dumps({'synthetic':True,'scope':'schema-only, not runtime acceptance','cases':fixtures},ensure_ascii=False,indent=2)+'\n')
result={'verified_on':'2026-12-12','scope':'static design validation only; no SQL executed, no runtime API invocation','tables':len(names),'columns':sum(len(t['columns']) for t in d['tables']),'sql_statements_parsed':len(ast),'foreign_key_targets_checked':len(refs),'rls_enabled_and_forced':50,'openapi_operations':len(ops),'schemas':len(a['components']['schemas']),'synthetic_schema_cases_passed':len(fixtures),'tools':{x:m.version(x) for x in ['pglast','jsonschema','openapi-spec-validator']},'production_mutations':0,'student_records_read':0,'runtime_acceptance':'NOT_TESTED','owner_review':'PENDING'}
rule_schema=json.loads((r/'design/internal-lab-rule-v1.schema.json').read_text());Draft202012Validator.check_schema(rule_schema)
rule_example=json.loads((r/'design/internal-lab-rule-synthetic.json').read_text());rv=Draft202012Validator(rule_schema,format_checker=FormatChecker());rv.validate(rule_example['rule'])
def graph_ok(rule):
 nodes={n['id']:n for n in rule['nodes']}
 if len(nodes)!=len(rule['nodes']):return False
 def visit(k,path):
  if k not in nodes or k in path or len(path)>32:return False
  return all(visit(x,path+[k]) for x in nodes[k]['args'])
 return all(visit(k,[]) for k in rule['outputs'].values())
assert graph_ok(rule_example['rule'])
import copy
bad=copy.deepcopy(rule_example['rule']);bad['nodes'][0]['op']='eval';assert list(rv.iter_errors(bad))
bad=copy.deepcopy(rule_example['rule']);bad['nodes'][1]['args']=['missing'];assert not graph_ok(bad)
bad=copy.deepcopy(rule_example['rule']);bad['nodes'][1]['args']=['score'];assert not graph_ok(bad)
from decimal import Decimal,ROUND_HALF_UP
v=sum(Decimal(str(x['rank_grade']))*Decimal(x['weight']) for x in rule_example['input'])/sum(Decimal(x['weight']) for x in rule_example['input']);assert str(v.quantize(Decimal('0.01'),rounding=ROUND_HALF_UP))==rule_example['expected_score']
result['rule_static_cases_passed']=5;result['rule_runtime_engine']='NOT_EXECUTED; schema/graph and independent arithmetic only'
(r/'design/internal-lab-design-validation.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');print(json.dumps(result,ensure_ascii=False,indent=2))
