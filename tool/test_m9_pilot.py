"""Run with python3 -B -m unittest discover -s tool -p test_m9_pilot.py."""

from collections import Counter
from itertools import combinations
import unittest

if __package__:
    from . import m9_pilot as m
else:
    import m9_pilot as m


class PilotTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rules = m.read(m.RULES)
        cls.pilot = m.read(m.DATA/'m9/verified.json')

    def test_catalog_and_preserved_variants_are_disjoint(self):
        catalog, even_keys, even_questions = m.inventory()
        questions = sum(int(r['points']) for r in catalog.values())
        self.assertEqual((len(catalog), questions), (3952, 98030))
        self.assertEqual((len(catalog)+even_keys, questions+even_questions), (3987, 99255))

    def test_every_pilot_item_uses_real_key_and_both_resource_revisions(self):
        self.assertEqual(self.pilot['revision'], self.rules['revision'])
        items = self.pilot['items']
        self.assertEqual(len(items), 96)
        self.assertEqual(len({r['question_id'] for r in items}), len(items))
        keys, questions = m.pilot_data()
        refs = m.document_pairs()
        self.assertEqual(sum(len(questions[keys[k]['id']]) for k in refs), 540)
        self.assertEqual(Counter(r['subject'] for r in items),
                         {'국어': 12, '수학': 30, '영어': 18, '통합과학': 10, '통합사회': 18, '한국사': 8})
        self.assertEqual(sum('paper_page' in r for r in items), 53)
        for r in items:
            key = (r['exam_id'], r['subject'])
            k = keys[key]
            q = questions[k['id']][r['number']]
            self.assertEqual(r['answer_key_version_id'], k['id'])
            self.assertEqual(r['exam_subject_id'], k['exam_subject_id'])
            self.assertEqual(r['variant'], k['paper_variant'])
            self.assertEqual(r['points'], int(q['points']))
            self.assertEqual(r['question_id'], q['question_id'])
            self.assertEqual(q['answer_type'], 'multiple_choice')
            self.assertFalse(q['all_credit'])
            self.assertIs(r['verified'], True)
            self.assertEqual(r['curriculum'], '2015')
            self.assertFalse(r.keys() & {'answer', 'accepted_answers', 'all_credit', 'difficulty', 'text'})
            self.assertGreaterEqual(r['solution_page'], 1)
            self.assertGreaterEqual(r.get('paper_page', 1), 1)
            for role, prefix in [('question', 'paper'), ('answer_explanation', 'solution')]:
                record = refs[key][role]
                self.assertEqual(r[prefix+'_id'], record['id'])
                self.assertEqual(r[prefix+'_sha256'], record['sha256'])
                self.assertEqual(r['source'], record['source_url'])
            self.assertIn([r['domain'], r['unit'], '|'.join(r['concepts']), r['item_type']],
                          [v[:4] for v in self.rules['subjects'][r['subject']]])

    def test_only_cross_exam_concept_matches(self):
        pairs = [(a, b) for a, b in combinations(self.pilot['items'], 2)
                 if a['exam_id'] != b['exam_id'] and set(a['concepts']) & set(b['concepts'])
                 and all(a[k] == b[k] for k in ('subject', 'curriculum', 'unit', 'item_type'))]
        self.assertEqual(len(pairs), 47)
        self.assertEqual(len({r['question_id'] for pair in pairs for r in pair}), 61)
        self.assertTrue(any(a['concepts'] == ['복소수'] and a['paper_page'] == b['paper_page'] == 1
                            for a, b in pairs))

    def test_absent_duplicate_or_conflicting_intent_is_not_a_classification(self):
        tag = '복소수 계산하기'
        self.assertIsNone(m.classify(self.rules, '영어', tag))
        self.assertIsNone(m.classify(self.rules, '수학', '복소수 계산하기 또는 다른 유형'))
        duplicate = self.rules['subjects']['수학'] * 2
        self.assertIsNone(m.classify({'subjects': {'수학': duplicate}}, '수학', tag))
        one = dict(accepted_answers=[3], answer_type='multiple_choice', all_credit=False)
        entry = '1. [출제의도] ' + tag
        sample = '1 ③\n' + entry
        self.assertEqual(len(list(m.analyze_pages([sample], self.rules, '수학', {1: one}))), 1)
        for text, override in [('1 ③', {}), (sample + '\n' + entry, {}), ('1 ⑤\n' + entry, {}),
                               (sample, {'all_credit': True}), (sample, {'answer_type': 'numeric'}),
                               (sample, {'accepted_answers': [3, 4]})]:
            self.assertEqual(list(m.analyze_pages([text], self.rules, '수학', {1: one | override})), [])

    def test_location_falls_back_to_whole_pdf_and_multiple_concepts_stay_together(self):
        self.assertEqual(m.paper_pages(['1. x', '2. y'], 2), {1: 1, 2: 2})
        for pages in [['1. x'], ['1. x', '1. y', '2. z'], ['2. x', '1. y']]:
            self.assertEqual(m.paper_pages(pages, 2), {})
        self.assertEqual(sum(len(r['concepts']) > 1 for r in self.pilot['items']), 5)


if __name__ == '__main__':
    unittest.main()
