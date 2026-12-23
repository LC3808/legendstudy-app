import copy,unittest
from refine_mapping import refine
class RefinementTests(unittest.TestCase):
 def base(self):
  c=dict(sha256='a',internal_identity=False,variant_confirmed=True,resource_ids=['r'])
  return dict(keys=[dict(status='PARTIAL',catalog_gaps=[],question_candidates=[copy.deepcopy(c)],explanation_candidates=[copy.deepcopy(c)])])
 def test_hash_match_confirms_scope(self):
  x=refine(self.base(),[dict(id='r',sha256='a',status='FETCHED')]);self.assertEqual(x['keys'][0]['status'],'READY')
 def test_other_resource_cannot_confirm(self):
  x=refine(self.base(),[dict(id='other',sha256='a',status='FETCHED')]);self.assertEqual(x['keys'][0]['status'],'PARTIAL')
 def test_variant_and_catalog_gaps_block(self):
  for mutation in ['variant','gap']:
   m=self.base()
   if mutation=='variant':m['keys'][0]['question_candidates'][0]['variant_confirmed']=False
   else:m['keys'][0]['catalog_gaps']=['SUBJECT_ID_NULL']
   self.assertEqual(refine(m,[dict(id='r',sha256='a',status='FETCHED')])['keys'][0]['status'],'PARTIAL')
 def test_ready_is_preserved(self):
  m=self.base();m['keys'][0]['status']='READY';self.assertEqual(refine(m,[])['keys'],m['keys'])
if __name__=='__main__':unittest.main()
