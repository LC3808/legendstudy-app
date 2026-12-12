import unittest,hashlib,json
from pathlib import Path
from unittest.mock import patch
from official_data import extract_outcomes,value,metric,history,PublicTables,DATA,expand_history
from candidate_gachon import candidate,evaluate
from service import HttpSupabaseBackend
import io

class PublicFacts(unittest.TestCase):
 def test_missing_zero_and_metric_semantics(self):
  self.assertEqual(value('0'),('0','reported'));self.assertEqual(value('-'),(None,'not_disclosed'))
  self.assertEqual(value('3명 이하'),(None,'unparsed'))
  self.assertEqual(metric('최종등록자학생부 교과성적 환산등급|70% cut')[0],'school_grade_cut_70')
  self.assertEqual(metric('환산점수|70% cut')[0],'converted_score_cut_70')
  self.assertEqual(metric('충원합격 순위')[0],'supplementary_last_rank')
  self.assertEqual(metric('학생부등급90% cut')[0],'school_grade_cut_90')
 def test_real_source_counts_unique_and_years(self):
  data=json.loads((DATA/'official_outcomes.json').read_text());rows=data['records']
  self.assertEqual(len(rows),13551);self.assertEqual(len({r['id'] for r in rows}),13551)
  self.assertEqual({r['route']['admission_year'] for r in rows},{2023,2024,2025,2026})
  self.assertFalse(any(r['comparison_contract']['comparison_allowed'] for r in rows))
  self.assertEqual(sum(r['route']['applicant_scope']=='rural' for r in rows),1741)
 def test_real_rural_gold_2023_and_2025(self):
  rows=expand_history(history('9076637b-d827-5bb6-8e4e-954bd2a05805','미래'))['records']
  for year,quota,ratio,rank,cut in [(2023,'17','3.47','11','4.48'),(2025,'16','5.31','28','4.43')]:
   r={v['metric_key']:v['value'] for v in rows if v['route']['unit']=='자율융합계열' and v['route']['admission_year']==year and v['route']['applicant_scope']=='rural'}
   self.assertEqual([r[k] for k in ('recruitment_places','competition_ratio','supplementary_last_rank','school_grade_cut_70')],[quota,ratio,rank,cut])
 def test_real_converted_score_and_grade_are_distinct(self):
  rows=expand_history(history('9076637b-d827-5bb6-8e4e-954bd2a05805','서울'))['records']
  r={v['metric_key']:v['value'] for v in rows if v['route']['unit']=='국어국문학과' and v['route']['admission_year']==2024 and v['route']['track']=='추천형'}
  self.assertEqual(r['converted_score_cut_70'],'96.65');self.assertEqual(r['school_grade_cut_70'],'1.54')
 def test_no_implicit_campus_or_year(self):
  self.assertEqual(history('a9e38cdc-9593-4c60-b8a6-698133f48518','글로벌')['metric_rows'],[])
  raw=b'<div id="con_22"><table><tr><td>x</td></tr></table></div>'
  with self.assertRaisesRegex(ValueError,'HASH'):extract_outcomes(raw,{'source_sha256':'0'*64})
 def test_span_budget(self):
  with self.assertRaisesRegex(ValueError,'BUDGET'):PublicTables().feed('<table><tr><td rowspan="999999">x')
 def test_capability_internal_transport(self):
  class Opener:
   def open(self,req,timeout):
    return io.BytesIO(json.dumps({'id':'00000000-0000-0000-0000-000000000001'} if req.full_url.endswith('/auth/v1/user') else {'admissions_analysis':False}).encode())
  with patch('service.build_opener',return_value=Opener()):
   backend=HttpSupabaseBackend('https://example.supabase.co','sb_publishable_fixture','fixture')
   self.assertFalse(backend.rpc('internal_lab_capabilities',{})['admissions_analysis'])
 def test_compact_transport_budget_and_locator_roundtrip(self):
  data=history('9076637b-d827-5bb6-8e4e-954bd2a05805','서울')
  self.assertLess(len(json.dumps(data,ensure_ascii=False).encode()),900000)
  restored=expand_history(data)['records'];self.assertEqual(len(restored),3788)
  self.assertTrue(all(len(r['source_sha256'])==64 and isinstance(r['locator']['row_index'],int) for r in restored))
 def test_ratio_requires_explicit_one_denominator(self):
  self.assertEqual(value('6.83 : 1','competition_ratio'),('6.83','reported'))
  self.assertEqual(value('6.83 : 1','applicant_count'),(None,'unparsed'))
  self.assertEqual(value('6.83 : 2','competition_ratio'),(None,'unparsed'))
 def test_2028_quota_source_rows_and_rural_gold(self):
  from import_institutional_quotas import parse_units
  rows=json.loads((DATA/'institutional_quotas_2028.json').read_text())['records']
  self.assertEqual(len(rows),4204);self.assertEqual(len({r['id'] for r in rows}),4204)
  self.assertEqual(len({r['university_id'] for r in rows}),10)
  for name,total in [('학생부교과(농어촌(교과))',84),('학생부종합(농어촌(종합))',72)]:
   self.assertEqual(sum(int(r['value']) for r in rows if r['track']==name),total)
  self.assertFalse(any(r['rule_catalog_enabled'] for r in rows))
  self.assertEqual(parse_units('합성학부(가,나):3,합성과:0'),[('합성학부(가,나)',3),('합성과',0)])
  with self.assertRaises(ValueError):parse_units('합성과:미정')
class Candidate(unittest.TestCase):
 def rows(self,scale=5):
  scheme=candidate(scale).binding.scheme_revision_id
  return [dict(course_key='synthetic-'+str(i),scheme_revision_id=scheme,group_code='국어',rank_grade=g,weight=w) for i,g,w in [(1,1,'3'),(2,3,'1')]]
 def test_candidate_exact_and_not_public(self):
  r=evaluate(self.rows());self.assertEqual(r['components']['institutional_rank_component']['value'],'99.5')
  self.assertIsNone(r['score']);self.assertFalse(r['public_catalog_enabled']);self.assertFalse(r['official'])
 def test_separate_rank9(self):
  self.assertEqual(evaluate(self.rows(9),9)['components']['institutional_rank_component']['value'],'99.75')
  with self.assertRaises(Exception):evaluate(self.rows(9),5)
 def test_missing_not_zero(self):
  rows=self.rows();rows[0]['weight']=None
  self.assertIsNone(evaluate(rows)['components']['institutional_rank_component']['value'])
if __name__=='__main__':unittest.main()
