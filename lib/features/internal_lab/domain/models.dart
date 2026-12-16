// 내신 LAB domain models.
//
// These mirror the server contract in `wiki/design/internal-lab-openapi.json`
// (Codex 독립 설계, db7a2114) field-for-field so the same types round-trip to a
// future Supabase RPC repository without a rewrite. JSON keys are the contract's
// snake_case names. Decimals are carried as `double` for display only — the
// server's `grade_analysis` response is the single canonical source of any
// computed number (see [GradeMetric]); the client never derives averages.
//
// DESIGN/UI layer. No RAW OCR text field exists on [CourseFacts] by contract.

/// `completion` enum on a course row. `not_taken`(미수강) is distinct from
/// `not_completed`(수강했으나 미이수), `retaken`(재이수), `substituted`(대체이수).
enum Completion {
  completed,
  notTaken,
  notCompleted,
  retaken,
  substituted,
  unknown;

  String get wire => switch (this) {
    Completion.completed => 'completed',
    Completion.notTaken => 'not_taken',
    Completion.notCompleted => 'not_completed',
    Completion.retaken => 'retaken',
    Completion.substituted => 'substituted',
    Completion.unknown => 'unknown',
  };

  static Completion fromWire(String v) => switch (v) {
    'completed' => Completion.completed,
    'not_taken' => Completion.notTaken,
    'not_completed' => Completion.notCompleted,
    'retaken' => Completion.retaken,
    'substituted' => Completion.substituted,
    _ => Completion.unknown,
  };

  /// User-facing label; never maps 미수강/미이수 to a 0 or a grade.
  String get label => switch (this) {
    Completion.completed => '이수',
    Completion.notTaken => '미수강',
    Completion.notCompleted => '미이수',
    Completion.retaken => '재이수',
    Completion.substituted => '대체이수',
    Completion.unknown => '확인 필요',
  };
}

/// Weight unit. `credits`(학점, 2022 개정) vs `units`(단위, 2015). Null when the
/// row carries no weight; by contract `weight`↔`weight_kind` are a NULL pair.
enum WeightKind {
  credits,
  units;

  String get wire => this == WeightKind.credits ? 'credits' : 'units';
  String get label => this == WeightKind.credits ? '학점' : '단위';
  static WeightKind? fromWire(String? v) => switch (v) {
    'credits' => WeightKind.credits,
    'units' => WeightKind.units,
    _ => null,
  };
}

/// `source_kind` of a transcript snapshot.
enum SourceKind {
  manual,
  photo,
  pdf;

  String get wire => switch (this) {
    SourceKind.manual => 'manual',
    SourceKind.photo => 'photo',
    SourceKind.pdf => 'pdf',
  };
  static SourceKind fromWire(String v) => switch (v) {
    'photo' => SourceKind.photo,
    'pdf' => SourceKind.pdf,
    _ => SourceKind.manual,
  };
}

/// `coverage` of a saved snapshot — whether every course of the term is present.
enum Coverage {
  complete,
  partial;

  String get wire => this == Coverage.complete ? 'complete' : 'partial';
  static Coverage fromWire(String v) =>
      v == 'partial' ? Coverage.partial : Coverage.complete;
  String get label => this == Coverage.complete ? '전체 입력' : '일부 입력';
}

/// Recording profile of one course row (실제 편제·개설방식·기록 학년도·원문 비고).
class RecordingContext {
  const RecordingContext({
    required this.academicYear,
    required this.category,
    required this.delivery,
    required this.documentKind,
    this.remarks,
  });

  final int academicYear;

  /// common | general | career | convergence | vocational | special_education
  /// | liberal | unknown
  final String category;

  /// regular | joint | online_school | outside_school | online_content | unknown
  final String delivery;

  /// student_record | school_report | manual | unknown
  final String documentKind;
  final String? remarks;

  Map<String, Object?> toJson() => {
    'academic_year': academicYear,
    'category': category,
    'delivery': delivery,
    'document_kind': documentKind,
    'remarks': remarks,
  };

  factory RecordingContext.fromJson(Map<String, Object?> j) => RecordingContext(
    academicYear: (j['academic_year']! as num).toInt(),
    category: j['category']! as String,
    delivery: j['delivery']! as String,
    documentKind: j['document_kind']! as String,
    remarks: j['remarks'] as String?,
  );
}

