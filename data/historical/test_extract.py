import csv
import unittest
from extract import questions, root


class HistoricalEvidence(unittest.TestCase):
    def test_item_numbers_and_multiple_answers(self):
        tr = '<tr><td>1</td><td>1.5</td><td>1,5</td></tr>'
        self.assertEqual(questions('정답 배점<tbody>'+tr), [('1,5','1.5')])
        self.assertEqual(questions('정답 배점<tbody>'+tr+tr), [])

    def test_separate_sources(self):
        def read(name):
            with (root/name).open() as f:
                return list(csv.DictReader(f))

        papers = read('papers.csv')
        legacy = read('legacy.csv')
        self.assertEqual(len({r['paper_id'] for r in papers}), len(papers))
        self.assertEqual(len({r['url'] for r in legacy}), len(legacy))
        for row in legacy:
            self.assertEqual(int(row['year'])+1, int(row['academic_year']))
            self.assertEqual(row['variant'], 'UNKNOWN')
        for row in papers+legacy:
            for field in ('answers','points'):
                if row[field]:
                    self.assertEqual(len(row[field].split()), int(row.get('parsed_count') or row['table_rows']))
        self.assertEqual(len(read('summary.csv')),63)
        self.assertTrue(all(r['actual_denominator']=='UNKNOWN' for r in read('summary.csv')))

if __name__ == '__main__':
    unittest.main()
