import unittest,tempfile,json,hashlib
from pathlib import Path
import pymupdf as fitz
from map_catalog import file_meta,subject,excluded
from inventory import inspect,sha
from pilot import anchors,make_regions

class IdentityTests(unittest.TestCase):
 def meta(self,name,text):return file_meta({'display_path':name},[text])
 def test_csat_academic_year(self):
  x=self.meta('3학년/2027학년도 수능_수학 문제.pdf','2027학년도 대학수학능력시험 수학영역');self.assertEqual((x['year'],x['academic_year'],x['exam_type']),(2026,2027,'csat'))
 def test_evaluation_academic_year(self):
  x=self.meta('3학년/2026학년도 6월 모의평가_영어 정답.pdf','2026학년도 대학수학능력시험 6월 모의평가 영어 영역 정답표');self.assertEqual(x['year'],2025);self.assertEqual(x['role'],'answer');self.assertTrue(x['content_exam_confirmed'])
 def test_national_not_shifted(self):
  x=self.meta('1학년/2026년 9월 고1_영어 문제.pdf','2026학년도 9월 고1 전국연합학력평가 영어');self.assertEqual(x['year'],2026)
 def test_future_year_parameter(self):
  x=file_meta({'display_path':'3학년/2028학년도 수능_국어 문제.pdf'},['2028학년도 대학수학능력시험 국어'],[2027]);self.assertIsNone(x['exclude']);self.assertEqual(x['year'],2027)
 def test_answer_table_not_explanation(self):
  x=self.meta('3학년/2026학년도 6월 모의평가_영어 정답,해설.pdf','2026학년도 대학수학능력시험 6월 모의평가 영어 영역 정답표 1 2 3');self.assertFalse(x['content_role_confirmed'])
 def test_scope(self):
  self.assertEqual(excluded('한문','evaluation_mock'),'NON_CSAT_FOREIGN');self.assertIsNone(excluded('한문','csat'));self.assertEqual(excluded('인간발달','csat'),'VOCATIONAL')
 def test_aliases(self):
  self.assertEqual(subject('물리학Ⅱ'),'물리학2');self.assertEqual(subject('생명과학 문제'),'생명과학1');self.assertEqual(subject('국어(언매)'),'국어')
 def test_filename_is_not_evidence(self):
  x=self.meta('1학년/2026년 9월 고1_영어 문제.pdf','2025학년도 9월 고1 전국연합학력평가 영어');self.assertFalse(x['content_exam_confirmed'])
 def test_wrong_subject_blocks(self):
  x=self.meta('3학년/2026년 10월 고3_생활과윤리 문제.pdf','2026학년도 10월 고3 전국연합학력평가 사회탐구영역(윤리와사상)');self.assertTrue(x['content_mismatch'])
 def test_invalid_pdf(self):
  with tempfile.TemporaryDirectory() as d:
   r=Path(d);(r/'text').mkdir();p=r/'bad.pdf';p.write_bytes(b'not pdf');x=inspect((str(r),str(p),str(r)));self.assertEqual(x['status'],'INVALID');self.assertEqual(p.read_bytes(),b'not pdf')
 def test_source_unchanged_and_column_boundary(self):
  with tempfile.TemporaryDirectory() as d:
   r=Path(d);(r/'text').mkdir();p=r/'test.pdf';doc=fitz.open();page=doc.new_page(width=840,height=1100);page.insert_text((60,100),'1. Left question');page.insert_text((440,100),'2. Right question');doc.save(p);doc.close();before=(sha(p),p.stat().st_mtime_ns);x=inspect((str(r),str(p),str(r)));self.assertEqual(before,(sha(p),p.stat().st_mtime_ns));self.assertEqual(x['pdf_status'],'PARSED_RENDERED')
   doc=fitz.open(p);aa,_=anchors(doc);regions=make_regions(doc,aa);self.assertEqual(len(regions),2);self.assertGreater(regions[0]['segments'][0]['rect'][2]*840,420);self.assertEqual(regions[0]['review'],'NOT_REVIEWED');doc.close()
if __name__=='__main__':unittest.main()