/// Semester container identity (한 학생 / 한 학기). `exception_basis` records
/// 소인수·공동교육과정 같은 예외 근거이며 null이면 일반 프로필이다.
class GradeContext {
  const GradeContext({
    required this.contextKey,
    required this.entryYear,
    required this.academicYear,
    required this.grade,
    required this.semester,
    required this.officeCode,
    required this.schoolCode,
    required this.schoolNameSnapshot,
    required this.curriculumId,
    this.exceptionBasis,
  });

  final String contextKey;
  final int entryYear;
  final int academicYear;
  final int grade; // 1..3
  final int semester; // 1 | 2
  final String officeCode;
  final String schoolCode;
  final String schoolNameSnapshot;
  final String curriculumId;
  final String? exceptionBasis;

  Map<String, Object?> toJson() => {
    'context_key': contextKey,
    'entry_year': entryYear,
    'academic_year': academicYear,
    'grade': grade,
    'semester': semester,
    'office_code': officeCode,
    'school_code': schoolCode,
    'school_name_snapshot': schoolNameSnapshot,
    'curriculum_id': curriculumId,
    'exception_basis': exceptionBasis,
  };

  factory GradeContext.fromJson(Map<String, Object?> j) => GradeContext(
    contextKey: j['context_key']! as String,
    entryYear: (j['entry_year']! as num).toInt(),
    academicYear: (j['academic_year']! as num).toInt(),
    grade: (j['grade']! as num).toInt(),
    semester: (j['semester']! as num).toInt(),
    officeCode: j['office_code']! as String,
    schoolCode: j['school_code']! as String,
    schoolNameSnapshot: j['school_name_snapshot']! as String,
    curriculumId: j['curriculum_id']! as String,
    exceptionBasis: j['exception_basis'] as String?,
  );

  String get termLabel => '$academicYear학년도 $grade학년 $semester학기';
}

/// One course row (CourseFacts). Nullable grade fields follow the contract's
/// scheme rules — e.g. completion==not_taken ⇒ score/rank/achievement NULL. The
/// client never silently converts a value between schemes.
class CourseFacts {
  const CourseFacts({
    required this.courseKey,
    required this.subjectLabel,
    required this.schemeRevisionId,
    required this.completion,
    required this.recordingContext,
    this.subjectRevisionId,
    this.weightKind,
    this.weight,
    this.rawScore,
    this.maximumScore,
    this.rankGrade,
    this.achievement,
    this.courseMean,
    this.standardDeviation,
    this.enrollmentCount,
    this.achievementDistribution,
    this.subjectGroupLabel,
    this.categoryLabel,
    this.completionMark,
    this.earnedCredits,
    this.replacesCourseKey,
  });

  final String courseKey;
  final String? subjectRevisionId;
  final String subjectLabel;
  final String schemeRevisionId;
  final WeightKind? weightKind;
  final double? weight;
  final double? rawScore;
  final double? maximumScore;
  final int? rankGrade; // 1..9 by contract; UI bounds per scheme
  final String? achievement; // 'A'..'E' / 'A'..'C'
  final double? courseMean;
  final double? standardDeviation;
  final int? enrollmentCount;
  final Map<String, double>? achievementDistribution;
  final Completion completion;
  final String? subjectGroupLabel;
  final String? categoryLabel;
  final RecordingContext recordingContext;
  final String? completionMark; // 'P' | 'F' | 'I'
  final double? earnedCredits;
  final String? replacesCourseKey;

  CourseFacts copyWith({
    String? subjectLabel,
    String? schemeRevisionId,
    WeightKind? weightKind,
    bool clearWeightKind = false,
    double? weight,
    bool clearWeight = false,
    double? rawScore,
    bool clearRawScore = false,
    double? maximumScore,
    bool clearMaximumScore = false,
    int? rankGrade,
    bool clearRankGrade = false,
    String? achievement,
    bool clearAchievement = false,
    double? courseMean,
    bool clearCourseMean = false,
    double? standardDeviation,
    bool clearStandardDeviation = false,
    int? enrollmentCount,
    bool clearEnrollmentCount = false,
    Completion? completion,
    String? subjectGroupLabel,
    String? categoryLabel,
    RecordingContext? recordingContext,
  }) => CourseFacts(
    courseKey: courseKey,
    subjectRevisionId: subjectRevisionId,
    subjectLabel: subjectLabel ?? this.subjectLabel,
    schemeRevisionId: schemeRevisionId ?? this.schemeRevisionId,
    weightKind: clearWeightKind ? null : (weightKind ?? this.weightKind),
    weight: clearWeight ? null : (weight ?? this.weight),
    rawScore: clearRawScore ? null : (rawScore ?? this.rawScore),
    maximumScore: clearMaximumScore ? null : (maximumScore ?? this.maximumScore),
    rankGrade: clearRankGrade ? null : (rankGrade ?? this.rankGrade),
    achievement: clearAchievement ? null : (achievement ?? this.achievement),
    courseMean: clearCourseMean ? null : (courseMean ?? this.courseMean),
    standardDeviation: clearStandardDeviation
        ? null
        : (standardDeviation ?? this.standardDeviation),
    enrollmentCount: clearEnrollmentCount
        ? null
        : (enrollmentCount ?? this.enrollmentCount),
    achievementDistribution: achievementDistribution,
    completion: completion ?? this.completion,
    subjectGroupLabel: subjectGroupLabel ?? this.subjectGroupLabel,
    categoryLabel: categoryLabel ?? this.categoryLabel,
    recordingContext: recordingContext ?? this.recordingContext,
    completionMark: completionMark,
    earnedCredits: earnedCredits,
    replacesCourseKey: replacesCourseKey,
  );

