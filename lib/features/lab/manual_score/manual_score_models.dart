enum ManualGradeSource {
  /// 학생이 직접 입력한 등급 (최우선 적용).
  student,

  /// 등급 미입력 시 기존 등급컷으로 산출한 예상 등급.
  systemEstimate,

  /// 공식 기준으로 확정된 등급.
  officialConfirmed,

  /// 등급 없음(등급컷 없음 등) — 임의 등급을 만들지 않는다.
  none,
}

/// 한 과목의 직접 입력 상태(UI 로컬). 원점수는 소수점을 허용하고, 등급은 선택.
class ManualSubjectInput {
  ManualSubjectInput({
    required this.examSubjectId,
    required this.subjectLabel,
    required this.group,
    required this.maxScore,
    this.paperVariant,
    this.rawScore,
    this.grade,
  });

  /// 기존 카탈로그(exam_subjects)의 occurrence id. 재사용 식별자.
  final String examSubjectId;
  final String subjectLabel;

  /// 국어 / 수학 / 영어 / 한국사 / 탐구 / 기타 (ScoringPaper.group 과 동일 체계).
  final String group;

  /// 시험·과목별 실제 만점(기존 카탈로그 기준). 원점수 상한.
  final num maxScore;
  final String? paperVariant;

  /// 원점수 — 소수점 허용. null = 미입력.
  double? rawScore;

  /// 등급 1~9 — 선택 입력. null = 미입력.
  int? grade;

  bool get hasRaw => rawScore != null;
  bool get hasGrade => grade != null;

  /// 원점수·등급 모두 미입력 = 미응시 → 저장 제외(Owner item 12).
  bool get entered => hasRaw || hasGrade;

  bool get rawInRange =>
      rawScore == null || (rawScore! >= 0 && rawScore! <= maxScore);

  String get displayLabel {
    final form = paperVariant?.split(' · ').last;
    return form == '홀수형' || form == '짝수형'
        ? '$subjectLabel · $form'
        : subjectLabel;
  }

  ManualSubjectInput copy({String? csatForm}) => ManualSubjectInput(
    examSubjectId: examSubjectId,
    subjectLabel: subjectLabel,
    group: group,
    maxScore: maxScore,
    paperVariant: csatForm == null
        ? paperVariant
        : [
            ...?paperVariant
                ?.split(' · ')
                .takeWhile(
                  (part) => !const {'공통', '홀수형', '짝수형'}.contains(part),
                ),
            csatForm,
          ].join(' · '),
    rawScore: rawScore,
    grade: grade,
  );

  Map<String, dynamic> toJson() => {
    'exam_subject_id': examSubjectId,
    if (paperVariant != null) 'paper_variant': paperVariant,
    'raw_score': rawScore,
    'student_grade': grade,
  };
}

/// 등급 "한 줄" 표시 모델. 학생 입력 등급과 시스템 추정 등급을 동시에 보여주지
/// 않는다(Owner item 5). 어떤 출처를 적용할지는 Codex 가 결정해 내려주고, UI 는
/// 받은 (grade, source) 한 쌍만 렌더한다.
class ManualGradeView {
  const ManualGradeView(this.grade, this.source, [this.worst]);
  const ManualGradeView.none()
    : worst = null,
      grade = null,
      source = ManualGradeSource.none;

  final int? grade, worst;
  final ManualGradeSource source;

  bool get visible => source != ManualGradeSource.none && grade != null;

  /// 등급 값 문구. 예상만 "예상 N등급", 나머지는 "N등급".
  String get valueLabel => switch (source) {
    ManualGradeSource.systemEstimate =>
      worst == null ? '예상 $grade등급' : '예상 $grade~$worst등급',
    ManualGradeSource.student ||
    ManualGradeSource.officialConfirmed => '$grade등급',
    ManualGradeSource.none => '등급 정보 준비 중',
  };

  /// 접근성/명시용 전체 문구(Owner item 5 예시 문구).
  String get fullLabel => switch (source) {
    ManualGradeSource.student => '학생 입력 등급: $grade등급',
    ManualGradeSource.systemEstimate => '시스템 추정 등급: $valueLabel',
    ManualGradeSource.officialConfirmed => '공식 기준 확정 등급: $grade등급',
    ManualGradeSource.none => '등급 정보 준비 중',
  };
}

/// 저장 요청(일괄). 응시한(=entered) 과목만 담는다.
class ManualScoreSubmission {
  ManualScoreSubmission({
    required this.examContentItemId,
    required this.requestId,
    this.edit,
    required List<ManualSubjectInput> subjects,
  }) : subjects = List.unmodifiable(subjects.where((s) => s.entered));

  final String examContentItemId;
  final String requestId;
  final ManualRecord? edit;
  final List<ManualSubjectInput> subjects;

  bool get isEmpty => subjects.isEmpty;

  Map<String, dynamic> toJson() => {
    'exam_content_item_id': examContentItemId,
    'input_method': 'self_reported',
    'request_id': requestId,
    if (edit != null) ...{'id': edit!.id, 'revision': edit!.revision},
    'subjects': subjects.map((s) => s.toJson()).toList(),
  };
}

class ManualRecord {
  ManualRecord.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      revision = j['revision'] as int,
      examId = j['exam_id'] as String,
      title = j['exam_title'] as String,
      year = j['year'] as int,
      gradeLevel = j['grade_level'] as int,
      subjectId = j['subject_id'] as String? ?? j['exam_subject_id'] as String,
      submittedAt = DateTime.parse(j['submitted_at'] as String),
      input = ManualSubjectInput(
        examSubjectId: j['exam_subject_id'] as String,
        paperVariant: j['paper_variant'] as String,
        subjectLabel: j['subject_label'] as String,
        group: j['subject_group'] as String,
        maxScore: j['max_score'] as num,
        rawScore: (j['raw_score'] as num?)?.toDouble(),
        grade: j['student_grade'] as int?,
      ),
      grade = j['student_grade'] != null
          ? ManualGradeView(
              j['student_grade'] as int,
              ManualGradeSource.student,
            )
          : j['system_grade'] == null
          ? const ManualGradeView.none()
          : ManualGradeView(
              j['system_grade'] as int,
              j['grade_kind'] == 'confirmed'
                  ? ManualGradeSource.officialConfirmed
                  : ManualGradeSource.systemEstimate,
              j['system_grade_worst'] as int?,
            );
  final String id, examId, title, subjectId;
  final int revision, year, gradeLevel;
  final DateTime submittedAt;
  final ManualSubjectInput input;
  final ManualGradeView grade;
}
