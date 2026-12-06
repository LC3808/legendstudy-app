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
      rawScore = j['raw_score'] as int,
      maxScore = j['max_score'] as int,
      best = j['grade_best'] as int?,
      worst = j['grade_worst'] as int?,
      actualGrade = j['actual_grade'] as int?,
      gradeKind = j['grade_kind'] as String,
      basis = Map<String, dynamic>.from(j['grade_basis'] as Map? ?? {}),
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
    scoringCheck(
      gradeKind == 'unavailable'
          ? best == null && worst == null
          : best != null &&
                worst != null &&
                best! >= 1 &&
                worst! <= 9 &&
                best! <= worst!,
    );
    final references = basis['references'];
    if (references != null) {
      scoringCheck(references is List && references.length == 8);
      for (var i = 0; i < 8; i++) {
        final row = (references as List)[i];
        scoringCheck(
          row is Map &&
              row['grade'] == i + 1 &&
              row['minimum'] is int &&
              row['maximum'] is int,
        );
        final checked = row as Map;
        final lower = checked['minimum'] as int,
            upper = checked['maximum'] as int;
        scoringCheck(lower >= 0 && lower <= upper && upper <= maxScore);
      }
    }
    final thresholds = basis['minimum_scores'];
    if (thresholds != null) {
      scoringCheck(
        thresholds is List &&
            thresholds.length == 9 &&
            thresholds.every((v) => v is int && v >= 0 && v <= maxScore),
      );
    }
    scoringCheck(
      actualGrade == null || (actualGrade! >= 1 && actualGrade! <= 9),
    );
  }
  final String id, examId, title, examSubjectId, keyId, variant, gradeKind;
  final String? subject, subjectId, examDate, revision;
  final int? year, academicYear, gradeLevel, best, worst, actualGrade;
  final int rawScore, maxScore, attemptNumber;
  final Map<String, dynamic> basis;
  final DateTime submittedAt;
  String get cutoffDescription {
    final references = basis['references'];
    if (references is List && references.isNotEmpty) {
      final first = references.first as Map;
      return [
        if (first['source_name'] != null) first['source_name'].toString(),
        for (final row in references.cast<Map<dynamic, dynamic>>())
          "${row['grade']}등급: ${row['minimum'] == row['maximum'] ? row['minimum'] : "${row['minimum']}~${row['maximum']}"}점",
      ].join('\n');
    }
    final thresholds = basis['minimum_scores'];
    return [
      if (basis['source_name'] != null) basis['source_name'].toString(),
      if (thresholds is List)
        for (var i = 0; i < thresholds.length && i < 8; i++)
          '${i + 1}등급: ${thresholds[i]}점',
    ].join('\n');
  }

  String get variantLabel => switch (variant) {
    'common' => '공통',
    'odd' => '홀수형',
    'even' => '짝수형',
    _ => variant,
  };
  String get gradeLabel => actualGrade != null
      ? '실제 $actualGrade등급'
      : gradeKind == 'unavailable'
      ? '등급컷 미확보'
      : '${gradeKind == 'confirmed' ? '절대평가' : '예상'} ${best == worst ? '$best' : '$best~$worst'}등급';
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
