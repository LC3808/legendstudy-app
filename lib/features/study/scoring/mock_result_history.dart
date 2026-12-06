import 'scoring_models.dart';

/// Server-owned projection. Never confused with a self-entered official result.
class MockResultRecord {
  MockResultRecord.fromJson(Map<String, dynamic> j)
    : id = j['attempt_id'] as String,
      examId = j['exam_id'] as String,
      title = j['exam_title'] as String,
      subject = j['subject_label'] as String?,
      subjectId = j['subject_id'] as String?,
      examSubjectId = j['exam_subject_id'] as String,
      keyId = j['answer_key_version_id'] as String,
      variant = j['paper_variant'] as String,
      year = j['year'] as int?,
      academicYear = j['academic_year'] as int?,
      gradeLevel = j['grade_level'] as int?,
      examDate = j['exam_date'] as String?,
      rawScore = exactScore(j['raw_score'] as num),
      maxScore = exactScore(j['max_score'] as num),
      best = j['grade_best'] as int?,
      worst = j['grade_worst'] as int?,
      actualGrade = j['actual_grade'] as int?,
      gradeKind = j['grade_kind'] as String,
      basis = Map<String, dynamic>.from(j['grade_basis'] as Map? ?? {}),
      gradeCount = (j['grade_basis'] as Map?)?['grade_count'] as int? ?? 9,
      revision = j['cutoff_revision']?.toString(),
      submittedAt = DateTime.parse(j['submitted_at'] as String).toUtc(),
      attemptNumber = j['attempt_number'] as int {
    scoringCheck(
      id.isNotEmpty &&
          examId.isNotEmpty &&
          title.isNotEmpty &&
          maxScore > 0 &&
          rawScore >= 0 &&
          rawScore <= maxScore &&
          attemptNumber > 0,
    );
    scoringCheck(['confirmed', 'estimated', 'unavailable'].contains(gradeKind));
    scoringCheck(gradeCount >= 2 && gradeCount <= 9);
    scoringCheck(
      gradeKind == 'unavailable'
          ? best == null && worst == null
          : best != null &&
                worst != null &&
                best! >= 1 &&
                worst! <= gradeCount &&
                best! <= worst!,
    );
    final references = basis['references'];
    if (references != null) {
      scoringCheck(references is List && references.length == gradeCount - 1);
      for (var i = 0; i < gradeCount - 1; i++) {
        final row = (references as List)[i];
        scoringCheck(
          row is Map &&
              row['grade'] == i + 1 &&
              row['minimum'] is num &&
              row['maximum'] is num,
        );
        final checked = row as Map;
        final lower = exactScore(checked['minimum'] as num),
            upper = exactScore(checked['maximum'] as num);
        scoringCheck(lower >= 0 && lower <= upper && upper <= maxScore);
      }
    }
    final thresholds = basis['minimum_scores'];
    if (thresholds != null) {
      scoringCheck(
        thresholds is List &&
            thresholds.length == gradeCount &&
            thresholds.every(
              (v) => v is num && scoreUnits(v) >= 0 && v <= maxScore,
            ),
      );
    }
    final lower = basis['lower_bounds'], upper = basis['upper_bounds'];
    if (lower != null || upper != null) {
      scoringCheck(
        lower is List &&
            upper is List &&
            lower.length == gradeCount - 1 &&
            upper.length == gradeCount - 1,
      );
      for (var i = 0; i < gradeCount - 1; i++) {
        scoringCheck(lower[i] is num && upper[i] is num);
        final lo = scoreUnits(lower[i] as num),
            hi = scoreUnits(upper[i] as num);
        scoringCheck(lo >= 0 && lo <= hi && hi <= scoreUnits(maxScore));
        if (i > 0) {
          scoringCheck(
            lo <= scoreUnits(lower[i - 1] as num) &&
                hi <= scoreUnits(upper[i - 1] as num),
          );
        }
      }
    }
    scoringCheck(
      actualGrade == null || (actualGrade! >= 1 && actualGrade! <= 9),
    );
  }
  final String id, examId, title, examSubjectId, keyId, variant, gradeKind;
  final String? subject, subjectId, examDate, revision;
  final int? year, academicYear, gradeLevel, best, worst, actualGrade;
  final num rawScore, maxScore;
  final int attemptNumber, gradeCount;
  final Map<String, dynamic> basis;
  final DateTime submittedAt;
  String get cutoffDescription {
    final references = basis['references'];
    final thresholds = basis['minimum_scores'];
    final lower = basis['lower_bounds'], upper = basis['upper_bounds'];
    final bands = lower is List && upper is List
        ? List.generate(lower.length, (i) => [lower[i], upper[i]])
        : basis['bands'];
    final source = basis['source'];
    final urls = <String>{
      if (basis['source_url'] is String) basis['source_url'] as String,
      if (basis['urls'] is List) ...List<String>.from(basis['urls'] as List),
      if (source is Map && source['url'] is String) source['url'] as String,
      if (references is List)
        for (final row in references.cast<Map<dynamic, dynamic>>())
          if (row['source_url'] is String) row['source_url'] as String,
    };
    return [
      if (basis['source_name'] != null) basis['source_name'].toString(),
      if (source is Map && source['name'] is String) source['name'] as String,
      if (basis['method'] == 'internal_estimate')
        '과거 동일 유형 시험 자료로 산출한 추정입니다. 실제 성적표 등급과 다를 수 있어요.',
      if (basis['method'] == 'external_estimate') '외부 입시기관 예상 등급컷 기준입니다.',
      if (basis['method'] == 'official_absolute') '이 시험의 공식 절대평가 기준입니다.',
      if (basis['method'] == 'official_raw') '이 시험의 공식 원점수 등급컷 기준입니다.',
      if (references is List) ...{
        for (final row in references.cast<Map<dynamic, dynamic>>())
          if (row['source_name'] is String) row['source_name'] as String,
      },
      if (references is List)
        for (final row in references.cast<Map<dynamic, dynamic>>())
          "${row['grade']}등급: ${row['minimum'] == row['maximum'] ? row['minimum'] : "${row['minimum']}~${row['maximum']}"}점",
      if (thresholds is List)
        for (var i = 0; i < thresholds.length && i < gradeCount - 1; i++)
          '${i + 1}등급: ${thresholds[i]}점',
      if (bands is List && references == null && thresholds == null)
        for (var i = 0; i < bands.length; i++)
          '${i + 1}등급: ${bands[i][0] == bands[i][1] ? bands[i][0] : "${bands[i][0]}~${bands[i][1]}"}점',
      ...urls,
    ].join('\n');
  }

