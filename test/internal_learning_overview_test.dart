import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insight_summary.dart';
import 'package:legendstudy_app/features/internal_grades/learning_peer_repository.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';

final now = DateTime.utc(2026, 12, 12, 3).millisecondsSinceEpoch;
int at(int day, int hour) =>
    DateTime.utc(2026, 12, day, hour - 9).millisecondsSinceEpoch;
StudyRecord record(String id, int start, int minutes) => StudyRecord(
  id: id,
  startedMs: start,
  endedMs: start + minutes * 60000,
  segments: [ActiveSegment(0, minutes * 60000)],
  subject: '수학',
);
MockResultRecord mock(
  String id,
  String date,
  int grade, {
  String method = 'official_absolute',
  String kind = 'confirmed',
  int attempt = 1,
  String? exam,
}) => MockResultRecord.fromJson({
  'attempt_id': id,
  'exam_id': exam ?? id,
  'exam_title': '합성 시험',
  'subject_label': '수학',
  'subject_id': 'math',
  'exam_subject_id': 'subject-$id',
  'answer_key_version_id': 'key-$id',
  'paper_variant': 'common',
  'year': 2026,
  'academic_year': 2026,
  'grade_level': 2,
  'exam_date': date,
  'raw_score': 80,
  'max_score': 100,
  'grade_best': grade,
  'grade_worst': grade,
  'grade_kind': kind,
  'grade_basis': {'method': method, 'grade_count': 9},
  'submitted_at': '${date}T12:00:00Z',
  'attempt_number': attempt,
});
void main() {
  test('mock evidence distinguishes subject from the actual period', () {
    final changes = mockLearningChanges([
      mock('a', '2026-10-02', 3),
      mock('b', '2026-11-02', 2),
    ], now);
    expect(changes.single.evidence.period, '2026-10-02 → 2026-11-02');
    expect(changes.single.evidence.basis, contains('수학'));
  });
  test(
    'today and current week use interval union and equal elapsed prior week',
    () {
      final result = buildLearningOverview(
        [
          record('today', at(12, 9), 60),
          record('overlap', at(12, 9) + 30 * 60000, 60),
          record('monday', at(7, 9), 60),
          record('priorMon', at(0, 9), 120),
          record('priorSat', at(5, 10), 60),
          record('laterPriorSat', at(5, 13), 180),
        ],
        now,
        goal: {'daily_minutes': 60, 'weekly_minutes': 300},
      );
      expect(result.todayMs, 90 * 60000);
      expect(result.weekMs, 150 * 60000);
      expect(result.priorComparableMs, 180 * 60000);
      expect(result.weeklyChangeMs, -30 * 60000);
      expect(result.dailyGoalPercent, 150);
      expect(result.weeklyGoalPercent, 50);
    },
  );
  test('no records is not zero study or a fabricated goal achievement', () {
    final result = buildLearningOverview(
      [],
      now,
      goal: {'daily_minutes': 60, 'weekly_minutes': 300},
    );
    expect(result.todayMs, isNull);
    expect(result.weekMs, isNull);
    expect(result.weeklyChangeMs, isNull);
    expect(result.streakDays, isNull);
    expect(result.dailyGoalPercent, isNull);
    expect(result.recommendations, isEmpty);
  });
  test('today unfinished does not break a streak through yesterday', () {
    final result = buildLearningOverview([
      record('thu', at(10, 9), 30),
      record('fri', at(11, 9), 30),
    ], now);
    expect(result.todayMs, isNull);
    expect(result.streakDays, 2);
  });
  test(
    'future and conflicting duplicate sessions do not enter comparisons',
    () {
      final result = buildLearningOverview([
        record('dup', at(12, 9), 30),
        record('dup', at(12, 10), 30),
        record('future', at(13, 9), 60),
      ], now);
      expect(result.todayMs, isNull);
      expect(result.weekMs, isNull);
    },
  );
  test('grade change uses supplied server term means and recommendations stay by scale', () {
    final result = buildLearningOverview(
      [],
      now,
      gradeMetrics: [
        {
          'group': 'overall',
          'scheme': 'rank5',
          'change': -1,
          'latest_term': {
            'average': 2,
            'missing_count': 0,
            'academic_year': 2026,
            'grade': 2,
            'semester': 2,
          },
          'prior_term': {
            'average': 3,
            'missing_count': 0,
            'academic_year': 2026,
            'grade': 2,
            'semester': 1,
          },
        },
        {
          'group': 'subject:수학',
          'scheme': 'rank5',
          'average': 4,
          'missing_count': 0,
          'eligible_count': 2,
        },
        {
          'group': 'subject:영어',
          'scheme': 'rank9',
          'average': 7,
          'missing_count': 0,
          'eligible_count': 2,
        },
        {
          'group': 'subject:미분류',
          'scheme': 'rank5',
          'average': 2,
          'missing_count': 0,
          'eligible_count': 1,
        },
      ],
    );
    expect(result.gradeChanges.single.change, -1);
    final evidence = result.gradeChanges.single.evidence;
    expect(evidence.metric, 'G2');
    expect(evidence.samples, 2);
    expect(evidence.value, -1);
    expect(evidence.rule, 'weighted_rank_v1');
    expect(evidence.revisions, [null, null]);
    expect(result.recommendations.length, 2);
    expect(result.recommendations.first.recordedMs, isNull);
  });
  test('official comparable first mock attempts only; estimate and retake excluded', () {
    final result = mockLearningChanges([
      mock('old', '2026-09-01', 4),
      mock('new', '2026-11-01', 2),
      mock(
        'estimate',
        '2026-12-01',
        1,
        method: 'internal_estimate',
        kind: 'estimated',
      ),
      mock('retake', '2026-12-02', 1, attempt: 2),
    ], now);
    expect(result.single.change, -2);
    expect(result.single.sourceIds, ['old', 'new']);
  });
  test('different mock basis/grade level and incomplete history do not claim growth', () {
    expect(
      mockLearningChanges([
        mock('old', '2026-09-01', 4),
        mock('other', '2026-11-01', 2, method: 'official_raw'),
      ], now),
      isEmpty,
    );
    expect(
      buildLearningOverview(
        [],
        now,
        mockHistoryComplete: false,
        mockResults: [
          mock('old', '2026-09-01', 4),
          mock('new', '2026-11-01', 2),
        ],
      ).mockChanges,
      isEmpty,
    );
  });
  test(
    'conflicting duplicate exam result and same-day exams suppress comparison',
    () {
      expect(
        mockLearningChanges([
          mock('old', '2026-09-01', 4),
          mock('a', '2026-11-01', 2, exam: 'same'),
          mock('b', '2026-11-01', 3, exam: 'same'),
        ], now),
        isEmpty,
      );
      expect(
        mockLearningChanges([
          mock('a', '2026-11-01', 4),
          mock('b', '2026-11-01', 2),
        ], now),
        isEmpty,
      );
    },
  );
  test('suppressed peer contract cannot carry hidden numerical values', () {
    final value = <String, dynamic>{
      'status': 'suppressed',
      'period_start': '2026-10-12',
      'period_end': '2026-11-09',
      'sample_count_bucket': null,
      'mean_weekly_minutes': null,
      'median_weekly_minutes': null,
      'cohort': null,
      'rule_version': 'fixed_peer_v1',
    };
    expect(PeerStudySummary.fromJson(value).meanWeeklyMinutes, isNull);
    expect(
      () => PeerStudySummary.fromJson({...value, 'mean_weekly_minutes': 60}),
      throwsFormatException,
    );
    expect(
      () => PeerStudySummary.fromJson({
        ...value,
        'status': 'ready',
        'sample_count_bucket': 10,
        'mean_weekly_minutes': 60,
        'median_weekly_minutes': 60,
        'cohort': <String, dynamic>{},
      }),
      throwsFormatException,
    );
  });
}
