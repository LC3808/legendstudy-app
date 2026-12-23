"""Synthetic assertions only; no real pupils, Auth calls, or official outcome data."""
import copy
from decimal import Decimal
import unittest
from unittest.mock import patch
import io
import json
from uuid import UUID
try:
 from .service import dispatch,HttpSupabaseBackend
 from .rules_2028 import catalog,compiled,build_rule
 from .adapter import RequestError,snapshot,scenario_rows
 from .rule_v2 import RuleError,compile_rule
except ImportError:
 from service import dispatch,HttpSupabaseBackend
 from rules_2028 import catalog,compiled,build_rule
 from adapter import RequestError,snapshot,scenario_rows
 from rule_v2 import RuleError,compile_rule

C=catalog()
def row(i=1,grade=2,credits='3',achievement='B',group='국어',category='common',**values):
 return dict(id=str(UUID(int=i)),revision=1,context=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,curriculum='2022'),
             values=dict(subject_name='합성 과목 '+str(i),subject_group=group,category=category,scheme='rank5',rank_grade=grade,credits=credits,
                         achievement=achievement,achievement_distribution={'A':'20','B':'30'},assessment_scheme_revision=2,**values))
class Backend:
 def __init__(self,rows=None):self.rows=rows if rows is not None else [row()];self.calls=[];self.catalog=C
 def rpc(self,name,params):
  self.calls.append(name)
  if name=='internal_admissions_catalog':return copy.deepcopy(self.catalog)
  if name=='internal_grade_list':return copy.deepcopy(self.rows)
  raise AssertionError(name)
def result(index=0,rows=None,scenario=None,csat=None,backend=None):
 return dispatch('internal_admissions_analyze',dict(p_catalog_id=C[index]['id'],p_scenario=scenario,p_csat=csat),backend or Backend(rows))
def csat(**areas):return dict(source_kind='scenario',areas=areas)

