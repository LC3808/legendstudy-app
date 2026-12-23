"""Targeted checks for the v4 delta. The old graph is deliberately not rebuilt."""

import unittest
from collections import Counter
from revision import read
from relations import edges, tokens
from revision_v4 import REV, INPUTS, pinned
from tempfile import NamedTemporaryFile


class DeltaTests(unittest.TestCase):
    def test_unpinned_base_is_never_parsed(self):
        with NamedTemporaryFile() as f:
            with self.assertRaisesRegex(ValueError, "original M9.3"):
                pinned(f.name)

    def test_new_scope_and_audio(self):
        items = [q for name in INPUTS for q in read(name)["items"]]
        self.assertEqual(len({q["question_id"] for q in items}), len(items))
        self.assertEqual(len(items), read("coverage_v4")["classified"] - 15139)
        audio = Counter()
        for q in items:
            self.assertTrue(q.get("paper_page") and q.get("solution_page"))
            if q["subject"] == "영어" and q["number"] <= 17:
                self.assertTrue(q["requires_audio"])
                self.assertFalse(q["playable"])
                self.assertEqual(list(tokens(q)), [])
                audio[q["exam_id"]] += 1
        self.assertEqual(Counter(audio.values()), Counter({17: 47}))

    def test_only_changed_relevant_edges(self):
        def sample(exam, kind, concept):
            return dict(
                exam_id=exam,
                subject="화학Ⅰ",
                domain="화학Ⅰ",
                unit="화학 결합",
                item_type=kind,
                concepts=[concept],
                curriculum="2015",
                affinity=["화학 결합 · " + concept],
                axes={},
                source_revision=REV,
            )

        qs = [sample(i, "자료 분석", "공유 결합") for i in range(4)]
        qs.extend(
            [sample(4, "자료 분석", "금속 결합"), sample(5, "그래프 해석", "공유 결합")]
        )
        result = {(a, b, t) for a, b, t, _, _ in edges(qs, {3}, {(0, 3)})}
        self.assertEqual(result, {(1, 3, "A"), (2, 3, "A"), (3, 5, "B")})


if __name__ == "__main__":
    unittest.main()
