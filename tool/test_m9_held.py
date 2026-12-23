"""Only new tags, new axes and parser edge cases. No PDFs or external services."""

import unittest
from collections import Counter
from tool import m9_held as held
from tool import m9_held_topics as topics


class RecoveryTest(unittest.TestCase):
    def test_exact_complete_key(self):
        rows = [
            dict(question_number=i, answer_type=kind, accepted_answers=[v], all_credit=False)
            for i, kind, v in [(23, "multiple_choice", 3), (24, "numeric", 17)]
        ]
        self.assertTrue(held.matches("23 ③ 24 17", rows))
        for text in ["23 ① 24 17", "23 ③ 24 171", "23 ③ 24 ②", "23 ③ 24", "23 ③ 25 17"]:
            self.assertFalse(held.matches(text, rows))
        rows[-1]["all_credit"] = True
        self.assertFalse(held.matches("23 ③ 24 17", rows))

    def test_booklet_scope_and_ambiguity(self):
        text = "한국사 정답\n1 ③ 2 ①\n1. [출제의도] 고려 이해하기\n경제 정답\n1 ② 2 ④\n1. [출제의도] 환율 이해하기\n2. [출제의도] 환율 계산하기"
        rows = [
            dict(question_number=i, answer_type="multiple_choice", accepted_answers=[v], all_credit=False)
            for i, v in [(1, 2), (2, 4)]
        ]
        k = dict(subject="경제", grade="3")
        sections = held.scope(k, rows, [text], None, False)
        self.assertEqual(held.phrases([text], sections)[1][0][1], "환율 이해하기")
        self.assertEqual(held.scope(k, rows, [text + "\n" + text], None, False), [])
        self.assertEqual(held.scope({**k, "subject": "한국사"}, rows, [text], None, False), [])

    def test_group_must_match_tasks(self):
        txt = "41~42. [출제의도] 글의 제목 파악하기, 문맥상 어휘 파악하기"
        group = held.phrases([txt], [(1, 45, 0, len(txt))])
        self.assertEqual(group[42], [(1, "문맥상 어휘 파악", (41, 42))])
        self.assertFalse(held.phrases([txt.replace("42", "43")], [(1, 45, 0, len(txt))]))
        txt = "1. [ ] 출제의도 수열의 합을 활용하여 문제\n해결하기\n2. [ ] 글의 목적 추론하기 출제의도"
        found = held.phrases([txt], [(1, 2, 0, len(txt))])
        self.assertEqual(found[1][0][1], "수열의 합을 활용하여 문제 해결하기")
        self.assertEqual(found[2][0][1], "글의 목적 추론하기")

    def test_axis_boundaries(self):
        calc = topics.classify("수학", "사인법칙과 코사인법칙을 활용하여 문제 해결하기")
        self.assertEqual(calc["concepts"], ["사인법칙", "코사인법칙"])
        self.assertEqual(topics.math_axes("코사인법칙")[1], ["코사인법칙"])
        self.assertEqual(topics.classify("한국사", "고조선의 특징 이해하기")["periods"], ["고조선"])
        self.assertEqual(
            topics.classify("물리학Ⅰ", "파동의 성질 자료 분석 및 해석하기")["item_type"], "자료 분석"
        )
        context = topics.passage((1, 2, 1), ["[1~2] 작품"], "[현대 시·고전 수필]\n[1~2] 출전")
        q = topics.korean("표현상의 특징 파악", context)
        self.assertEqual(q["genres"], ["현대시", "수필"])
        self.assertEqual(q["skills"], ["표현상 특징"])
        self.assertIsNone(topics.korean("단어의 의미 파악", ("", [], {})))

    def test_delta_registry(self):
        base = held.base
        current = base.read(base.DATA / "m9/held.json")
        prior = {i["question_id"] for i in base.read(base.DATA / "m9/expanded.json")["items"]}
        questions = base.key_rows()[1]
        registry = {r["id"]: r for r in base.rows(base.CANDIDATES / "pdf_rolling_20261223/verified.csv")}
        ids = set()
        for row in current["items"]:
            key = row["question_id"]
            self.assertNotIn(key, prior)
            self.assertNotIn(key, ids)
            ids.add(key)
            self.assertEqual(questions[row["answer_key_version_id"]][row["number"] - 1]["question_id"], key)
            for role in ("paper", "solution"):
                source = registry[row[role + "_id"]]
                self.assertEqual(source["sha256"], row[role + "_sha256"])
                self.assertEqual(source["post"], row["exam_id"])
            self.assertTrue(row["verified"] and row["concepts"] and row["item_type"])
            self.assertFalse({"accepted_answers", "intent", "solution_text", "path"} & set(row))
            if row["subject"] == "영어":
                self.assertGreater(row["number"], 17)
        self.assertEqual(len(ids), 4062)
        self.assertEqual(len(Counter(r["subject"] for r in current["items"])), 23)
        self.assertLessEqual(set(current["enrichments"]), prior)
        for patch in current["enrichments"].values():
            self.assertLessEqual(set(patch), {"subunits", "fields", "subfields"})