class ServiceTest(unittest.TestCase):
 def test_seoul_weighted_official_component(self):
  r=result(rows=[row(),row(2,1,'4','A'),row(3,3,'3','C')])
  self.assertEqual(r['actual']['components']['grade_a']['value'],'86.5');self.assertIsNone(r['actual']['score'])
  self.assertFalse(r['actual']['official']);self.assertFalse(r['actual_records_modified'])
 def test_sql_decimal_integer_grade_is_exact_and_improvable(self):
  r=row();r['values']['rank_grade']=Decimal('2.0')
  value=result(rows=[r])
  self.assertEqual(value['actual']['components']['grade_a']['value'],'90')
  self.assertEqual(value['improvements'][0]['delta'],'7')
 def test_mirae_constant_and_weights(self):
  self.assertEqual(result(1,rows=[row(grade=1,achievement='A')])['actual']['components']['curricular']['value'],'100')
  self.assertEqual(result(1,rows=[row()])['actual']['components']['curricular']['value'],'94.5')
 def test_mirae_a_distribution_demote(self):
  r=row(grade=1,achievement='A');r['values']['achievement_distribution']={'A':'45','B':'20'}
  self.assertEqual(result(1,rows=[r])['actual']['components']['curricular']['value'],'98.25')
 def test_mirae_b_demote(self):
  r=row();r['values']['achievement_distribution']={'A':'40','B':'35'}
  self.assertEqual(result(1,rows=[r])['actual']['components']['curricular']['value'],'91')
 def test_mirae_chain_unknown(self):
  r=row(achievement='A');r['values']['achievement_distribution']={'A':'50','B':'25'}
  self.assertIn('DISTRIBUTION_CHAIN_UNSPECIFIED',result(1,rows=[r])['actual']['components']['curricular']['reasons'])
 def test_mirae_missing_distribution_not_zero(self):
  r=row();r['values']['achievement_distribution']={'A':'10'}
  self.assertIsNone(result(1,rows=[r])['actual']['components']['curricular']['value'])
 def test_top16_boundary(self):
  self.assertIsNotNone(result(1,rows=[row(i) for i in range(1,17)])['actual']['components']['curricular']['value'])
  self.assertIn('TOP16_SELECTION_ORDER_NOT_PUBLISHED',result(1,rows=[row(i) for i in range(1,18)])['actual']['components']['curricular']['reasons'])
 def test_cau_no_fabricated_conversion(self):
  r=result(2);self.assertIsNone(r['actual']['score']);self.assertIn('CONVERSION_TABLE_NOT_PUBLISHED',r['actual']['components']['curricular']['reasons'])
 def test_zero_weight_and_missing_weight(self):
  self.assertIsNone(result(rows=[row(credits='0')])['actual']['components']['grade_a']['value'])
  r=row();r['values'].pop('credits');self.assertIsNone(result(rows=[r])['actual']['components']['grade_a']['value'])
 def test_missing_category_not_inferred(self):
  self.assertIsNone(result(rows=[row(category=None)])['actual']['components']['grade_a']['value'])
 def test_grade_a_excludes_b(self):
  self.assertEqual(result(rows=[row(),row(2,5,category='convergence')])['actual']['components']['grade_a']['value'],'90')
 def test_rank9_incompatible_not_converted(self):
  r=row();r['values']['scheme']='rank9';r['values']['rank_grade']=9;r['context']['curriculum']='2015'
  self.assertIn('RULE_PROFILE_MISMATCH',result(rows=[r])['actual']['components']['grade_a']['reasons'])
 def test_csat_seoul_requires_korean_or_math(self):
  x=csat(korean=5,math=5,social=1,science=1,english=1,history=1)
  self.assertEqual(result(csat=x)['actual']['csat']['status'],'not_met')
  x['areas']['math']=2;self.assertEqual(result(csat=x)['actual']['csat']['status'],'met')
 def test_csat_seoul_history(self):
  self.assertEqual(result(csat=csat(korean=1,math=1,english=3,history=5))['actual']['csat']['status'],'not_met')
 def test_csat_mirae_inquiry_is_one_area(self):
  x=csat(korean=8,math=8,english=8,social=1,science=1)
  self.assertEqual(result(1,csat=x)['actual']['csat']['status'],'not_met')
 def test_cau_science12_becomes1(self):
  x=csat(korean=3,math=3,english=9,social=9,science=2,history=4)
  self.assertEqual(result(2,csat=x)['actual']['csat']['status'],'met')
 def test_cau_english2_unknown_unless_other_combination_decisive(self):
  x=csat(korean=3,math=3,english=2,social=9,science=9,history=4)
  self.assertEqual(result(2,csat=x)['actual']['csat']['status'],'unknown')
  x['areas']['science']=1;self.assertEqual(result(2,csat=x)['actual']['csat']['status'],'met')
 def test_csat_official_client_claim_rejected(self):
  with self.assertRaisesRegex(RequestError,'OFFICIAL'):result(csat={'source_kind':'official_confirmed','areas':{'korean':1}})
 def test_csat9_allowed_while_rank5(self):
  self.assertEqual(result(csat=csat(korean=9,math=9,social=9,science=9,english=9,history=9))['actual']['csat']['status'],'not_met')
 def test_counterfactual_sorted_and_does_not_write(self):
  backend=Backend([row(1,2),row(2,3)])
  before=copy.deepcopy(backend.rows);r=result(backend=backend,scenario={'improve_course_ids':[row(1)['id']]})
  self.assertEqual(r['improvements'][0]['course_id'],row(2)['id'])
  self.assertEqual(r['improvements'][0]['delta'],'9')
  self.assertEqual(backend.rows,before);self.assertEqual(set(backend.calls),{'internal_admissions_catalog','internal_grade_list'})
  self.assertEqual(r['scenario']['assumption_kinds'],['existing_course_one_grade_counterfactual'])
 def test_next_semester(self):
  v={k:v for k,v in row(2,1)['values'].items() if k not in ('assessment_scheme_revision',)}
  future={'next_semester':{'context':{'academic_year':2026,'grade':2,'semester':2},'courses':[v]}}
  r=result(scenario=future);self.assertEqual(r['scenario']['components']['grade_a']['value'],'93.5')
  self.assertEqual(len(r['actual']['input_snapshot']),1);self.assertEqual(len(r['scenario']['input_snapshot']),2)
 def test_future_cannot_overwrite_actual_term(self):
  with self.assertRaisesRegex(RequestError,'NEXT_SEMESTER'):
   result(scenario={'next_semester':{'context':{'academic_year':2026,'grade':2,'semester':1},'courses':[{}]}})
 def test_extra_actual_inputs_rejected(self):
  with self.assertRaisesRegex(RequestError,'INVALID_REQUEST'):
   dispatch('internal_admissions_analyze',dict(p_catalog_id=C[0]['id'],p_scenario=None,p_csat=None,actual_grades=[]),Backend())
 def test_no_pii_or_raw_ocr_in_snapshot(self):
  r=row();r['values'].update(raw_ocr='student private',name='real name',ocr_provenance={'anything':'image'})
  self.assertNotIn('private',str(result(rows=[r])));self.assertNotIn('real name',str(snapshot([r])))
 def test_snapshot_immutability(self):
  r=row();s=snapshot([r]);r['values']['achievement_distribution']['A']='99';self.assertEqual(s[0]['values']['achievement_distribution']['A'],'20')
 def test_catalog_binding_tamper(self):
  b=Backend();b.catalog=copy.deepcopy(C);b.catalog[0]['source']['sha256']='0'*64
  with self.assertRaisesRegex(RequestError,'CATALOG_REVISION'):result(backend=b)
 def test_snapshot_race(self):
  class Racing(Backend):
   def rpc(self,name,p):
    if name=='internal_grade_list' and name in self.calls:self.rows[0]['revision']=2
    return super().rpc(name,p)
  with self.assertRaisesRegex(RequestError,'SNAPSHOT_CHANGED'):result(backend=Racing())
 def test_https_backend_rejects_http_before_network(self):
  with self.assertRaisesRegex(RequestError,'HTTPS'):HttpSupabaseBackend('http://localhost','public','token')
 def test_transport_uses_verified_owner_and_same_bearer(self):
  calls=[]
  class Opener:
   def open(self,req,timeout):
    calls.append(req)
    body={'id':row()['id']} if req.full_url.endswith('/auth/v1/user') else []
    return io.BytesIO(json.dumps(body).encode())
  module=HttpSupabaseBackend.__module__
  with patch(module+'.build_opener',return_value=Opener()):
   backend=HttpSupabaseBackend('https://example.supabase.co','sb_publishable_synthetic','synthetic-token')
   self.assertEqual(backend.rpc('internal_grade_list',{}),[])
  self.assertEqual(len(calls),3)
  self.assertTrue(all(r.get_header('Authorization')=='Bearer synthetic-token' for r in calls))
  self.assertTrue(all(r.full_url.startswith('https://example.supabase.co/') for r in calls))
 def test_transport_preserves_safe_sql_conflict(self):
  from urllib.error import HTTPError
  class Opener:
   def open(self,req,timeout):
    if req.full_url.endswith('/auth/v1/user'):return io.BytesIO(json.dumps({'id':row()['id']}).encode())
    raise HTTPError(req.full_url,400,'Bad Request',{},io.BytesIO(b'{"message":"REVISION_CONFLICT"}'))
  with patch(HttpSupabaseBackend.__module__+'.build_opener',return_value=Opener()):
   backend=HttpSupabaseBackend('https://example.supabase.co','sb_publishable_synthetic','synthetic-token')
   with self.assertRaisesRegex(RequestError,'REVISION_CONFLICT'):backend.rpc('internal_admissions_goal_save',{})
 def test_transport_owner_change_rejected(self):
  class Opener:
   count=0
   def open(self,req,timeout):
    self.count+=1
    return io.BytesIO(json.dumps({'id':row(self.count)['id']}).encode())
  with patch(HttpSupabaseBackend.__module__+'.build_opener',return_value=Opener()):
   backend=HttpSupabaseBackend('https://example.supabase.co','sb_publishable_synthetic','synthetic-token')
   with self.assertRaisesRegex(RequestError,'AUTH_OWNER_CHANGED'):backend.rpc('internal_grade_list',{})
 def test_service_role_key_rejected_before_network(self):
  import base64
  body=base64.urlsafe_b64encode(b'{"role":"service_role"}').decode().rstrip('=')
  with self.assertRaisesRegex(RequestError,'PUBLISHABLE_KEY_REQUIRED'):
   HttpSupabaseBackend('https://example.supabase.co','x.'+body+'.x','synthetic-token')
 def test_known_nonrank_mirae_row_excluded(self):
  a=row(2);a['values']['scheme']='achievement';a['values']['rank_grade']=None
  self.assertEqual(result(1,rows=[row(),a])['actual']['components']['curricular']['value'],'94.5')
 def test_replaced_and_not_taken_excluded(self):
  a=row(1,5);b=row(2,2,replaces_course_key=a['id']);c=row(3,5,completion_status='not_taken')
  self.assertEqual(result(rows=[a,b,c])['actual']['components']['grade_a']['value'],'90')
 def test_next_semester_no_pii_extras(self):
  v={k:v for k,v in row()['values'].items() if k!='assessment_scheme_revision'};v['student_name']='forbidden'
  with self.assertRaisesRegex(RequestError,'SCENARIO_COURSE_FIELDS'):
   result(scenario={'next_semester':{'context':{'academic_year':2026,'grade':2,'semester':2},'courses':[v]}})
 def test_area_domain_guard(self):
  c=C[0];rule=build_rule(c)
  n=next(n for n in rule['nodes'] if n['op']=='filter' and n['params']['field']=='category');n['params']['field']='area'
  with self.assertRaisesRegex(RuleError,'ROW_DOMAIN'):compile_rule(rule,compiled(c['id']).binding)

