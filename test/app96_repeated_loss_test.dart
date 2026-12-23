import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/exams/repeated_loss.dart';
import 'package:legendstudy_app/features/exams/mock_comparison.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/wrong_notes/review_timeline.dart';

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/repeated_loss_v1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final exams = (fixture['exams'] as List).cast<Map<String, dynamic>>().map((
    x,
  ) {
    final r = MockResultRecord.fromJson(x['row'] as Map<String, dynamic>);
    final d = x['detail'] as Map<String, dynamic>;
    return (
      record: r,
      score: ScoreResult(
        r.rawScore,
        r.maxScore,
        (d['answers'] as List)
            .cast<Map<String, dynamic>>()
            .map(AnswerReview.fromJson)
            .toList(),
      ),
      version: d['scoring_version'] as String,
    );
  }).toList();
  test(
    'M6 shared first attempts only, denominator includes all awards and blank',
    () {
      final result = repeatedLoss(exams);
      expect([
        for (final b in result)
          [
            b.points,
            b.loss,
            b.total,
            b.percent,
            b.exams.length,
            b.count,
            b.missedCount,
          ],
      ], fixture['expected']);
      expect(result.first.period, '2026-03-01 ~ 2026-05-01');
      expect(result.first.exams.map((x) => x.record.id), ['id0', 'id1', 'id2']);
    },
  );
  test(
    'M6 omits duplicate first attempts, incompatible rules and one exam',
    () {
      expect(repeatedLoss([exams[0], exams[1], exams[0]]), isEmpty);
      expect(
        repeatedLoss([
          exams[0],
          (record: exams[1].record, score: exams[1].score, version: 'v4'),
        ]),
        isEmpty,
      );
      expect(repeatedLoss([exams[0], exams.last]), isEmpty);
    },
  );
  test('M7 M8 shared response and actual prior review', () {
    final before = exams.first, after = exams.last;
    expect(priorPaper(before.record, after.record), isTrue);
    expect(
      recovered(before.score, after.score)!.map((a) => a.number),
      fixture['recovered'],
    );
    final events = (fixture['events'] as List).cast<Map<String, dynamic>>();
    final steps = reviewSteps(
      before: before.record.submittedAt,
      after: after.record.submittedAt,
      original: before.score.answers,
      retry: after.score.answers,
      events: events.map(
        (e) => (
          number: e['question_number'] as int,
          revision: e['revision'] as int,
          state: e['state'] as String,
          time: DateTime.parse(e['recorded_at'] as String),
        ),
      ),
    );
    expect(steps.single.number, 3);
    expect(steps.single.status, '다시 틀린 문제');
  });
  testWidgets('M6 opens only first attempts then the selected source result', (
    tester,
  ) async {
    final fetched = <String>[];
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              RepeatedLossPanel(
                rows: exams.map((e) => e.record).toList(),
                open: (r) => opened = r.id,
                fetch: (r) async {
                  fetched.add(r.id);
                  final index = exams.indexWhere((e) => e.record == r);
                  final score = exams[index].score;
                  return ScoringAttempt(
                    id: r.id,
                    title: r.title,
                    result: score,
                    draft: AnswerDraft(
                      MockScoringAvailability.fromJson({
                        ...fixture['exams'][index]['row']
                            as Map<String, dynamic>,
                        'availability': 'scoring_available',
                        'grade_status': 'unavailable',
                        'verification_status': 'READY',
                        'scoring_version': 'mixed-v3-decimal',
                        'question_count': score.answers.length,
                        'answer_key_version': 1,
                      }),
                      [
                        for (final a in score.answers)
                          AnswerEntryQuestion(a.number, a.points),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('배점별 취약점 분석'));
    await tester.pumpAndSettle();
    expect(fetched, isEmpty);
    await tester.tap(find.textContaining('3개 시험'));
    await tester.pumpAndSettle();
    expect(fetched, ['id0', 'id1', 'id2']);
    await tester.tap(find.text('2.5점 문항 · 감점률 50.0%'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3개 시험 중 2개에서 감점'), findsOneWidget);
    final title = find.textContaining('고2 모의고사 a');
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await tester.tap(title);
    expect(opened, 'id0');
  });
}
