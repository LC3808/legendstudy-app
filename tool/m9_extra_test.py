"""Regression checks for the new bounded vocabulary without any source PDFs."""

import unittest

from . import m9_extra as delta, m9_extra_topics as topics


class ExtraTopicsTest(unittest.TestCase):
    def test_scope(self):
        self.assertIsNone(topics.korean("세부 내용 파악", ("", [], {})))
        self.assertIsNone(topics.korean("자료 활용 방안 파악하기", ("", [], {})))
        for prompt, domain in [("학생의 발표", "화법"), ("작문 상황과 초고", "작문")]:
            context = topics.passage(
                (1, 2, 1), [f"[1~2] 다음은 {prompt}이다. 물음에 답하시오. 1. 자료"], ""
            )
            self.assertEqual(topics.korean("자료 활용 방안 파악하기", context)["domain"], domain)

    def test_shared_passage(self):
        self.assertEqual(
            delta.kice_context((3, 5, 1), "[3~5] 문학\n[3~5] 고전 산문 – 제목 지문해설 판소리")[1],
            [],
        )
        self.assertEqual(
            delta.kice_context((3, 5, 1), "[3~5] 문학\n[3~5] 고전 산문 – 제목 지문해설 고전 소설")[
                1
            ],
            ["고전소설"],
        )
        self.assertEqual(
            topics.passage(
                (1, 2, 1), ["[1~2] 다음 글을 읽고 물음에 답하시오. 1. 가격 수요 가격 수요"], ""
            )[1],
            [],
        )

    def test_terms(self):
        self.assertEqual(
            topics.math("행렬의 곱셈을 이용하여 미지수를 구한다.")["concepts"], ["행렬의 곱셈"]
        )
        self.assertIsNone(topics.math("조건을 만족시키는 함수의 개수를 구한다.", "기하", True))
        self.assertEqual(
            topics.inquiry("윤리와사상", "스피노자와 흄의 사상적 입장을 비 교한다.")["unit"],
            "서양 사상",
        )
        self.assertIsNone(topics.inquiry("한국사", "신라의 특징을 이해한다."))
