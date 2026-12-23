"""Synthetic independent arithmetic expectations; actual original source evidence is separate."""
import copy
import json
import unittest
from dataclasses import replace
from test_service import row,result,csat,C
from adapter import RequestError
from rules_2028 import compiled
from rule_v2 import RuleError
from official_data import history,expand_history

class ExpansionTest(unittest.TestCase):
 def test_gachon_original_social_excluded_and_weighted(self):
  value=result(4,rows=[row(grade=1,credits='2'),row(2,3,'1',group='과학'),row(3,5,'30',group='사회')])
  self.assertEqual(value['actual']['components']['curricular']['value'],'99.3333')
  self.assertIsNone(value['actual']['score'])
  self.assertIsNone(value['catalog']['campus'])
 def test_null_campus_does_not_join_unknown_outcome_bucket(self):
  r=result(4)
  self.assertEqual(r['actual']['components']['curricular']['value'],'99')
  self.assertEqual(r['public_history']['metric_rows'],[])
  self.assertEqual(r['public_history']['reason'],'CAMPUS_NOT_VERIFIED')
 def test_gachon_science_vs_rural_social_minimum(self):
  exam=csat(korean=1,math=3,english=3,social=1,science=3)
  self.assertEqual(result(4,csat=exam)['actual']['csat']['status'],'not_met')
  self.assertEqual(result(5,csat=exam)['actual']['csat']['status'],'met')
 def test_gachon_2028_social_science_are_distinct_areas(self):
  exam=csat(korean=3,math=3,english=3,social=1,science=1)
  self.assertEqual(result(5,csat=exam)['actual']['csat']['status'],'met')
  self.assertEqual(result(4,csat=exam)['actual']['csat']['status'],'not_met')
 def test_gachon_missing_science_not_zero(self):
  self.assertEqual(result(4,csat=csat(korean=1,math=3,english=3))['actual']['csat']['status'],'unknown')
 def test_gachon_excludes_achievement_only(self):
  a=row(2,grade=None);a['values']['scheme']='achievement'
  self.assertEqual(result(4,rows=[row(),a])['actual']['components']['curricular']['value'],'99')
 def test_gachon_zero_weights_unknown(self):
  self.assertIsNone(result(4,rows=[row(credits='0')])['actual']['components']['curricular']['value'])
 def old(self,i=1,g=2,credit='3'):
  x=row(i,g,credit);x['context'].update(entry_year=2024,academic_year=2026,grade=3,curriculum='2015');x['values']['scheme']='rank9';return x
 def test_dankook_rank9_weight_and_official_rounding(self):
  a=self.old(g=2,credit='2');b=self.old(2,7,'1')
  value=result(6,rows=[a,b]);v=value['actual']['components']['curricular']
  self.assertEqual(v['value'],'84.867');self.assertEqual(v['max_value'],'95')
  self.assertEqual(v['rounding'],'official_half_up_3_after_95_percent')
  self.assertIsNone(value['actual']['score']);self.assertFalse(value['actual_records_modified'])
  self.assertEqual(value['improvements'][0]['course_id'],b['id'])
  self.assertEqual(value['improvements'][0]['delta'],'7.916')
 def test_dankook_counterfactual_supported_future_explicit_rejected(self):
  a=self.old(g=9);r=result(6,rows=[a],scenario={'improve_course_ids':[a['id']]})
  self.assertEqual(r['actual']['components']['curricular']['value'],'0')
  self.assertEqual(r['scenario']['components']['curricular']['value'],'38')
  with self.assertRaisesRegex(RequestError,'NEXT_SEMESTER_NOT_SUPPORTED'):result(6,rows=[a],scenario={'next_semester':{}})
 def test_dankook_unverified_achievement_does_not_silently_drop(self):
  a=self.old();a['values'].update(scheme='achievement',rank_grade=None,achievement='A')
  self.assertIsNone(result(6,rows=[a])['actual']['components']['curricular']['value'])
 def test_dankook_graduate_not_inferred(self):
  a=self.old();a['context']['entry_year']=2023
  self.assertIn('APPLICANT_COHORT_NOT_SUPPORTED',result(6,rows=[a])['actual']['components']['curricular']['reasons'])
 def test_dankook_csathistory_required(self):
  self.assertEqual(result(6,rows=[self.old()],csat=csat(korean=3,math=3))['actual']['csat']['status'],'unknown')
  self.assertEqual(result(6,rows=[self.old()],csat=csat(korean=3,math=3,history=9))['actual']['csat']['status'],'met')
 def test_5_and_9_remain_separate(self):
  self.assertIsNone(result(4,rows=[self.old()])['actual']['components']['curricular']['value'])
  self.assertIsNone(result(6,rows=[row()])['actual']['components']['curricular']['value'])
 def test_unresolved_campus_is_exact_scope_not_wildcard(self):
  e=compiled(C[4]['id']);wrong=dict(e.binding.application,campus='글로벌')
  with self.assertRaisesRegex(RuleError,'SOURCE_APPLICABILITY'):e.evaluate({'courses':[],'csat':[]},application=wrong,input_revision='test')
 def test_real_dankook_rural_gold_and_three_years(self):
  rows=expand_history(history(C[6]['university_id'],'죽전'))['records']
  self.assertEqual(len(rows),3522)
  self.assertEqual({x['route']['admission_year'] for x in rows},{2023,2024,2025})
  gold={x['metric_key']:x['value'] for x in rows if x['route']['admission_year']==2025 and x['route']['unit']=='국어국문학과' and x['route']['applicant_scope']=='rural'}
  self.assertEqual([gold[k] for k in ('recruitment_places','competition_ratio','supplementary_last_rank','school_grade_cut_70')],['2','5.00','1','2.88'])
 def test_real_kku_csat_and_missing_are_not_school_rank(self):
  rows=expand_history(history(C[3]['university_id'],'GLOCAL'))['records']
  self.assertEqual(len(rows),594)
  self.assertEqual({x['route']['admission_year'] for x in rows},{2024,2025,2026})
  gold={x['metric_key']:x['value'] for x in rows if x['route']['admission_year']==2026 and x['route']['unit']=='경영학과'}
  self.assertEqual([gold[k] for k in ('recruitment_places','competition_ratio','csat_percentile_cut_50','supplementary_last_rank')],['11','6.3','90.5','15'])
  medical=[x for x in rows if x['route']['unit']=='의예과' and x['metric_key']=='csat_standard_score_cut_50' and x['route']['admission_year']==2026][0]
  self.assertEqual(medical['locator']['pdf_page'],1);self.assertEqual(medical['value'],'967.3');self.assertEqual(medical['comparison_contract']['grade_regime'],'csat_standard_score')
  golf=[x for x in rows if x['route']['unit']=='골프산업학과' and x['route']['admission_year']==2026]
  self.assertTrue(all(x['value'] is None for x in golf))
 def test_synthetic_pdf_table_missing_and_unit_header_mapping(self):
  from import_kku_outcomes import from_table
  source=dict(university_id='fixture',university_name='합성대',id='fixture',source_sha256='0'*64)
  row=[None,'합성과',None,'99']+['0','4','2','50','40','1']+['-']*12
  rows=from_table([[],[],[],row],source)
  self.assertEqual(len(rows),18);self.assertEqual(rows[0]['value'],'0')
  self.assertEqual(rows[6]['value'],None);self.assertEqual(rows[6]['value_status'],'not_disclosed')
  self.assertNotIn(2027,{x['route']['admission_year'] for x in rows})
 def test_mixed_rural_program_not_counted_as_pure_rural(self):
  from import_institutional_quotas import applicant_scope
  self.assertEqual(applicant_scope('국가보훈･농어촌･수급자･자립아동 등'),'rural_inclusive_mixed_eligibility')
  self.assertEqual(applicant_scope('기회균형-농어촌학생'),'rural')
 def test_v3_history_retains_comparison_contract_bounded(self):
  h=history(C[0]['university_id'],C[0]['campus'])
  self.assertEqual(h['schema_version'],3)
  self.assertLess(len(json.dumps(h,ensure_ascii=False).encode()),900000)
  self.assertTrue(h['comparison_contracts'])
  for item in h['comparison_contracts']:
   self.assertIn('population',item);self.assertIn('grade_regime',item);self.assertIn('rule_revision_id',item)

if __name__=='__main__':unittest.main()
