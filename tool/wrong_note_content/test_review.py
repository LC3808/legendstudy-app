import copy,json,tempfile,unittest,hashlib
from pathlib import Path
import pymupdf as fitz
from refine import extract
from review import ReviewStore,CHECKS,validate_regions
class ReviewTests(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.root=Path(self.tmp.name);d=fitz.open();p=d.new_page();p.insert_text((40,60),'1. Question');p.insert_text((40,100),'2. Question');d.save(self.root/'a.pdf');d.close();sid=hashlib.sha256((self.root/'a.pdf').read_bytes()).hexdigest();reg={'page':0,'rect':[.05,.05,.9,.9]}
  self.item=dict(id='q',content_revision='r1',subject='test',exam_id='e',sources=dict(question=sid,explanation=sid),regions=dict(question=[reg],explanation=[reg]),shared=dict(question=[],explanation=[]),status='PENDING',publication_allowed=False)
  self.manifest=self.root/'input.json';self.manifest.write_text(json.dumps(dict(items=[self.item],sources={sid:dict(path=str(self.root/'a.pdf'),pages=1)})));self.s=ReviewStore(self.manifest,self.root/'state')
 def tearDown(self):self.s.db.close();self.tmp.cleanup()
 def body(self):return dict(id='q',source_revision='r1',expected_revision=0,event_id='e1',status='APPROVED',reviewer='synthetic-test',regions=copy.deepcopy(self.item['regions']),shared=copy.deepcopy(self.item['shared']),checks=dict.fromkeys(CHECKS,True),note='synthetic',seconds=5)
 def test_approval_never_publishes(self):self.assertFalse(self.s.save('q',self.body())['publication_allowed'])
 def test_replay_and_conflict(self):
  b=self.body();self.s.save('q',b);self.s.save('q',b);self.assertEqual(self.s.db.execute('select count(*) from events').fetchone()[0],1);b['status']='HOLD'
  with self.assertRaisesRegex(ValueError,'IDEMPOTENCY'):self.s.save('q',b)
 def test_cas(self):
  self.s.save('q',self.body());b=self.body();b['event_id']='e2'
  with self.assertRaisesRegex(ValueError,'REVIEW_CONFLICT'):self.s.save('q',b)
 def test_coordinates_require_separate_review(self):
  b=self.body();b['regions']['question'][0]['rect'][0]=.1
  with self.assertRaisesRegex(ValueError,'SAVE_REGIONS'):self.s.save('q',b)
 def test_checks_required(self):
  b=self.body();b['checks']['shared_complete']=False
  with self.assertRaisesRegex(ValueError,'ALL_CHECKS'):self.s.save('q',b)
 def test_bounds_and_nan(self):
  for value in [-1,2,float('nan')]:
   b=self.body();b['status']='PENDING';b['regions']['question'][0]['rect'][0]=value
   with self.assertRaisesRegex(ValueError,'RECT'):self.s.save('q',b)
 def test_new_source_does_not_inherit_approval(self):
  self.s.save('q',self.body());self.s.items['q']['content_revision']='r2';self.assertEqual(self.s.get('q')['status'],'PENDING')
 def test_changed_source_rejected(self):
  (self.root/'a.pdf').write_bytes(b'changed')
  with self.assertRaisesRegex(ValueError,'SOURCE_CHANGED'):self.s.save('q',self.body())
 def test_render_idempotent(self):self.assertEqual(self.s.render('q','question',0),self.s.render('q','question',0));self.assertEqual(len(list((self.root/'state').glob('*.png'))),1)
 def test_decimal_not_question_or_table(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,50),'01. 1 02. 2 03. 3');p.insert_text((40,100),'1. A [2.5 points]');p.insert_text((40,200),'1.5%');p.insert_text((40,300),'2. B');ns,_=extract(d,'question','common','science',2);self.assertEqual([n['number'] for n in ns if n['kind']=='question'],[1,2]);d.close()
if __name__=='__main__':unittest.main()
