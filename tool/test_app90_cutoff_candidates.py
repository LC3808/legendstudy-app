"""Offline source/identity checks; never contacts DB, auth, or a Provider."""
import json,unittest,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1];P=R/'data/mock_expansion/app90_cutoffs_20261206';C=Path('/private/tmp/legendstudy-mock-evidence')
def load(n):return json.loads((P/n).read_text())
class Candidates(unittest.TestCase):
 def test_existing_c155_provenance(self):
  rows=load('existing_c_provenance.json')['subjects'];self.assertEqual(len(rows),155)
  for r in rows:
   self.assertTrue(r['sources'])
   for s in r['sources']:
    self.assertTrue(s['present_in_post']);self.assertTrue(s['digest_matches_image']);self.assertEqual(s['original_publisher'],'NOT_ATTRIBUTED_IN_CAPTURED_TABLE')
 def test_original_e407_partition(self):
  d=load('e407_classification.json');rows=d['classified'];self.assertEqual(len(rows),407);self.assertEqual(len({r['exam_subject_id'] for r in rows}),407);self.assertEqual(sum(d['counts'].values()),407);self.assertNotIn('H',d['counts']);self.assertEqual(d['counts'],{'B':234,'D':106,'E':39,'F':5,'G':23})
 def test_all_article_inventory(self):
  d=load('post_audit.json');self.assertEqual(d['count'],41);self.assertEqual(d['captured_images'],523);self.assertEqual(sum(r['image_count'] for r in d['registered_posts']),523)
  for i in load('captured_images.json'):
   self.assertNotIn('?',i['url']);self.assertEqual(hashlib.sha256((C/'cutoffs'/i['file']).read_bytes()).hexdigest(),i['sha256'])
 def test_external_complete_and_partial(self):
  d=load('external_tables.json');p=load('external_policy_payload.json')['policies'];self.assertEqual(len(d['tables']),16);self.assertEqual(len(d['blocked']),3);self.assertEqual(len(p),18);self.assertEqual(len({x['key_id'] for x in p}),18)
  for b in d['blocked']:
   self.assertEqual(b['exam_date'],'2025-09-03');self.assertIsNone(b['rows'][-1]['raw_score']);self.assertFalse(any(x['scope']['exam_id']==b['exam_id'] and x['scope']['paper_variant'].startswith(b['elective']) for x in p))
  for q in p:
   t=next(t for t in d['tables'] if t['source_url']==q['source']['url'] and t['table_id']==q['source']['table_id']);self.assertEqual(q['lower_bounds'],[r['raw_score'] for r in t['rows']]);self.assertEqual(q['upper_bounds'],q['lower_bounds']);self.assertEqual(q['evidence_tier'],'C');self.assertEqual(q['source']['original_publisher'],'종로학원')
 def test_new_policy_exact_runtime_scope(self):
  runtime={r['key_id']:r for r in json.loads((R/'supabase/candidates/grade_policy_20261206/runtime_key_scope.json').read_text())}
  for p in load('external_policy_payload.json')['policies']+load('official_absolute_additions.json')['policies']:
   for key in ('scope','key_version','question_count'):self.assertEqual(p[key],runtime[p['key_id']][key])
   self.assertEqual(p['grade_count'],9);self.assertEqual(len(p['lower_bounds']),8);self.assertEqual(sorted(p['lower_bounds'],reverse=True),p['lower_bounds'])
 def test_official_absolute_is_exact_september(self):
  p=load('official_absolute_additions.json')['policies'];self.assertEqual(len(p),2)
  for q in p:
   self.assertEqual(q['evidence_tier'],'A');self.assertEqual(q['source']['assessment_context']['exam_date'],'2024-09-04');self.assertEqual(q['source']['assessment_context']['assessment_method'],'absolute');self.assertIn(q['lower_bounds'],[[90,80,70,60,50,40,30,20],[40,35,30,25,20,15,10,5]])
 def test_reviewed_korean_curves(self):
  rows=load('verified_legendstudy_curves.json')['rows'];self.assertEqual(len(rows),22);self.assertEqual(len({r['exam_subject_id'] for r in rows}),22)
  for r in rows:self.assertEqual(r['evidence_tier'],'C');self.assertEqual(r['subject_label'],'국어');self.assertEqual(len(r['lower_bounds']),8);self.assertEqual(r['source']['raw_column'],'원점수')
  byfile={r['source']['file']:r for r in rows};self.assertEqual(byfile['1711_1.png']['lower_bounds'],[89,80,70,59,43,31,23,18]);self.assertEqual(byfile['1712_1.png']['lower_bounds'],[86,78,68,56,44,32,24,19]);self.assertEqual(byfile['1619_1.png']['lower_bounds'][2],70)
 def test_boundary_order_and_scale(self):
  policies=load('external_policy_payload.json')['policies']+load('official_absolute_additions.json')['policies']+load('verified_legendstudy_curves.json')['rows']
  for p in policies:
   cuts=p['lower_bounds'];self.assertEqual(len(set(cuts)),8)
   for i,cut in enumerate(cuts):
    self.assertEqual(next((g+1 for g,t in enumerate(cuts) if cut>=t),9),i+1)
    self.assertEqual(next((g+1 for g,t in enumerate(cuts) if cut-.001>=t),9),i+2)
if __name__=='__main__':unittest.main(verbosity=2)
