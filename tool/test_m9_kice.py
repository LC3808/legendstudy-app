"""KICE differential metadata and parser tests, offline and free of actual answer data."""

from collections import Counter
import unittest

from tool import m9_kice as k
from tool.m9_expand import DATA, read


class KiceTest(unittest.TestCase):
    def test_complete_numbered_table(self):
        qs = [
            dict(
                question_number=1,
                answer_type="multiple_choice",
                all_credit=False,
                accepted_answers=[1],
            ),
            dict(question_number=2, answer_type="numeric", all_credit=False, accepted_answers=[10]),
        ]
        for table in ("01. ① 02. 10", "01. ⓵\n02. \ue034\ue03d", "1. ➀ 2. 10"):
            self.assertTrue(k.table(table, qs))
        for table in (
            "1. ①",
            "1. ① 2. ①",
            "1. ① 2. 101",
            "1. ② 2. 10",
            "1. ① 3. 10",
            "1. ① 2. 10 1. ①",
            "1. ① 본문 2. 10",
        ):
            self.assertFalse(k.table(table, qs))
        qs[1]["all_credit"] = True
        self.assertFalse(k.table("1. ① 2. 10", qs))

    def test_elective_headings(self):
        pages = [
            "[선택: 기하]\n23. 출제의도 : 벡터를 활용할 수 있는가?",
            "[선택: 미적분]\n23. 출제의도 : 급수를 이해하는가?",
        ]
        result = k.explanations("수학", pages, {}, "미적분")
        self.assertEqual(result[23], (2, None, "급수를 이해하는가?"))
        self.assertFalse(k.explanations("수학", pages, {}, "확률과 통계"))
        self.assertFalse(k.explanations("수학", pages * 2, {}, "기하"))
        self.assertIsNone(k.math_label("포물선을 이해하는가?", "확률과 통계"))
        self.assertEqual(
            k.math_label("등비수열의 극한을 이용하는가?", "미적분")["units"], ["수열의 극한"]
        )
        self.assertEqual(
            k.math_label("사인법칙과 코사인법칙을 이용하는가?", None)["concepts"],
            ["사인법칙", "코사인법칙"],
        )

    def test_passage_not_individual_genre(self):
        body = "[1~3] 문학\n[1-3] 갈래 복합 - 가나, ‘새벽’ 지문해설 : 현대시와 수필이다. 1. 작품 간 비교 감상"
        result = k.korean("작품 간 비교 감상", 1, (1, 3, 1), ["가나, ‘새벽’"], body, "화법과 작문")
        self.assertEqual(result["genres"], ["복합 갈래"])
        self.assertEqual(result["passage_genres"], ["현대시", "수필"])
        self.assertEqual(result["works"], [dict(author="가나", title="새벽")])
        self.assertIsNone(k.korean("작품 간 비교 감상", 1, None, ["가나"], body, "화법과 작문"))
        self.assertIsNone(k.inquiry("물리학Ⅰ", "전자기파", ""))

    def test_overlay(self):
        data = read(DATA / "m9/kice.json")
        self.assertEqual(data["revision"], k.REV)
        keys, questions = k.key_rows()
        registry = {r["id"]: r for r in k.resources()}
        ids = set()
        common = set()
        counts = Counter()
        for row in data["items"]:
            key = row["answer_key_version_id"]
            meta = keys[key]
            n = row["number"]
            q = questions[key][n - 1]
            self.assertNotIn(row["question_id"], ids)
            ids.add(row["question_id"])
            self.assertEqual(row["question_id"], q["question_id"])
            self.assertEqual(row["answer_type"], q["answer_type"])
            self.assertEqual(row["points"], float(q["points"]))
            self.assertEqual(row["exam_subject_id"], meta["exam_subject_id"])
            self.assertEqual(row["exam_id"], meta["content_item_id"])
            self.assertEqual(row["variant"], meta["paper_variant"])
            self.assertEqual(row["subject"], meta["subject"])
            self.assertEqual(row["year"], int(meta["year"]))
            self.assertEqual(row["academic_year"], row["year"] + 1)
            self.assertEqual(row["month"], int(meta["exam"][4:6]))
            self.assertEqual(row["exam_type"], "csat" if row["month"] == 11 else "evaluation_mock")
            for prefix, kind in (("paper", "question"), ("solution", "answer_explanation")):
                res = registry[row[prefix + "_id"]]
                self.assertEqual(res["resource_type"], kind)
                self.assertEqual(res["post"], row["exam_id"])
                self.assertEqual(res["sha256"], row[prefix + "_sha256"])
                self.assertEqual(res["source_url"], row["source"])
                self.assertGreater(row[prefix + "_page"], 0)
                left, top, right, bottom = row[prefix + "_box"]
                self.assertTrue(0 <= left < right <= 1 and 0 <= top < bottom <= 1)
            if row["subject"] in k.COMMON and n <= k.COMMON[row["subject"]][0]:
                token = (row["exam_id"], row["subject"], n)
                self.assertNotIn(token, common)
                common.add(token)
            if row["subject"] == "영어":
                self.assertGreater(n, 17)
            self.assertTrue(
                row["verified"]
                and row["domain"]
                and row["unit"]
                and row["concepts"]
                and row["item_type"]
            )
            self.assertFalse(
                {"answer", "accepted_answers", "text", "path", "intent", "file_url"} & row.keys()
            )
            counts[row["subject"]] += 1
        self.assertEqual(set(counts), k.SUBJECTS)
        self.assertEqual(len(ids), 6222)
        self.assertEqual(counts["영어"], 474)


if __name__ == "__main__":
    unittest.main()
