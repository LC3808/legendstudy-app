import 'scoring_models.dart';
import 'scoring_display_title.dart';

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

  List<(int, num, num)> get cutoffRows {
    final rows = <(int, num, num)>[];
    void add(Object? grade, Object? low, Object? high) {
      if (grade is int &&
          grade > 0 &&
          grade < gradeCount &&
          low is num &&
          high is num &&
          low.isFinite &&
          high.isFinite &&
          low >= 0 &&
          low <= high) {
        rows.add((grade, low, high));
      }
    }

    final refs = basis['references'],
        scores = basis['minimum_scores'],
        lower = basis['lower_bounds'],
        upper = basis['upper_bounds'],
        bands = basis['bands'];
    if (refs is List) {
      for (final r in refs.whereType<Map<dynamic, dynamic>>()) {
        add(r['grade'], r['minimum'], r['maximum'] ?? r['minimum']);
      }
    }
    if (rows.isEmpty && scores is List) {
      for (final (i, value) in scores.indexed) {
        add(i + 1, value, value);
      }
    }
    if (rows.isEmpty &&
        lower is List &&
        upper is List &&
        lower.length == upper.length) {
      for (final (i, value) in lower.indexed) {
        add(i + 1, value, upper[i]);
      }
    }
    if (rows.isEmpty && bands is List) {
      for (final (i, b) in bands.indexed) {
        if (b is List && b.length == 2) add(i + 1, b.first, b.last);
      }
    }
    return rows..sort((a, b) => a.$1.compareTo(b.$1));
  }

  String get cutoffDescription => [
    for (final (grade, low, high) in cutoffRows)
      '$grade등급: ${low == high ? low : "$low~$high"}점',
  ].join('\n');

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
  String get examContext => scoringExamContext(
    title,
    examDate: examDate,
    gradeLevel: gradeLevel,
    academicYear: academicYear,
  );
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
