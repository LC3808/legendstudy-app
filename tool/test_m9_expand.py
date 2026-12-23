"""Differential checks on M9 metadata. Does not open original PDFs or touch a live account."""

from collections import Counter
import unittest

from tool import m9_expand as m


class ExpansionTest(unittest.TestCase):
    def test_printed_table_must_match_typed_key(self):
        questions = [
            dict(
                question_number=1, answer_type="multiple_choice", accepted_answers=[2], all_credit=False
            ),
            dict(question_number=2, answer_type="numeric", accepted_answers=[10], all_credit=False),
        ]
        for valid in ["1 ② 2 10", "1 ② 2 \ue034\ue03d"]:
            self.assertEqual(m.answer_set(valid, questions), {1, 2})
        for bad in ["1 ② 2 ①", "1 ③ 2 10", "1 ② 2 11", "1 ②", "1 ② 2 1010"]:
            self.assertFalse(m.answer_set(bad, questions))
        questions[0]["all_credit"] = True
        self.assertFalse(m.answer_set("1 ② 2 10", questions))

    def test_range_and_evaluation_target(self):
        self.assertIsNone(m.classify("국어", "세부 내용 파악하기"))
        self.assertIsNone(m.classify("국어", "표현상의 특징 이해하기", "현대시 / 수필"))
        self.assertEqual(m.classify("국어", "사례 적용하기", "과학·기술")["fields"], ["과학·기술"])
        self.assertEqual(
            m.classify("국어", "서술상의 특징 파악하기", "현대 소설")["genres"], ["현대소설"]
        )
        self.assertIsNone(m.association([[1, 3, 1], [2, 4, 2]], 2, "국어", []))
        self.assertIsNone(m.association([[1, 3, 1]], 1, "영어", ["[1~3] 빈칸에 맞는 말을 고르시오."]))
        self.assertEqual(
            m.association([[1, 3, 1]], 1, "영어", ["[1~3] 다음 글을 읽고 물음에 답하시오."]), (1, 3, 1)
        )

    def test_work_reference_requires_both_documents(self):
        summary = "[1~2] 문학(현대 시) <출전> 가나, ｢하늘｣ / 다라, ｢바다｣"
        self.assertEqual(
            m.passage_evidence(summary, ["- 가나, ｢하늘｣"], (1, 2, 1)),
            ("현대 시", [dict(author="가나", title="하늘")]),
        )

    def test_concept_and_skill_boundaries(self):
        self.assertNotEqual(
            m.classify("국어", "중세 국어의 높임법 이해하기")["unit"],
            m.classify("국어", "높임 표현 이해하기")["unit"],
        )
        self.assertIsNone(m.classify("영어", "글의 제목 파악하기, 문맥상 어휘 파악하기"))
        self.assertEqual(m.classify("영어", "빈칸 추론하기")["skills"], ["논리적 추론"])
        self.assertEqual(
            m.classify("물리학Ⅰ", "운동량과 충격량 이해하기")["concepts"], ["운동량", "충격량"]
        )
        self.assertEqual(m.classify("한국사", "대동법 이해하기")["periods"], ["조선"])
        self.assertIsNone(m.classify("한국사", "조선과 고려의 제도를"))
        self.assertIsNone(m.classify("수학", "문제 해결하기"))

    def test_registry_expansion(self):
        keys, rows = m.key_rows()
        data = m.read(m.DATA / "m9/expanded.json")
        self.assertEqual(data["revision"], m.REV)
        known = {r["id"]: r for r in m.rows(m.CANDIDATES / "pdf_rolling_20261223/verified.csv")}
        ids = set()
        counts = Counter()
        for tag in data["items"]:
            self.assertNotIn(tag["question_id"], ids)
            ids.add(tag["question_id"])
            key = tag["answer_key_version_id"]
            row = rows[key][tag["number"] - 1]
            self.assertEqual(tag["question_id"], row["question_id"])
            self.assertEqual(tag["points"], float(row["points"]))
            self.assertEqual(tag["answer_type"], row["answer_type"])
            self.assertEqual(tag["subject"], keys[key]["subject"])
            self.assertTrue(tag["verified"] and (tag["concepts"] or tag.get("subunits")))
            if not tag["concepts"]:
                self.assertEqual(tag["subunits"], ["통사론"])
            self.assertTrue(
                set(tag).isdisjoint(
                    {"accepted_answers", "answer", "correct_answer", "file_url", "intent"}
                )
            )
            self.assertFalse(tag["grade"] == 1 and tag["month"] == 3)
            self.assertFalse(tag["subject"] == "영어" and tag["number"] <= 17)
            self.assertEqual(tag["curriculum"], "2022" if tag["year"] - tag["grade"] >= 2024 else "2015")
            for kind, expected in [("paper", "question"), ("solution", "answer_explanation")]:
                resource = known[tag[kind + "_id"]]
                self.assertEqual(resource["resource_type"], expected)
                self.assertEqual(resource["sha256"], tag[kind + "_sha256"])
                self.assertTrue(m.match_resource(keys[key], resource))
                if kind + "_box" in tag:
                    left, top, right, bottom = tag[kind + "_box"]
                    self.assertTrue(
                        0 <= left < right <= 1 and 0 <= top < bottom <= 1 and tag[kind + "_page"] > 0
                    )
            if tag.get("passage_group"):
                self.assertLessEqual(tag["passage_page"], tag.get("paper_page", 100))
            counts[tag["answer_type"]] += 1
        self.assertGreater(counts["numeric"], 0)
        self.assertGreater(counts["multiple_choice"], 96)
        self.assertTrue(
            ids.issuperset(i["question_id"] for i in m.read(m.DATA / "m9/verified.json")["items"])
        )


if __name__ == "__main__":
    unittest.main()
