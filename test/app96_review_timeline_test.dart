import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/wrong_notes/review_timeline.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';

void main() {
  final before = DateTime.utc(2026, 12, 10, 14);
  final after = DateTime.utc(2026, 12, 10, 17);
  final review = before.add(const Duration(hours: 1));
  final old = [for (int i = 1; i <= 6; i++) AnswerReview(i, 2, 1, 3)];
  final retry = [
    for (int i = 1; i <= 6; i++)
      AnswerReview(
        i,
        i == 2
            ? 1
            : i == 3
            ? null
            : 2,
        1,
        3,
      ),
  ];
  ReviewEvent event(
    int n,
    DateTime at, {
    int revision = 1,
    String state = 'reviewed',
  }) => (number: n, time: at, revision: revision, state: state);
  final steps = reviewSteps(
    before: before,
    after: after,
    original: old,
    retry: retry,
    events: [
      event(1, review),
      event(2, review),
      event(3, review),
      event(4, after),
      event(5, before),
      event(6, review, revision: 2, state: 'to_review'),
      event(6, review),
    ],
  );
  test(
    'only strict review window, latest revision, no blank counted as wrong',
    () {
      expect(
        {for (final s in steps) s.number: s.status},
        {1: '다시 틀린 문제', 2: '다시 맞힌 문제', 3: '미응답'},
      );
    },
  );
  testWidgets(
    'explicit review lookup, KST rollover, failure and empty distinct',
    (t) async {
      int calls = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewTimeline(
              before: before,
              after: after,
              load: () async {
                calls++;
                if (calls == 2) throw StateError('offline');
                return calls == 1 ? steps : [];
              },
            ),
          ),
        ),
      );
      expect(calls, 0);
      await t.tap(find.text('복습 후 다시 틀린 문제 보기'));
      await t.pumpAndSettle();
      expect(find.text('복습 3문항 중 다시 틀린 문제 1개 · 미응답 1개'), findsOneWidget);
      expect(find.text('다시 풀기 · 2026-12-11 02:00:00 KST'), findsOneWidget);
      await t.tap(find.text('복습 이력 새로고침'));
      await t.pumpAndSettle();
      expect(find.text('복습 이력을 불러오지 못했어요.'), findsOneWidget);
      await t.tap(find.text('복습 이력 새로고침'));
      await t.pumpAndSettle();
      expect(find.text('두 응시 사이 복습 완료가 확인된 활성 오답이 없어요.'), findsOneWidget);
    },
  );
}