  Map<String, Object?> toJson() => {
    'course_key': courseKey,
    'subject_revision_id': subjectRevisionId,
    'subject_label': subjectLabel,
    'scheme_revision_id': schemeRevisionId,
    'weight_kind': weightKind?.wire,
    'weight': weight,
    'raw_score': rawScore,
    'maximum_score': maximumScore,
    'rank_grade': rankGrade,
    'achievement': achievement,
    'course_mean': courseMean,
    'standard_deviation': standardDeviation,
    'enrollment_count': enrollmentCount,
    'achievement_distribution': achievementDistribution,
    'completion': completion.wire,
    'field_states': const <String, String>{},
    'source_regions': const <Object?>[],
    'subject_group_label': subjectGroupLabel,
    'category_label': categoryLabel,
    'recording_context': recordingContext.toJson(),
    'completion_mark': completionMark,
    'earned_credits': earnedCredits,
    'replaces_course_key': replacesCourseKey,
  };

  factory CourseFacts.fromJson(Map<String, Object?> j) {
    final dist = j['achievement_distribution'] as Map<String, Object?>?;
    return CourseFacts(
      courseKey: j['course_key']! as String,
      subjectRevisionId: j['subject_revision_id'] as String?,
      subjectLabel: j['subject_label']! as String,
      schemeRevisionId: j['scheme_revision_id']! as String,
      weightKind: WeightKind.fromWire(j['weight_kind'] as String?),
      weight: (j['weight'] as num?)?.toDouble(),
      rawScore: (j['raw_score'] as num?)?.toDouble(),
      maximumScore: (j['maximum_score'] as num?)?.toDouble(),
      rankGrade: (j['rank_grade'] as num?)?.toInt(),
      achievement: j['achievement'] as String?,
      courseMean: (j['course_mean'] as num?)?.toDouble(),
      standardDeviation: (j['standard_deviation'] as num?)?.toDouble(),
      enrollmentCount: (j['enrollment_count'] as num?)?.toInt(),
      achievementDistribution: dist?.map(
        (k, v) => MapEntry(k, (v! as num).toDouble()),
      ),
      completion: Completion.fromWire(j['completion']! as String),
      subjectGroupLabel: j['subject_group_label'] as String?,
      categoryLabel: j['category_label'] as String?,
      recordingContext: RecordingContext.fromJson(
        j['recording_context']! as Map<String, Object?>,
      ),
      completionMark: j['completion_mark'] as String?,
      earnedCredits: (j['earned_credits'] as num?)?.toDouble(),
      replacesCourseKey: j['replaces_course_key'] as String?,
    );
  }
}

/// A saved semester snapshot with its revision (CAS base) and courses.
class Transcript {
  const Transcript({
    required this.id,
    required this.revision,
    required this.context,
    required this.courses,
    required this.sourceKind,
    required this.verification,
    required this.confirmedAt,
    required this.recordedAt,
    required this.coverage,
  });

  final String id;
  final int revision;
  final GradeContext context;
  final List<CourseFacts> courses;
  final SourceKind sourceKind;

  /// self_reported | user_compared | externally_verified
  final String verification;
  final DateTime confirmedAt;
  final DateTime recordedAt;
  final Coverage coverage;

