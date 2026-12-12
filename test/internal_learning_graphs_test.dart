import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/learning_chart_data.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';

final graphNow = DateTime.utc(2026, 12, 12, 3).millisecondsSinceEpoch;
StudyRecord graphStudy(
  String id,
  int day,
  int minutes, {
  String? subject = '수학',
  int offsetMinutes = 0,
}) {
  final begin =
      DateTime.utc(2026, 12, day).millisecondsSinceEpoch +
      offsetMinutes * 60000;
  return StudyRecord(
    id: id,
    startedMs: begin,
    endedMs: begin + minutes * 60000,
    segments: [ActiveSegment(0, minutes * 60000)],
    subject: subject,
  );
}

MockResultRecord graphMock(
  String id,
  String date,
  int grade, {
  String subject = 'math',
  String method = 'official_raw',
  int schoolGrade = 2,
  int attempt = 1,
  String kind = 'confirmed',
  String variant = 'common',
  String? exam,
  int scale = 9,
  int? academicYear = 2026,
}) => MockResultRecord.fromJson({
  'attempt_id': id,
  'exam_id': exam ?? id,
  'exam_title': '합성 시험',
  'subject_label': subject == 'math' ? '수학' : '영어',
  'subject_id': subject,
  'exam_subject_id': 'subject-$id',
  'answer_key_version_id': 'key-$id',
  'paper_variant': variant,
  'year': 2026,
  'academic_year': academicYear,
  'grade_level': schoolGrade,
  'exam_date': date,
  'raw_score': 80,
  'max_score': 100,
  'grade_best': grade,
  'grade_worst': grade,
  'grade_kind': kind,
  'grade_basis': {'method': method, 'grade_count': scale},
  'submitted_at': '${date}T12:00:00Z',
  'attempt_number': attempt,
});
WrongNote graphNote(
  String id,
  int number, {
  int revision = 1,
  bool reviewed = false,
  bool hidden = false,
}) => WrongNote.fromJson({
  'key_id': id,
  'number': number,
  'exam_subject_id': 's',
  'exam_title': '합성 시험',
  'subject': '수학',
  'answered_wrong_count': 1,
  'unanswered_count': 0,
  'review_state': reviewed ? 'reviewed' : 'to_review',
  'review_revision': revision,
  'hidden': hidden,
});
void main() {
  test('four real KST weeks preserve missing buckets and union overlap', () {
    final rows = [
      graphStudy('a', 7, 60),
      graphStudy('b', 7, 60, offsetMinutes: 30),
      graphStudy('old', -4, 120),
    ];
    final buckets = learningWeeklyBuckets(rows, graphNow);
    expect(buckets.map((b) => b.milliseconds), [
      null,
      120 * 60000,
      null,
      90 * 60000,
    ]);
    expect(buckets.last.endMs, graphNow);
    expect(
      buckets.first.startMs,
      DateTime.utc(2026, 11, 15, 15).millisecondsSinceEpoch,
    );
  });
  test(
    'donut is exact interval union with ambiguous subjects kept explicit',
    () {
      final a = graphStudy('a', 12, 60);
      final totals = learningSubjectShares([
        a,
        a,
        graphStudy('b', 12, 60, subject: '국어', offsetMinutes: 30),
      ], graphNow);
      expect(totals, {'수학': 30 * 60000, '과목 겹침': 30 * 60000, '국어': 30 * 60000});
      expect(totals.values.fold<int>(0, (a, b) => a + b), 90 * 60000);
      expect(learningSubjectShares([], graphNow), isEmpty);
    },
  );
  test('mock chart inserts empty months and never turns missing into zero', () {
    final s = learningMockSeries([
      graphMock('a', '2026-08-12', 5),
      graphMock('b', '2026-10-12', 3),
    ], graphNow).single;
    expect(s.points.map((p) => p.value), [null, 5, null, 3, null, null]);
    expect(s.points.map((p) => p.order), [0, 1, 2, 3, 4, 5]);
    expect(s.sourceIds, ['a', 'b']);
  });
  test(
    'official basis subject school grade paper and nine scale never mix',
    () {
      final s = learningMockSeries([
        graphMock('a', '2026-11-12', 5),
        graphMock('b', '2026-10-12', 3, method: 'official_absolute'),
        graphMock('c', '2026-11-12', 4, schoolGrade: 3),
        graphMock('d', '2026-11-12', 2, subject: 'english'),
        graphMock('e', '2026-11-12', 3, variant: 'odd'),
        graphMock('f', '2026-11-12', 3, scale: 5),
        graphMock('g', '2026-11-12', 3, attempt: 2),
        graphMock('h', '2026-11-12', 3, method: 'internal_estimate'),
      ], graphNow);
      expect(s.length, 5);
      expect(s.expand((s) => s.sourceIds).toSet(), {'a', 'b', 'c', 'd', 'e'});
    },
  );
  test(
    'unsupported or ambiguous facts break graph rather than silently bridge',
    () {
      final s = learningMockSeries([
        graphMock('a', '2026-08-12', 5),
        graphMock('b', '2026-09-12', 4, kind: 'estimated'),
        graphMock('c', '2026-10-12', 3, exam: 'c'),
        graphMock('c2', '2026-10-12', 2, exam: 'c'),
        graphMock('d', '2026-11-12', 3),
        graphMock('e', '2026-11-12', 3),
        graphMock('f', '2026-12-01', 2),
      ], graphNow).single;
      expect(s.recordedCount, 2);
      expect(s.points.where((p) => p.label == '9/12').single.value, isNull);
      expect(s.points.where((p) => p.label == '10/12').single.value, isNull);
      expect(
        s.points.where((p) => p.label == '11/12').every((p) => p.value == null),
        isTrue,
      );
    },
  );
  test(
    'partial mock history future records and prior window do not invent trends',
    () {
      final rows = [
        graphMock('a', '2026-12-13', 3),
        graphMock('b', '2026-06-01', 4),
      ];
      expect(learningMockSeries(rows, graphNow), isEmpty);
      expect(
        learningMockSeries(
          [graphMock('c', '2026-11-12', 3)],
          graphNow,
          historyComplete: false,
        ),
        isEmpty,
      );
    },
  );
  test(
    'review state reuses latest revision without counting repeated questions',
    () {
      final r = learningReviewSummary([
        graphNote('k', 1),
        graphNote('k', 1, revision: 2, reviewed: true),
        graphNote('k', 2),
        graphNote('k', 3, hidden: true),
      ], complete: true);
      expect((r.total, r.reviewed, r.pending), (2, 1, 1));
      expect(learningReviewSummary([], complete: true).pending, 0);
      expect(learningReviewSummary([], complete: false).pending, isNull);
    },
  );
  test('conflicting exam dates leave gaps at both observations', () {
    final s = learningMockSeries([
      graphMock('a', '2026-08-12', 5, exam: 'same'),
      graphMock('b', '2026-10-12', 3, exam: 'same'),
      graphMock('c', '2026-09-12', 4),
    ], graphNow).single;
    expect(s.points.where((p) => p.label == '8/12').single.value, isNull);
    expect(s.points.where((p) => p.label == '10/12').single.value, isNull);
    expect(s.sourceIds.toSet(), {'a', 'b', 'c'});
  });
  test('newer hidden revision cannot resurrect an older visible review', () {
    final r = learningReviewSummary([
      graphNote('k', 1),
      graphNote('k', 1, revision: 2, hidden: true),
    ], complete: true);
    expect(r.total, 0);
  });
  test(
    'academic year is part of mock context and missing context is excluded',
    () {
      final s = learningMockSeries([
        graphMock('a', '2026-11-12', 3),
        graphMock('b', '2026-10-12', 4, academicYear: 2025),
        graphMock('c', '2026-09-12', 4, academicYear: null),
      ], graphNow);
      expect(s.length, 2);
      expect(s.expand((s) => s.sourceIds), isNot(contains('c')));
    },
  );
  test('same-revision conflicting review states suppress exact counts', () {
    expect(
      learningReviewSummary([
        graphNote('k', 1),
        graphNote('k', 1, reviewed: true),
      ], complete: true).complete,
      isFalse,
    );
  });
}
