import unittest
from plan_delta import link


class ScopeTest(unittest.TestCase):
    def test_multi(self):
        self.assertEqual(link('광역계열: 융합\n인문사회계열: 전공(가,나),국어',
                              [('융합','a'),('전공(가,나)','b'),('국어','c')]), ['a','b','c'])

    def test_incomplete(self):
        for text in ('공학계열: 수학,누락', '수학', '전체', '광역계열: 수학,수학'):
            self.assertEqual(link(text,[('수학','a')]), [])

    def test_ambiguous(self):
        self.assertEqual(link('광역계열: 가,나',[('가','1'),('나','2'),('가,나','3')]),[])
        self.assertEqual(link('광역계열: 가',[('가','1'),('가','2')]),[])


if __name__=='__main__':
    unittest.main()
