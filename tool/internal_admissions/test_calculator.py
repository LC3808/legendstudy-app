import copy
import unittest
from calculator import calculate, expression, csat_minimum, RuleError

def rule():
 return dict(schema_version=1,admission_year=2027,curriculum='2015',revision='SYNTHETIC-1',rank_scale=9,categories=['general'],weight_field='credits',course_expression={'op':'field','name':'grade'},result_expression={'op':'round','places':2,'mode':'half_up','args':[{'op':'field','name':'weighted_mean'}]},publication_allowed=False)
def rows(): return [dict(id='a',category='general',scale=9,grade='1',credits='2.5'),dict(id='b',category='general',scale=9,grade='3',credits='1.5')]
def run(r=None, c=None, **kw): return calculate(r or rule(),c if c is not None else rows(),admission_year=2027,curriculum='2015',input_revision='transcript-1',**kw)
class Tests(unittest.TestCase):
 def test_weighted(self): self.assertEqual(run()['value'],'1.75')
 def test_missing(self):
  c=rows();c[0]['grade']=None;self.assertIsNone(run(c=c)['value'])
 def test_mixed_scale(self):
  c=rows();c[0]['scale']=5;self.assertEqual(run(c=c)['status'],'insufficient')
 def test_achievement(self):
  c=rows();c[0]['scale']=None;self.assertEqual(run(c=c)['status'],'insufficient')
 def test_duplicate(self):
  with self.assertRaises(RuleError): run(c=[rows()[0]]*2)
 def test_publication(self):
  with self.assertRaisesRegex(RuleError,'PUBLICATION_BLOCKED'):run(public=True)
 def test_invalid_operator(self):
  with self.assertRaises(RuleError): expression({'op':'eval','code':'anything'}, {})
 def test_float_nan(self):
  for v in [float('nan'),'NaN','Infinity',True]:
   with self.assertRaises(RuleError):expression({'op':'literal','value':v},{})
 def test_round(self):
  for mode,expect in [('half_up','1.24'),('truncate','1.23')]:
   self.assertEqual(str(expression({'op':'round','places':2,'mode':mode,'args':[{'op':'literal','value':'1.235'}]},{})),expect)
 def test_cs_at_unknown(self):self.assertEqual(csat_minimum({'k':'1'},subjects=['k','m'],count=2,maximum='4',source_kind='mock')['status'],'unknown')
 def test_cs_at_simulation(self):self.assertTrue(csat_minimum({'k':'1','m':'2'},subjects=['k','m'],count=2,maximum='4',source_kind='mock')['simulation'])
 def test_interpolation(self):self.assertEqual(str(expression({'op':'linear_points','points':[['1','100'],['2','96'],['3','92']],'args':[{'op':'literal','value':'1.5'}]},{})),'98.0')
 def test_cohort(self):
  with self.assertRaises(RuleError):calculate(rule(),rows(),admission_year=2028,curriculum='2015',input_revision='1')
 def test_no_mutation(self):
  c=rows();before=copy.deepcopy(c);run(c=c);self.assertEqual(c,before)
 def test_revision_changes_hash(self):
  a=run();r=rule();r['revision']='SYNTHETIC-2';self.assertNotEqual(a['rule_sha256'],run(r=r)['rule_sha256'])
 def test_five_grade(self):
  r=rule();r['rank_scale']=5;c=rows()
  for x in c:x['scale']=5
  self.assertEqual(run(r=r,c=c)['value'],'1.75')
if __name__=='__main__':unittest.main()
