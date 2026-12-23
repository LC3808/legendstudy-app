import unittest

from zero96 import CARRY, classify, conditions, proposals, track_key


class ZeroRules(unittest.TestCase):
    def test_carry_only_for_regular_zero_total(self):
        for scope in ['정원내','정원외']:
            self.assertEqual(classify('정시(다)',scope,0,[0,0]), CARRY)
            self.assertNotEqual(classify('정시(다)',scope,1,[1,0]), CARRY)
            self.assertNotEqual(classify('수시',scope,0,[0]), CARRY)

    def test_no_missing_or_bad_totals(self):
        for cells in [[None],['-'],[''],[False],[2,0],[-1,1,0]]:
            with self.assertRaises(ValueError):
                classify('정시(나)','정원외',0,cells)

    def test_duplicate_ambiguous_and_conflicting_are_not_linked(self):
        rec = dict(university_id='a',region='r',campus_label='b',phase='정시(가)',
                   scope='정원외',category='수능위주',track='수능',unit_scope='공학계열: 컴퓨터')
        group = track_key(rec)
        item = dict(group=group,record=rec)
        z = dict(group=group,unit='컴퓨터',page=5,table=0,row=1,unit_index=0,
                 classification=CARRY)
        self.assertTrue(proposals([z],{}, {'a':item},set()))
        self.assertFalse(proposals([z,z],{}, {'a':item},set()))
        self.assertFalse(proposals([z],{group:[('컴퓨터','id')]},{'a':item},set()))
        self.assertFalse(proposals([z],{}, {'a':item,'b':item},set()))

    def test_do_not_infer_conversion(self):
        self.assertEqual(conditions(None,None),{})
        self.assertEqual(conditions('한국사가산점미적용',None),{'history_bonus':'not_applied'})
        self.assertEqual(conditions('통합사회20%/통합과학20%','30'),{})
        self.assertEqual(conditions('통합사회20%/통합과학20%','40')['inquiry_percent']['통합사회'],'20')


if __name__ == '__main__':
    unittest.main()
