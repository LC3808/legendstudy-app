import 'analysis_evidence.dart';
import '../study/domain/study_models.dart';
import '../study/trends/study_trends.dart';
import '../study/scoring/mock_result_history.dart';
import 'learning_insights.dart';

class LearningOverviewSummary {
  const LearningOverviewSummary({
    required this.asOfMs,
    required this.todayMs,
    required this.weekMs,
    required this.priorComparableMs,
    required this.streakDays,
    required this.streakCapped,
    required this.dailyGoalPercent,
    required this.weeklyGoalPercent,
    required this.gradeChanges,
    required this.mockChanges,
    required this.recommendations,
  });
  final int asOfMs;
  final int? todayMs, weekMs, priorComparableMs, streakDays;
  final bool streakCapped;
  final double? dailyGoalPercent, weeklyGoalPercent;
  final List<AcademicInsightChange> gradeChanges, mockChanges;
  final List<LearningRecommendation> recommendations;
  int? get weeklyChangeMs => weekMs != null && priorComparableMs != null
      ? weekMs! - priorComparableMs!
      : null;
  int get expiresAtMs => asOfMs + 300000;
  String get ruleVersion => 'personal_learning_v2';
}

class AcademicInsightChange {
  const AcademicInsightChange({
    required this.label,
    required this.current,
    required this.previous,
    required this.basis,
    required this.sourceIds,
    this.exam = false,
    this.period,
    this.revisions,
  });
  final String label, basis;
  final num current, previous;
  final List<String> sourceIds;
  final bool exam;
  final String? period;
  final List<String?>? revisions;
  num get change => current - previous;
  AnalysisEvidence get evidence => AnalysisEvidence(
    metric: exam ? 'M1' : 'G2',
    value: change,
    unit: '등급',
    period: period ?? '최근 두 기록',
    samples: sourceIds.length,
    state: AnalysisState.available,
    basis: basis,
    sources: sourceIds,
    revisions: revisions ?? List.filled(sourceIds.length, null),
    rule: exam ? 'personal_learning_v2' : 'weighted_rank_v1',
    action: exam ? '/lab/csat-mock' : '/lab/school-record',
    comparable: true,
  );
}

class LearningRecommendation {
  const LearningRecommendation(
    this.subject,
    this.scheme,
    this.average,
    this.recordedMs,
  );
  final String subject, scheme;
  final num average;
  final int? recordedMs;
  String get message => '$subject 학습 계획을 세워 보세요.';
}

