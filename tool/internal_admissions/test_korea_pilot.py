import json
from pathlib import Path
import unittest
from calculator import expression
class OfficialExample(unittest.TestCase):
 def test_printed_literature_example(self):
  p=Path(__file__).resolve().parents[2]/'data/internal_admissions/korea_2027_example.json'
  f=json.loads(p.read_text())
  self.assertEqual(str(expression(f['expression'],f['input'])), f['expected'])
  self.assertFalse(f['publication_allowed'])
