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
 def test_continuation_keeps_column_without_heading(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,100),'1. first');p.insert_text((320,100),'2. long question');p=d.new_page();p.insert_text((40,60),'continued condition');p.insert_text((320,200),'3. next')
  ns,_=extract(d,'question','common','science',3);q=next(n for n in ns if n.get('number')==2)
  self.assertTrue(any(r['page']==1 and r['rect'][0]<.1 and r['rect'][2]<.6 for r in q['segments']));d.close()
 def test_shared_heading_can_establish_left_column(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,100),'[1~2] shared passage');p.insert_text((320,200),'1. first');p.insert_text((320,300),'2. next')
  ns,_=extract(d,'question','common','science',2);b=next(n for n in ns if n['kind']=='shared');self.assertLess(b['segments'][0]['rect'][0],.1);d.close()
 def test_fullwidth_heading_preserves_circled_answers(self):
  from refine import HEADING_TRANSLATION
  self.assertEqual('８. 정답 ③'.translate(HEADING_TRANSLATION),'8. 정답 ③')
  self.assertEqual('１．５'.translate(HEADING_TRANSLATION),'1.5')
 def test_superscript_belongs_to_its_question_not_previous(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,100),'1. first');p.insert_text((40,300),'2. equation');p.insert_text((150,293),'x-3',fontsize=8)
  ns,_=extract(d,'question','common','math',2);q1=next(n for n in ns if n.get('number')==1);q2=next(n for n in ns if n.get('number')==2)
  self.assertLess(q2['segments'][0]['rect'][1]*p.rect.height,285);self.assertEqual(q1['segments'][-1]['rect'][3],q2['segments'][0]['rect'][1]);d.close()
 def test_point_evidence_states_do_not_conflate_embedded_scores(self):
  from refine import point_evidence_status
  self.assertEqual(point_evidence_status([],2),'NOT_EXTRACTED')
  self.assertEqual(point_evidence_status(['2'],None),'NOT_VERIFIED')
  self.assertEqual(point_evidence_status(['2','1'],2),'NOT_VERIFIED')
  self.assertEqual(point_evidence_status(['2'],2),'MATCH')
  self.assertEqual(point_evidence_status(['1.5'],2),'MISMATCH')

 def test_solution_heading_without_period(self):
  d=fitz.open();p=d.new_page()
  p.insert_text((40,100),'1. [출제의도] 첫 해설',fontname='korea')
  p.insert_text((40,220),'2 [출제의도] 다음 해설',fontname='korea')
  ns,_=extract(d,'explanation','common','geography',2)
  self.assertEqual([n['number'] for n in ns],[1,2])
  d.close()

 def test_solution_heading_does_not_steal_previous_fraction(self):
  d=fitz.open();p=d.new_page()
  p.insert_text((40,100),'1. First solution')
  p.insert_text((160,293),'5',fontsize=8)
  p.insert_text((160,304),'6',fontsize=8)
  p.insert_text((40,320),'2. [출제의도] 다음 해설',fontname='korea')
  ns,_=extract(d,'explanation','common','math',2)
  first,second=ns
  self.assertGreater(first['segments'][-1]['rect'][3]*p.rect.height,304)
  self.assertGreater(second['segments'][0]['rect'][1]*p.rect.height,304)
  d.close()
 def test_last_question_retains_following_pages(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,100),'1. Final explanation');p=d.new_page();p.insert_text((40,100),'continued proof and final answer')
  ns,_=extract(d,'explanation','common','science',1)
  self.assertEqual([s['page'] for s in ns[0]['segments']],[0,1]);d.close()
 def test_first_page_continuation_precedes_first_heading(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,300),'1. first column');p.insert_text((320,60),'continued conclusion');p.insert_text((320,120),'2. next question')
  ns,_=extract(d,'explanation','common','science',2);q=next(n for n in ns if n.get('number')==1)
  right=next(r for r in q['segments'] if r['rect'][0]>.5)
  self.assertLess(right['rect'][1]*p.rect.height,50);d.close()
 def test_spanning_header_not_repeated_in_previous_column(self):
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.insert_text((40,65),'제2외국어 영역',fontname='korea',fontsize=35)
  p.insert_text((40,180),'1. First');p.insert_text((320,180),'2. Next')
  ns,_=extract(d,'question','common','foreign',2)
  q=next(n for n in ns if n.get('number')==1)
  self.assertEqual(len(q['segments']),1);d.close()
 def test_vector_header_parallel_starts_have_no_fake_continuation(self):
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.draw_line((40,145),(560,145));p.insert_text((40,140),'2')
  p.insert_text((40,170),'1. First');p.insert_text((320,170),'2. Next')
  ns,_=extract(d,'question','common','foreign',2)
  self.assertEqual(len(ns[0]['segments']),1);d.close()
 def test_decimal_not_question_or_table(self):
  d=fitz.open();p=d.new_page();p.insert_text((40,50),'01. 1 02. 2 03. 3');p.insert_text((40,100),'1. A [2.5 points]');p.insert_text((40,200),'1.5%');p.insert_text((40,300),'2. B');ns,_=extract(d,'question','common','science',2);self.assertEqual([n['number'] for n in ns if n['kind']=='question'],[1,2]);d.close()
 def test_math_trim_keeps_graph_and_drops_page_furniture(self):
  from refine import trim_math_segment
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.draw_line((30,80),(570,80));p.draw_line((30,740),(570,740))
  p.insert_text((40,65),'PAGE HEADER');p.insert_text((40,130),'1. Graph question')
  p.draw_rect(fitz.Rect(60,200,180,300));p.insert_text((40,340),'A B C D E')
  p.insert_text((40,770),'PAGE FOOTER')
  r=trim_math_segment(p,[35,40,298,790],'question')
  self.assertGreater(r[1],80);self.assertLess(r[3],400);self.assertGreater(r[3],340)
  self.assertLess(r[1],130);d.close()
 def test_bottom_notice_box_top_rule_does_not_extend_question(self):
  from refine import trim_math_segment
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.insert_text((320,100),'30. Question [4 points]')
  p.draw_rect(fitz.Rect(320,140,560,230));p.insert_text((330,180),'Actual conditions')
  p.draw_rect(fitz.Rect(320,650,560,740))
  p.insert_text((330,680),'확인 사항',fontname='korea')
  p.insert_text((330,710),'Do not include this instruction')
  r=trim_math_segment(p,[310,80,580,780],'question')
  self.assertGreater(r[3],230);self.assertLess(r[3],250)
  d.close()
 def test_notice_box_as_separate_strokes(self):
  from refine import trim_math_segment
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.insert_text((320,100),'30. Question');p.draw_rect(fitz.Rect(320,140,560,230))
  p.insert_text((330,180),'Conditions remain')
  for a,b in [((320,650),(560,650)),((320,650),(320,740)),((560,650),(560,740)),((320,740),(560,740))]:p.draw_line(a,b)
  p.insert_text((330,680),'확인 사항',fontname='korea')
  r=trim_math_segment(p,[310,80,580,780],'question')
  self.assertGreater(r[3],230);self.assertLess(r[3],250);d.close()
 def test_math_explanation_keeps_formula_past_page_midpoint(self):
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.insert_text((40,100),'1. Proof');p.insert_text((299,180),'dt',fontsize=8)
  p.insert_text((320,300),'2. Next proof')
  ns,_=extract(d,'explanation','common','수학',2)
  q=next(n for n in ns if n.get('number')==1)
  self.assertGreater(q['segments'][0]['rect'][2]*600,310)
  self.assertIn('dt',p.get_text(clip=fitz.Rect(*[v*(600 if j%2==0 else 800) for j,v in enumerate(q['segments'][0]['rect'])])))
  d.close()
 def test_math_empty_continuation_is_removed(self):
  from refine import trim_math_segment
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.draw_line((30,80),(570,80));p.insert_text((40,65),'HEADER')
  self.assertIsNone(trim_math_segment(p,[35,40,298,100],'explanation'));d.close()
 def test_math_multicolumn_continuation_is_retained(self):
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.draw_line((30,80),(570,80));p.draw_line((30,740),(570,740))
  p.insert_text((40,300),'1. Proof');p.insert_text((320,120),'continued formula')
  p.insert_text((320,250),'2. Next proof')
  ns,_=extract(d,'explanation','common','수학',2)
  self.assertEqual(len(ns[0]['segments']),2)
  right=ns[0]['segments'][1];self.assertLess(right['rect'][1]*800,120)
  self.assertGreater(right['rect'][3]*800,120);d.close()
