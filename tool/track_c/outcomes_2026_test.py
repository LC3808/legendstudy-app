"""Focused checks for the 2026 PDF batch. No original files required."""
import unittest
from decimal import Decimal
from outcomes_2026 import Batch, number, ratio


class SourceScopeTest(unittest.TestCase):
    def test_round_at_published_precision(self):
        ratio(Decimal(68),Decimal(10),number('6.8:1'))
        ratio(Decimal(21),Decimal(8),number('2.63:1'))
        with self.assertRaises(ValueError):
            ratio(Decimal(21),Decimal(8),number('2.62:1'))

    def test_markers_not_zero(self):
        b = Batch(None)
        b.add('가군','단위','학과',(1,0,2,[1,2,3,4,5]),
              ['A','B','C','D','E'],['0','-','실기','등록자 2명 이하','미공개(등록인원 3명 이하)'])
        cells = next(iter(b.rows.values()))['metrics']
        self.assertEqual([m['value'] for m in cells],['0',None,None,None,None])
        self.assertEqual([m['status'] for m in cells],
                         ['reported','dash_unspecified','practical_instead_of_score',
                          'not_disclosed','not_disclosed'])
        with self.assertRaises(ValueError):
            number('')

    def test_population_separation_and_duplicate_rejection(self):
        b = Batch(None)
        args = ('정시','학과','모집단위',(1,0,2,[1]),['수능등급평균'],['3.00'])
        b.add(*args,'최초합격자')
        b.add(*args,'최종합격자')
        with self.assertRaises(ValueError):
            b.add(*args,'최종합격자')

    def test_quota_after_transfer(self):
        b = Batch(None)
        b.add('정원내','학과','모집단위',(1,0,2,[1,2,3,4]),
              ['모집인원(이월전)','모집인원(이월후)','지원인원','경쟁률'],['5','7','49','7.00'])


if __name__ == '__main__':
    unittest.main()