  String get variantLabel => switch (variant) {
    'common' || '공통' => '',
    'odd' => '홀수형',
    'even' => '짝수형',
    _ => variant,
  };
  String get gradeLabel => actualGrade != null
      ? '실제 $actualGrade등급'
      : gradeKind == 'unavailable'
      ? '등급 산출 준비 중'
      : '${gradeKind == 'confirmed'
            ? ''
            : basis['method'] == 'internal_estimate'
            ? '추정 '
            : '예상 '}${best == worst ? '$best' : '$best~$worst'}등급';
  String get examContext => [
    examDate ?? '시행일 미확인',
    if (gradeLevel != null) '고$gradeLevel',
    if (academicYear != null && academicYear != year) '$academicYear학년도',
  ].join(' · ');
}

class MockResultQuery {
  const MockResultQuery({
    this.year,
    this.gradeLevel,
    this.subjectId,
    this.beforeAt,
    this.beforeId,
    this.attemptId,
  });
  final int? year, gradeLevel;
  final String? subjectId, beforeId, attemptId;
  final DateTime? beforeAt;
  Map<String, dynamic> payload({int limit = 21}) => {
    'p_limit': limit,
    'p_year': year,
    'p_grade_level': gradeLevel,
    'p_subject_id': subjectId,
    'p_before_at': beforeAt?.toIso8601String(),
    'p_before_id': beforeId,
    'p_attempt_id': attemptId,
  };
}

class MockResultFilters {
  MockResultFilters.fromJson(Map<String, dynamic> j)
    : years = (j['years'] as List).cast<int>(),
      grades = (j['grade_levels'] as List).cast<int>(),
      subjects = {} {
    scoringCheck(
      years.toSet().length == years.length &&
          years.every((v) => v >= 1900 && v <= 2200),
    );
    scoringCheck(
      grades.toSet().length == grades.length &&
          grades.every((v) => v >= 1 && v <= 3),
    );
    for (final raw in j['subjects'] as List) {
      final row = Map<String, dynamic>.from(raw as Map);
      final id = row['id'] as String, label = row['label'] as String;
      scoringCheck(
        id.isNotEmpty && label.trim().isNotEmpty && !subjects.containsKey(id),
      );
      subjects[id] = label;
    }
  }
  final List<int> years, grades;
  final Map<String, String> subjects;
}

abstract interface class MockResultHistoryRepository {
  String? get owner;
  Future<List<MockResultRecord>> results(MockResultQuery query);
  Future<MockResultFilters> filters();
  Future<ScoringAttempt> resultDetail(MockResultRecord record);
}
