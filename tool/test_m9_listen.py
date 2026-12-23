"""Validate the English delta without publishing any item, answer or audio text."""

import unittest
from collections import Counter, defaultdict

from tool import m9_listen as spec


class EnglishDeltaTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        root = spec.DATA / "m9"
        cls.patch = spec.read(root / "listen.json")
        cls.old = {
            q["question_id"]: q
            for name in ("expanded", "held", "kice")
            for q in spec.read(root / f"{name}.json")["items"]
        }

    def test_new_ids_and_bindings(self):
        self.assertEqual(self.patch["revision"], spec.REVISION)
        references = {q["answer_key_version_id"]: q for q in self.old.values()}
        answers = spec.key_rows()[1]
        items = self.patch["items"]
        self.assertEqual(len(items), len({q["question_id"] for q in items}))
        self.assertEqual(Counter(q["domain"] for q in items), {"듣기": 799, "읽기": 6})
        for q in items:
            self.assertNotIn(q["question_id"], self.old)
            key = q["answer_key_version_id"]
            for field in spec.SCOPED:
                self.assertEqual(q[field], references[key][field])
            self.assertTrue(q["verified"] and q["concepts"] and q["item_type"])
            self.assertEqual(q["subject"], "영어")
            self.assertEqual(answers[key][q["number"] - 1]["question_id"], q["question_id"])
            self.assertRegex(q["intent_sha256"], r"^[a-f0-9]{64}$")
            self.assertFalse({"answer", "accepted_answers", "path", "text", "audio_url"} & q.keys())
            if q["number"] > 17:
                self.assertEqual(q["domain"], "읽기")
                self.assertTrue(q.get("playable", True))
                self.assertFalse(q.get("requires_audio", False))

    def test_audio_is_analysis_only(self):
        listening = defaultdict(set)
        shared = defaultdict(set)
        for q in self.patch["items"]:
            if q["domain"] != "듣기":
                continue
            self.assertIs(q["requires_audio"], True)
            self.assertIs(q["playable"], False)
            listening[q["answer_key_version_id"]].add(q["number"])
            if q["number"] in (16, 17):
                self.assertEqual(q["passage_page"], q["paper_page"])
                shared[q["passage_group"]].add(q["number"])
        self.assertEqual(len(listening), 47)
        self.assertEqual(len(shared), 47)
        self.assertTrue(all(nums == set(range(1, 18)) for nums in listening.values()))
        self.assertTrue(all(nums == {16, 17} for nums in shared.values()))

    def test_bounded_translation_and_correction(self):
        filler = "내용" * 60
        self.assertFalse(spec.reading_delta(filler + "교실 교실 교실", False))
        self.assertFalse(
            spec.reading_delta(filler + "교실 교사 교실 기후변화 생태계 기후변화", False)
        )
        self.assertFalse(spec.reading_delta(filler + "[해설]교실 교사 교실", False))
        self.assertEqual(spec.reading_delta(filler + "교실 교사 교실", False), {"fields": ["교육"]})
        self.assertFalse(spec.reading_delta("has → have", False))
        self.assertEqual(spec.reading_delta("has → have", True), {"grammar_concepts": ["수일치"]})

    def test_existing_labels_not_replaced(self):
        prior = spec.read(spec.DATA / "m9/english.json")
        delta = self.patch["enrichments"]
        for key, patch in delta.items():
            q = self.old[key]
            self.assertGreater(q["number"], 17)
            self.assertEqual(q["subject"], "영어")
            self.assertFalse((q.keys() | prior.get(key, {}).keys()) & patch.keys())
            self.assertRegex(patch["enrichment_sha256"], r"^[a-f0-9]{64}$")
            if "grammar_concepts" in patch:
                self.assertIn("어법", q["item_type"])
        self.assertEqual(sum("fields" in patch for patch in delta.values()), 22)
        self.assertEqual(sum("grammar_concepts" in patch for patch in delta.values()), 11)