class ElectiveColumnTests(unittest.TestCase):
 def test_split_answer_grid_not_a_question(self):
  d=fitz.open();p=d.new_page()
  p.insert_text((40,90),'11.')
  p.insert_text((100,90),'③12.',fontname='korea')
  p.insert_text((170,90),'⑤13.',fontname='korea')
  p.insert_text((40,250),'11. Actual explanation')
  ns,_=extract(d,'explanation','공통','한국사',20)
  self.assertEqual(len(ns),1);self.assertIn('Actual',ns[0]['text']);d.close()
 def test_history_footer_removed_without_losing_image(self):
  from refine import trim_math_segment
  d=fitz.open();p=d.new_page(width=600,height=800)
  p.insert_text((40,100),'1. Historical image')
  p.draw_rect(fitz.Rect(50,150,250,300));p.insert_text((40,340),'A B C D E')
  p.insert_text((265,760),'1');p.insert_text((500,770),'LOGO')
  r=trim_math_segment(p,[35,80,580,790],'explanation',history_footer=True)
  self.assertGreater(r[3],340);self.assertLess(r[3],400);d.close()
 def test_bracket_banner_is_not_body_mention(self):
  from refine import elective_banner
  self.assertTrue(elective_banner('[확률과통계]'))
  self.assertFalse(elective_banner('확률과 통계의 성질을 이용하면'))
 def test_three_column_section_reading_order(self):
  d=fitz.open();p=d.new_page(width=900,height=1200)
  p.insert_text((40,100),'22. Common solution')
  p.insert_text((390,200),'[확률과통계]',fontname='korea')
  p.insert_text((320,260),'23. Probability')
  p.insert_text((600,100),'24. Probability continuation')
  p=d.new_page(width=900,height=1200)
  p.insert_text((40,100),'30. Probability final')
  p.insert_text((120,600),'[미적분]',fontname='korea')
  p.insert_text((40,660),'23. Calculus')
  p.insert_text((320,100),'24. Calculus continuation')
  p.insert_text((600,100),'25. Calculus')
  ns,_=extract(d,'explanation','확률과 통계','수학',30)
  selected=[n for n in ns if n['selected']]
  self.assertEqual([n['number'] for n in selected],[22,23,24,30])
  self.assertTrue(all(n['section_verified'] for n in selected))
  final=next(n for n in ns if n['number']==30)
  self.assertLess(final['segments'][-1]['rect'][3]*1200,600)
  d.close()
if __name__=='__main__':unittest.main()