  Map<String, Object?> toJson() => {
    'id': id,
    'revision': revision,
    'context': context.toJson(),
    'courses': courses.map((c) => c.toJson()).toList(),
    'source_kind': sourceKind.wire,
    'verification': verification,
    'confirmed_at': confirmedAt.toUtc().toIso8601String(),
    'recorded_at': recordedAt.toUtc().toIso8601String(),
    'coverage': coverage.wire,
  };

  factory Transcript.fromJson(Map<String, Object?> j) => Transcript(
    id: j['id']! as String,
    revision: (j['revision']! as num).toInt(),
    context: GradeContext.fromJson(j['context']! as Map<String, Object?>),
    courses: (j['courses']! as List<Object?>)
        .map((c) => CourseFacts.fromJson(c! as Map<String, Object?>))
        .toList(),
    sourceKind: SourceKind.fromWire(j['source_kind']! as String),
    verification: j['verification']! as String,
    confirmedAt: DateTime.parse(j['confirmed_at']! as String),
    recordedAt: DateTime.parse(j['recorded_at']! as String),
    coverage: Coverage.fromWire(j['coverage']! as String),
  );
}

/// `Ref{id,revision}` used by grade_analysis to pin exact input revisions.
class TranscriptRef {
  const TranscriptRef(this.id, this.revision);
  final String id;
  final int revision;
  Map<String, Object?> toJson() => {'id': id, 'revision': revision};
}

/// One canonical analysis metric per `scheme_revision_id` × `group_key`.
/// Every number shown in the analysis UI comes from here; the client does not
/// recompute. `average` may be null while [complete] is false.
class GradeMetric {
  const GradeMetric({
    required this.schemeRevisionId,
    required this.groupKey,
    required this.average,
    required this.weightSum,
    required this.eligibleCount,
    required this.missingCount,
    required this.notTakenCount,
    required this.method,
    required this.rounding,
    required this.inputHash,
    required this.complete,
  });

  final String schemeRevisionId;
  final String groupKey; // '전체' or a 교과 group label
  final double? average;
  final double weightSum;
  final int eligibleCount;
  final int missingCount;
  final int notTakenCount;
  final String method; // weighted_rank_v1
  final String rounding; // half_up_2
  final String inputHash;
  final bool complete;

  Map<String, Object?> toJson() => {
    'scheme_revision_id': schemeRevisionId,
    'group_key': groupKey,
    'average': average,
    'weight_sum': weightSum,
    'eligible_count': eligibleCount,
    'missing_count': missingCount,
    'not_taken_count': notTakenCount,
    'method': method,
    'rounding': rounding,
    'input_hash': inputHash,
    'complete': complete,
  };

  factory GradeMetric.fromJson(Map<String, Object?> j) => GradeMetric(
    schemeRevisionId: j['scheme_revision_id']! as String,
    groupKey: j['group_key']! as String,
    average: (j['average'] as num?)?.toDouble(),
    weightSum: (j['weight_sum']! as num).toDouble(),
    eligibleCount: (j['eligible_count']! as num).toInt(),
    missingCount: (j['missing_count']! as num).toInt(),
    notTakenCount: (j['not_taken_count']! as num).toInt(),
    method: j['method']! as String,
    rounding: j['rounding']! as String,
    inputHash: j['input_hash']! as String,
    complete: j['complete']! as bool,
  );
}

/// grade_analysis response: a set of metrics + input hash + limitation notes.
class GradeAnalysis {
  const GradeAnalysis({
    required this.metrics,
    required this.inputHash,
    required this.limitations,
  });

  final List<GradeMetric> metrics;
  final String inputHash;
  final List<String> limitations;

  factory GradeAnalysis.fromJson(Map<String, Object?> j) => GradeAnalysis(
    metrics: (j['metrics']! as List<Object?>)
        .map((m) => GradeMetric.fromJson(m! as Map<String, Object?>))
        .toList(),
    inputHash: j['input_hash']! as String,
    limitations: (j['limitations']! as List<Object?>)
        .map((e) => e! as String)
        .toList(),
  );
}

/// A catalog entry (school/curriculum/subject/university/route).
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.label,
    required this.state,
    this.revision,
    this.parentId,
  });
  final String id;
  final String label;
  final String state;
  final int? revision;
  final String? parentId;

  factory CatalogItem.fromJson(Map<String, Object?> j) => CatalogItem(
    id: j['id']! as String,
    label: j['label']! as String,
    state: j['state']! as String,
    revision: (j['revision'] as num?)?.toInt(),
    parentId: j['parent_id'] as String?,
  );
}
