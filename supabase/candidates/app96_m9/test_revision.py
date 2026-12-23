"""Offline regressions for the additional evidence and tier compiler."""

from collections import Counter
import unittest
import sys

from revision import REV
from catalog import HERE
from revision import items_v3, edges, report, read

sys.path.insert(0, str(HERE.parents[2] / "tool"))
from m9_english import labels  # noqa: E402


class ExpansionTest(unittest.TestCase):
    def test_english_evidence_boundaries(self):
        self.assertFalse(labels("학생" * 75, False))
        self.assertFalse(labels("교사 학생 수업 " * 20 + "금융 시장가격 임금 " * 10, False))
        self.assertEqual(labels("교사와 학생의 수업 " * 14, False)["fields"], ["교육"])
        self.assertNotIn("grammar_concepts", labels("[해설]⑤is→are", False))
        self.assertEqual(
            labels("[풀이]②관계사가 필요하다.①수동태가 필요하다.", True)["grammar_concepts"],
            ["관계사"],
        )

    def test_compiler(self):
        items = items_v3()
        seen = set()
        support = Counter()

        def checked():
            for i, j, t, ab, ba in edges(items):
                a, b = items[i], items[j]
                self.assertNotIn((i, j), seen)
                seen.add((i, j))
                self.assertTrue(ab and ba)
                self.assertNotEqual(a["exam_id"], b["exam_id"])
                self.assertEqual(a["curriculum"], b["curriculum"])
                self.assertEqual(a["subject"], b["subject"])
                self.assertNotIn("복합 갈래", ab)
                if t == "A":
                    self.assertEqual(a["item_type"], b["item_type"])
                if t == "B":
                    self.assertNotEqual(a["item_type"], b["item_type"])
                if a["domain"] == "문법":
                    self.assertTrue(a["grammar_periods"])
                    self.assertEqual(a["grammar_periods"], b["grammar_periods"])
                if a["subject"] == "한국사":
                    for k in ("periods", "themes"):
                        self.assertTrue(set(a[k]) & set(b[k]))
                if (
                    a["subject"] == "영어"
                    and "어법" in a["item_type"]
                    and any(q["source_revision"] == REV for q in (a, b))
                ):
                    self.assertTrue(set(a["grammar_concepts"]) & set(b["grammar_concepts"]))
                support[a["subject"], t] += 1
                yield i, j, t, ab, ba

        self.assertEqual(report(items, checked()), read("coverage_v3"))
        for s in ("국어", "수학", "영어", "통합사회", "통합과학"):
            for t in "ABC":
                self.assertGreater(support[s, t], 0)

    def test_mapping(self):
        items = items_v3()
        original = [
            q for q in items if q.get("link_revision") == REV and q["source_revision"] != REV
        ]
        self.assertEqual(
            Counter(q["subject"] for q in original),
            {"사회·문화": 19, "물리학Ⅰ": 10, "생명과학Ⅰ": 20, "지구과학Ⅰ": 18},
        )
        for q in original:
            self.assertIn(q["exam_subject_id"], (q["paper_subject_id"], q["solution_subject_id"]))
            self.assertNotEqual(q["paper_subject_id"], q["solution_subject_id"])


if __name__ == "__main__":
    unittest.main()
