// Domain models for the 학교별 시험지 DB sub-service (2차, 2026-12-16).
//
// These mirror the official internal-lab contract (wiki/design/internal-lab-openapi.json):
// exam_search / exam_content, upload_begin+finish, generation_request / job_status,
// points_balance. The UI depends only on these shapes, never on Storage ids or
// internal registry fields — so the student screens never expose backend internals.
//
// No value here is a real student record. Fixture data is marked 검수용 in the UI.

/// 시험 유형.
enum ExamType {
  midterm('midterm', '중간고사'),
  finalExam('final', '기말고사'),
  performance('performance', '수행평가'),
  other('other', '기타');

  const ExamType(this.wire, this.label);
  final String wire;
  final String label;

  static ExamType fromWire(String value) =>
      ExamType.values.firstWhere((e) => e.wire == value, orElse: () => ExamType.other);
}

/// 자료 역할 — 시험지/정답/해설.
enum MaterialRole {
  question('question', '시험지'),
  answer('answer', '정답'),
  explanation('explanation', '해설');

  const MaterialRole(this.wire, this.label);
  final String wire;
  final String label;

  static MaterialRole fromWire(String value) => MaterialRole.values
      .firstWhere((e) => e.wire == value, orElse: () => MaterialRole.question);
}

/// 업로드 처리 상태 (학생에게는 요약 상태로만 노출).
enum UploadState {
  receiving('receiving'),
  quarantined('quarantined'),
  mapped('mapped'),
  rejected('rejected'),
  withdrawn('withdrawn'),
  expired('expired');

  const UploadState(this.wire);
  final String wire;

  static UploadState fromWire(String value) => UploadState.values
      .firstWhere((e) => e.wire == value, orElse: () => UploadState.receiving);
}

/// 보상(포인트) 상태.
enum RewardState {
  notEligible('not_eligible', '대상 아님'),
  pending('pending', '지급 예정'),
  awarded('awarded', '지급 완료'),
  reversed('reversed', '회수됨');

  const RewardState(this.wire, this.label);
  final String wire;
  final String label;

  static RewardState fromWire(String value) => RewardState.values
      .firstWhere((e) => e.wire == value, orElse: () => RewardState.notEligible);
}

/// AI 작업(생성) 상태.
enum JobState {
  queued('queued'),
  leased('leased'),
  running('running'),
  retryWait('retry_wait'),
  providerUnknown('provider_unknown'),
  reviewPending('review_pending'),
  succeeded('succeeded'),
  failed('failed'),
  cancelled('cancelled');

  const JobState(this.wire);
  final String wire;

  static JobState fromWire(String value) =>
      JobState.values.firstWhere((e) => e.wire == value, orElse: () => JobState.queued);

  bool get isTerminal =>
      this == succeeded || this == failed || this == cancelled;
}

/// 난이도 — 기본 / 실전 / 심화.
enum Difficulty {
  basic('basic', '기본'),
  standard('standard', '실전'),
  advanced('advanced', '심화');

  const Difficulty(this.wire, this.label);
  final String wire;
  final String label;
}

/// 견적 자금원.
enum Funding {
  free('free', '무료'),
  trial('trial', '체험'),
  subscription('subscription', '구독'),
  points('points', '포인트');

  const Funding(this.wire, this.label);
  final String wire;
  final String label;

  static Funding fromWire(String value) =>
      Funding.values.firstWhere((e) => e.wire == value, orElse: () => Funding.free);
}

/// 시험 1건(occurrence) — 학교별 기출 카드/상세의 원천.
class Exam {
  const Exam({
    required this.id,
    required this.officeCode,
    required this.schoolCode,
    required this.schoolName,
    required this.academicYear,
    required this.grade,
    required this.semester,
    required this.examType,
    required this.examName,
    required this.subjectLabel,
    this.round,
    this.materialRoles = const <MaterialRole>[],
  });

  final String id;
  final String officeCode;
  final String schoolCode;

  /// school_name_snapshot — 계약상 노출이 허용된 표시용 학교명.
  final String schoolName;
  final int academicYear;
  final int grade;
  final int semester;
  final ExamType examType;
  final String examName;
  final String subjectLabel;
  final String? round;
  final List<MaterialRole> materialRoles;