/// Current goals are applied only to the current period. Missing records remain
/// null; logged intervals never stand for the learner's entire actual study time.
LearningOverviewSummary buildLearningOverview(
  List<StudyRecord> input,
  int nowMs, {
  Map<String, dynamic>? goal,
  List<Map<String, dynamic>> gradeMetrics = const [],
  List<MockResultRecord> mockResults = const [],
  bool mockHistoryComplete = true,
}) {
  final day = koreanDay(nowMs), todayStart = dayStartMs(koreanDay(nowMs));
  final weekStart = dayStartMs(monday(day)),
      previousStart = dayStartMs(monday(day).subtract(const Duration(days: 7)));
  final selected = selectLearningRecords(input, nowMs).records;
  int? total(int start, int end) {
    final has = selected.any(
      (r) => r.segments.any(
        (s) => r.startedMs + s.start < end && r.startedMs + s.end > start,
      ),
    );
    return has ? studyBuckets(selected, [(start, end)]).single : null;
  }

  final today = total(todayStart, nowMs), week = total(weekStart, nowMs);
  final prior = total(previousStart, previousStart + (nowMs - weekStart));
  var streak = 0;
  // Today can be in progress: a streak through yesterday remains visible.
  var cursor = today != null ? day : day.subtract(const Duration(days: 1));
  for (var i = 0; i < 30; i++) {
    final start = dayStartMs(cursor);
    if (total(start, (start + 86400000).clamp(0, nowMs)) == null) break;
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  double? percent(int? ms, String key) {
    final minutes = goal?[key];
    if (ms == null || minutes is! num || !minutes.isFinite || minutes <= 0) {
      return null;
    }
    return ms / (minutes * 60000) * 100;
  }

  final changes = <AcademicInsightChange>[];
  for (final row in gradeMetrics) {
    if (row['group'] != 'overall' ||
        !['rank5', 'rank9'].contains(row['scheme']) ||
        row['change'] is! num) {
      continue;
    }
    final latest = row['latest_term'], prior = row['prior_term'];
    if (latest is! Map ||
        prior is! Map ||
        latest['average'] is! num ||
        prior['average'] is! num ||
        latest['missing_count'] != 0 ||
        prior['missing_count'] != 0) {
      continue;
    }
    changes.add(
      AcademicInsightChange(
        label: '내신 ${row['scheme'] == 'rank5' ? '5' : '9'}등급제',
        current: latest['average'] as num,
        previous: prior['average'] as num,
        basis: '입력한 최근 두 학기 평균 차이',
        period:
            '${prior["academic_year"]}년 ${prior["semester"]}학기 → ${latest["academic_year"]}년 ${latest["semester"]}학기',
        sourceIds: [
          '${prior['academic_year']}:${prior['grade']}:${prior['semester']}',
          '${latest['academic_year']}:${latest['grade']}:${latest['semester']}',
        ],
      ),
    );
  }
  final subjects = studySubjectTotals(selected, weekStart, nowMs);
  final recommendations = <LearningRecommendation>[];
  for (final scheme in ['rank5', 'rank9']) {
    final eligible =
        gradeMetrics
            .where(
              (r) =>
                  r['scheme'] == scheme &&
                  r['group'] is String &&
                  (r['group'] as String).startsWith('subject:') &&
                  r['average'] is num &&
                  r['missing_count'] == 0 &&
                  (r['eligible_count'] as num? ?? 0) > 0,
            )
            .toList()
          ..sort(
            (a, b) => (b['average'] as num).compareTo(a['average'] as num),
          );
    if (eligible.isNotEmpty) {
      final r = eligible.first,
          subject = (eligible.first['group'] as String).substring(8);
      if (subject.isNotEmpty && subject != '미분류') {
        recommendations.add(
          LearningRecommendation(
            subject,
            scheme,
            r['average'] as num,
            subjects[subject],
          ),
        );
      }
    }
  }
  return LearningOverviewSummary(
    asOfMs: nowMs,
    todayMs: today,
    weekMs: week,
    priorComparableMs: prior,
    streakDays: streak == 0 ? null : streak,
    streakCapped: streak == 30,
    dailyGoalPercent: percent(today, 'daily_minutes'),
    weeklyGoalPercent: percent(week, 'weekly_minutes'),
    gradeChanges: List.unmodifiable(changes),
    mockChanges: List.unmodifiable(
      mockHistoryComplete
          ? mockLearningChanges(mockResults, nowMs)
          : <AcademicInsightChange>[],
    ),
    recommendations: List.unmodifiable(recommendations),
  );
}

/// Only first-attempt, exact grades backed by official source methods compare.
/// Estimated bands, self-entered actual grades and local free practice stay out.
List<AcademicInsightChange> mockLearningChanges(
  List<MockResultRecord> input,
  int nowMs,
) {
  final groups = <String, List<MockResultRecord>>{};
  for (final r in input) {
    final date = DateTime.tryParse(r.examDate ?? '');
    if (r.submittedAt.millisecondsSinceEpoch > nowMs ||
        date == null ||
        date.millisecondsSinceEpoch > nowMs ||
        r.gradeKind != 'confirmed' ||
        r.best == null ||
        r.best != r.worst ||
        r.attemptNumber != 1 ||
        r.subjectId == null ||
        r.gradeLevel == null ||
        r.academicYear == null ||
        r.gradeCount != 9 ||
        !['official_absolute', 'official_raw'].contains(r.basis['method'])) {
      continue;
    }
    final key =
        '${r.subjectId}/${r.academicYear}/${r.gradeLevel}/${r.basis['method']}/${r.gradeCount}/${r.variant}';
    (groups[key] ??= []).add(r);
  }
  final changes = <AcademicInsightChange>[];
  for (final group in groups.values) {
    group.sort((a, b) => b.examDate!.compareTo(a.examDate!));
    final exams = <String, MockResultRecord>{};
    final conflicting = <String>{};
    for (final row in group) {
      final old = exams[row.examId];
      if (old != null && old.best != row.best) conflicting.add(row.examId);
      exams.putIfAbsent(row.examId, () => row);
    }
    final rows = exams.values
        .where((r) => !conflicting.contains(r.examId))
        .toList();
    if (rows.length < 2 || rows[0].examDate == rows[1].examDate) continue;
    changes.add(
      AcademicInsightChange(
        label: '모의고사 ${rows[0].subject ?? '과목'}',
        current: rows[0].best!,
        previous: rows[1].best!,
        basis: '${rows[0].subject ?? '모의고사'} · 공식 기준 첫 채점',
        exam: true,
        period: '${rows[1].examDate} → ${rows[0].examDate}',
        revisions: [rows[1].revision, rows[0].revision],
        sourceIds: [rows[1].id, rows[0].id],
      ),
    );
  }
  return changes;
}
