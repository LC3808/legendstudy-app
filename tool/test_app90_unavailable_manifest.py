"""Raw-only publication must require an exact, documented E manifest."""
import copy
import json
from pathlib import Path
import tempfile
import unittest
from build_app90_answer_sql import build, R

class UnavailableManifestTest(unittest.TestCase):
    def test_rejects_wrong_or_duplicate_scope_and_non_e_evidence(self):
        manifest = json.loads((R / 'data/mock_expansion/app90_cutoffs_20261206/gradepending15_unavailable.json').read_text())
        with tempfile.TemporaryDirectory() as tmp:
            for mode in ('duplicate', 'wrong-key', 'wrong-tier', 'complete-boundaries'):
                with self.subTest(mode=mode):
                    value = copy.deepcopy(manifest)
                    if mode == 'duplicate':
                        value['rows'].append(value['rows'][0])
                    elif mode == 'wrong-key':
                        value['rows'][0]['key_id'] = '00000000-0000-0000-0000-000000000000'
                    elif mode == 'wrong-tier':
                        value['rows'][0]['evidence_tier'] = 'A'
                    else:
                        value['rows'][0]['raw_table_evidence']['raw_table_status'] = 'READY'
                    path = Path(tmp) / 'manifest.json'
                    path.write_text(json.dumps(value))
                    with self.assertRaises(AssertionError):
                        build('data/mock_expansion/app90_answers_20261206/verified_gradepending15_followup.json',
                              str(Path(tmp) / mode),
                              'data/mock_expansion/app90_answers_20261206/verified_union_subset.json',
                              R / 'supabase/candidates/app90_registry_gradepending15_20261206/planned_snapshot.json',
                              str(path))

if __name__ == '__main__':
    unittest.main()