  bool get hasQuestion => materialRoles.contains(MaterialRole.question);
  bool get hasAnswer => materialRoles.contains(MaterialRole.answer);
  bool get hasExplanation => materialRoles.contains(MaterialRole.explanation);

  String get termLabel => '$grade학년 $semester학기';

  factory Exam.fromJson(Map<String, dynamic> json) => Exam(
        id: json['id'] as String,
        officeCode: json['office_code'] as String,
        schoolCode: json['school_code'] as String,
        schoolName: (json['school_name_snapshot'] ?? json['school_name'] ?? '') as String,
        academicYear: (json['academic_year'] as num).toInt(),
        grade: (json['grade'] as num).toInt(),
        semester: (json['semester'] as num).toInt(),
        examType: ExamType.fromWire(json['exam_type'] as String),
        examName: json['exam_name'] as String,
        subjectLabel: json['subject_label'] as String,
        round: json['round'] as String?,
        materialRoles: ((json['material_roles'] as List<dynamic>?) ?? const <dynamic>[])
            .map((e) => MaterialRole.fromWire(e as String))
            .toList(),
      );
}

/// 검색/목록 필터.
class ExamQuery {
  const ExamQuery({
    this.officeCode,
    this.schoolCode,
    this.academicYear,
    this.grade,
    this.semester,
    this.examType,
    this.subjectLabel,
  });

  final String? officeCode;
  final String? schoolCode;
  final int? academicYear;
  final int? grade;
  final int? semester;
  final ExamType? examType;
  final String? subjectLabel;

  ExamQuery copyWith({
    String? officeCode,
    String? schoolCode,
    Object? academicYear = _unset,
    Object? grade = _unset,
    Object? semester = _unset,
    Object? examType = _unset,
    Object? subjectLabel = _unset,
  }) =>
      ExamQuery(
        officeCode: officeCode ?? this.officeCode,
        schoolCode: schoolCode ?? this.schoolCode,
        academicYear:
            academicYear == _unset ? this.academicYear : academicYear as int?,
        grade: grade == _unset ? this.grade : grade as int?,
        semester: semester == _unset ? this.semester : semester as int?,
        examType: examType == _unset ? this.examType : examType as ExamType?,
        subjectLabel:
            subjectLabel == _unset ? this.subjectLabel : subjectLabel as String?,
      );

  static const Object _unset = Object();

  // Value equality so the search provider family reuses one instance per filter
  // (otherwise each rebuild would key a fresh future and loop).
  @override
  bool operator ==(Object other) =>
      other is ExamQuery &&
      other.officeCode == officeCode &&
      other.schoolCode == schoolCode &&
      other.academicYear == academicYear &&
      other.grade == grade &&
      other.semester == semester &&
      other.examType == examType &&
      other.subjectLabel == subjectLabel;

  @override
  int get hashCode => Object.hash(
        officeCode,
        schoolCode,
        academicYear,
        grade,
        semester,
        examType,
        subjectLabel,
      );
}

/// 등록 시 메타데이터.
class UploadMetadata {
  const UploadMetadata({
    required this.subjectLabel,
    this.officeCode,
    this.schoolCode,
    this.schoolName,
    this.academicYear,
    this.grade,
    this.semester,
    this.examType,
    this.examName,
    this.round,
    this.examScope,
  });

  final String subjectLabel;
  final String? officeCode;
  final String? schoolCode;
  final String? schoolName;
  final int? academicYear;
  final int? grade;
  final int? semester;
  final ExamType? examType;
  final String? examName;
  final String? round;
  final String? examScope;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'purpose': 'school_exam',
        'subject_label': subjectLabel,
        'office_code': officeCode,
        'school_code': schoolCode,
        'academic_year': academicYear,
        'grade': grade,
        'semester': semester,
        'exam_type': examType?.wire,
        'exam_name': examName,
        'round': round,
        'exam_scope': examScope,
      };
}