class KonkukRuleTest(unittest.TestCase):
 def test_kku_rank_achievement_weight_and_low_credits(self):
  r=result(3,rows=[row()]);c=r['actual']['components']['curricular']
  # (4+4.5)*70+300 =895; credits3 gives factor .826.
  self.assertEqual(c['value'],'739.27');self.assertEqual(c['max_value'],'1000')
  self.assertIsNone(r['actual']['score']);self.assertEqual(r['actual']['csat']['status'],'not_required')
  self.assertEqual(r['improvements'][0]['delta'],'57.82')
 def test_kku_official_70_boundary_not_smoothed(self):
  rows=[row(1,1,'30','A'),row(2,1,'30','A'),row(3,1,'10','A')]
  self.assertEqual(result(3,rows=rows)['actual']['components']['curricular']['value'],'960')
  rows[-1]['values']['credits']='11'
  self.assertEqual(result(3,rows=rows)['actual']['components']['curricular']['value'],'1000')
 def test_kku_filters_categories_groups_and_nonrank(self):
  rows=[row(),row(2,5,category='convergence'),row(3,5,group='과학')]
  r=row(4);r['values']['scheme']='achievement';r['values']['rank_grade']=None;rows.append(r)
  self.assertEqual(result(3,rows=rows)['actual']['components']['curricular']['value'],'739.27')
 def test_kku_zero_and_missing_not_assumed(self):
  self.assertIsNone(result(3,rows=[row(credits='0')])['actual']['components']['curricular']['value'])
  self.assertIsNone(result(3,rows=[row(achievement=None)])['actual']['components']['curricular']['value'])
  self.assertEqual(result(3,rows=[row(grade=5,achievement='E')])['actual']['components']['curricular']['value'],'247.8')
 def test_kku_rank9_no_implicit_conversion(self):
  r=row();r['values']['scheme']='rank9'
  self.assertIsNone(result(3,rows=[r])['actual']['components']['curricular']['value'])

if __name__=='__main__':unittest.main()
