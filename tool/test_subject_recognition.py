"""Observed foreign-language labels, using the additive canonical v1 subjects."""
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ingestion import parser
from ingestion.delta import safe_observation_fingerprint
from ingestion.normalizer import normalize
from ingestion.writer import approved_scope, assert_in_scope, ScopeViolation
from ingestion.parser import split_resource_kind, split_subject
from test_ingestion import raw, att, CRAWLED_AT

LABELS = ('독일어', '프랑스어', '스페인어', '중국어', '일본어',
          '러시아어', '아랍어', '베트남어', '한문')


class ForeignLabelTests(unittest.TestCase):
    def post(self, labels):
        return raw(post_id='9999', title='[2026년 9월 시행] 2027학년도 9월 모의평가',
                   attachments=[att(f'{i}/{kind}', f'2027학년도 9월 모의평가_f {label} {kind}.pdf')
                                for i, label in enumerate(labels)
                                for kind in ('문제', '정답,해설')])

    def test_observed_labels_recognized_without_post_id_exception(self):
        for label in LABELS:
            for kind in ('문제', '정답,해설'):
                left, _, _ = split_resource_kind(f'2027학년도 9월 모의평가_f {label} {kind}.pdf')
                self.assertEqual(split_subject(left), (label, False))
        plan = normalize(self.post(LABELS), CRAWLED_AT, map_subjects=True)
        self.assertEqual(len(plan.occurrences), 9)
        self.assertEqual(len(plan.resources), 18)
        self.assertNotIn('resource_subject_unknown', [q.kind for q in plan.quarantine])
        self.assertNotIn('subject_taxonomy_gap', [q.kind for q in plan.quarantine])
        self.assertEqual(plan.confidence, 'high')
        self.assertTrue(plan.publishable)
        assert_in_scope([plan], approved_scope([9999]))
        from ingestion.subjects import BY_CODE
        codes = ('german', 'french', 'spanish', 'chinese', 'japanese',
                 'russian', 'arabic', 'vietnamese', 'classical_chinese')
        expected = {label: BY_CODE[code].id for label, code in zip(LABELS, codes)}
        self.assertEqual({o['source_subject_key']: o['subject_id']
                          for o in plan.occurrences}, expected)
        self.assertEqual({o['mapping_status'] for o in plan.occurrences}, {'provisional'})

    def test_blocking_metadata_still_holds_whole_post(self):
        # Safety preserved: a real structural/blocking gap (no parseable exam
        # year/month) still holds the whole post, unlike a deferred taxonomy gap.
        post = raw(post_id='8888', title='제목 미상',
                   attachments=[att('a/1', '2027학년도 9월 모의평가_f 국어 문제.pdf')])
        plan = normalize(post, CRAWLED_AT, map_subjects=True)
        self.assertEqual(plan.confidence, 'low')
        self.assertFalse(plan.publishable)
        with self.assertRaises(ScopeViolation):
            assert_in_scope([plan], approved_scope([8888]))

    def test_unrelated_accepted_fingerprint_unchanged(self):
        for labels, should_change in ((('국어', '영어'), False), (LABELS, True)):
            post = self.post(labels)
            current = normalize(post, CRAWLED_AT, map_subjects=True)
            old_tokens = tuple(t for t in parser.SUBJECT_TOKENS if t not in LABELS)
            with patch.object(parser, 'SUBJECT_TOKENS', old_tokens):
                previous = normalize(post, CRAWLED_AT, map_subjects=True)
            self.assertEqual(safe_observation_fingerprint(post, current) !=
                             safe_observation_fingerprint(post, previous), should_change)

    def test_mapping_only_fingerprint_impact(self):
        from ingestion.subjects import ALIASES
        prior_aliases = {k: v for k, v in ALIASES.items() if k not in LABELS}
        for labels, changed in ((('국어', '영어'), False), (LABELS, True)):
            post = self.post(labels)
            current = normalize(post, CRAWLED_AT, map_subjects=True)
            with patch.dict(ALIASES, prior_aliases, clear=True):
                prior = normalize(post, CRAWLED_AT, map_subjects=True)
            self.assertEqual(safe_observation_fingerprint(post, current) !=
                             safe_observation_fingerprint(post, prior), changed)

    def test_preflight_requires_seed_before_apply(self):
        from ingestion.apply import preflight, resolve, ApplyAborted
        from ingestion.subjects import SUBJECTS_V1
        from test_ingestion import FakeDb
        posts = [resolve(normalize(self.post(LABELS), CRAWLED_AT, map_subjects=True))]
        old = FakeDb(subjects=SUBJECTS_V1[:-9])
        with self.assertRaises(ApplyAborted):
            preflight(old, posts, 0)
        self.assertEqual(preflight(FakeDb(), posts, 0).subjects_v1, 32)

    def test_seed_files_match_canonical_identifiers(self):
        from ingestion.subjects import SUBJECTS_V1
        root = Path(__file__).resolve().parents[1]
        full = (root / 'supabase/seed/subjects_taxonomy_v1.sql').read_text()
        delta = (root / 'supabase/seed/subjects_taxonomy_v1_foreign_additions.sql').read_text()
        for subject in SUBJECTS_V1:
            self.assertIn(subject.id, full)
        for subject in SUBJECTS_V1[-9:]:
            self.assertIn(subject.id, delta)
            self.assertIn(subject.code, delta)
        for subject in SUBJECTS_V1[:-9]:
            self.assertNotIn(subject.id, delta)
        self.assertIn('on conflict (taxonomy_version, code) do nothing', delta)

    def test_unknown_and_word_boundary_remain_unknown(self):
        self.assertEqual(split_subject('시험 가짜독일어'), (None, False))
        self.assertEqual(split_subject('시험 미등록과목'), (None, False))


if __name__ == '__main__':
    unittest.main()