/// 등록된 자료 1건의 상태 (내 제공 자료).
class Upload {
  const Upload({
    required this.id,
    required this.revision,
    required this.state,
    required this.rewardState,
    required this.schoolName,
    required this.subjectLabel,
    required this.examName,
    required this.pageCount,
    this.hasAnswerSheet = false,
    this.reasonCodes = const <String>[],
    this.createdAt,
    this.awardedPoints,
  });

  final String id;
  final int revision;
  final UploadState state;
  final RewardState rewardState;
  final String schoolName;
  final String subjectLabel;
  final String examName;
  final int pageCount;
  final bool hasAnswerSheet;
  final List<String> reasonCodes;
  final DateTime? createdAt;

  /// null = 지급 포인트 미확정(정책 미정). UI는 숫자를 지어내지 않는다.
  final int? awardedPoints;

  /// 학생에게 보일 간결한 처리 상태 라벨.
  String get statusLabel {
    switch (state) {
      case UploadState.receiving:
        return '등록 처리 중';
      case UploadState.quarantined:
        return '확인 중';
      case UploadState.mapped:
        return '등록 완료';
      case UploadState.rejected:
        return '등록 불가';
      case UploadState.withdrawn:
        return '등록 취소';
      case UploadState.expired:
        return '만료됨';
    }
  }
}

/// AI 생성 작업 1건 (나의 응용 문제).
class Job {
  const Job({
    required this.id,
    required this.version,
    required this.state,
    required this.stage,
    required this.completedUnits,
    this.totalUnits,
    this.resultRefs = const <String>[],
    this.reasonCodes = const <String>[],
    this.title,
    this.difficulty,
    this.questionCount,
    this.createdAt,
  });

  final String id;
  final int version;
  final JobState state;
  final String stage;
  final int completedUnits;
  final int? totalUnits;

  /// 결과물 참조(문제지/정답·해설). 실제 PDF는 Backend가 제공한다.
  final List<String> resultRefs;
  final List<String> reasonCodes;
  final String? title;
  final Difficulty? difficulty;
  final int? questionCount;
  final DateTime? createdAt;

  double? get progress {
    final total = totalUnits;
    if (total == null || total <= 0) return null;
    return (completedUnits / total).clamp(0.0, 1.0);
  }

  bool get hasQuestionSheet => resultRefs.isNotEmpty;
  bool get hasAnswerSheet => resultRefs.length > 1;

  Job copyWith({
    int? version,
    JobState? state,
    String? stage,
    int? completedUnits,
    List<String>? resultRefs,
  }) =>
      Job(
        id: id,
        version: version ?? this.version,
        state: state ?? this.state,
        stage: stage ?? this.stage,
        completedUnits: completedUnits ?? this.completedUnits,
        totalUnits: totalUnits,
        resultRefs: resultRefs ?? this.resultRefs,
        reasonCodes: reasonCodes,
        title: title,
        difficulty: difficulty,
        questionCount: questionCount,
        createdAt: createdAt,
      );
}

/// 생성 요청 사양 (몇 번의 선택으로 구성).
class GenerationSpec {
  const GenerationSpec({
    required this.sourceExamId,
    required this.subjectLabel,
    required this.difficulty,
    required this.questionCount,
    this.rangeDescription,
  });

  final String sourceExamId;
  final String subjectLabel;
  final Difficulty difficulty;
  final int questionCount;
  final String? rangeDescription;
}

/// 견적 — 금액/포인트는 정책 미확정이면 null.
class Quote {
  const Quote({
    required this.quoteId,
    required this.funding,
    this.pointAmount,
    this.limitations = const <String>[],
  });

  final String quoteId;
  final Funding funding;

  /// null = 포인트/가격 미확정. 가짜 숫자를 표시하지 않는다.
  final int? pointAmount;
  final List<String> limitations;
}

/// 포인트 잔액.
class PointsBalance {
  const PointsBalance({
    required this.balance,
    required this.reserved,
    required this.available,
    this.asOf,
    this.confirmed = true,
  });

  /// null 잔액 = 아직 확정되지 않음(정책 미정). confirmed=false면 '예정/미확정'.
  final int? balance;
  final int? reserved;
  final int? available;
  final DateTime? asOf;
  final bool confirmed;
}
