// 수능 LAB — 점수 직접 입력 (UI 레이어 모델)
//
// 담당 경계: 이 파일은 "입력 화면 UI/UX"(Claude)의 로컬 폼 모델과 표시 규칙만
// 담는다. 실제 저장(mock_exam_attempts / mock_exam_result_snapshots),
// input_method 태깅, 등급컷 기반 산출, 학생/시스템 등급 내부 구분은 Codex가
// 담당한다(manual_score_controller.dart 의 시임 참조).
//
// Flutter 의존 없음(테스트 가능). 위젯은 manual_score_widgets.dart.

/// 적용/표시할 등급의 출처. 내부 데이터 구분은 Codex가 담당하며, 이 enum 은
/// "한 줄만 표시"(Owner 2026-12-16 item 5) 규칙을 UI 에서 지키기 위한 것이다.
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
  final int maxScore;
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

  ManualSubjectInput copy() => ManualSubjectInput(
    examSubjectId: examSubjectId,
    subjectLabel: subjectLabel,
    group: group,
    maxScore: maxScore,
    paperVariant: paperVariant,
    rawScore: rawScore,
    grade: grade,
  );

  /// 저장용 payload(한 과목). 적용 로직/정밀도는 Codex 가 확정한다.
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
  const ManualGradeView(this.grade, this.source);
  const ManualGradeView.none() : grade = null, source = ManualGradeSource.none;

  final int? grade;
  final ManualGradeSource source;

  bool get visible => source != ManualGradeSource.none && grade != null;

  /// 출처 태그(배지 문구). 입력/예상/확정.
  String get sourceTag => switch (source) {
    ManualGradeSource.student => '입력',
    ManualGradeSource.systemEstimate => '예상',
    ManualGradeSource.officialConfirmed => '확정',
    ManualGradeSource.none => '',
  };

  /// 등급 값 문구. 예상만 "예상 N등급", 나머지는 "N등급".
  String get valueLabel => switch (source) {
    ManualGradeSource.systemEstimate => '예상 $grade등급',
    ManualGradeSource.student ||
    ManualGradeSource.officialConfirmed => '$grade등급',
    ManualGradeSource.none => '등급 정보 준비 중',
  };

  /// 접근성/명시용 전체 문구(Owner item 5 예시 문구).
  String get fullLabel => switch (source) {
    ManualGradeSource.student => '학생 입력 등급: $grade등급',
    ManualGradeSource.systemEstimate => '시스템 추정 등급: 예상 $grade등급',
    ManualGradeSource.officialConfirmed => '공식 기준 확정 등급: $grade등급',
    ManualGradeSource.none => '등급 정보 준비 중',
  };
}

/// 저장 요청(일괄). 응시한(=entered) 과목만 담는다.
class ManualScoreSubmission {
  ManualScoreSubmission({
    required this.examContentItemId,
    required this.examTitle,
    required List<ManualSubjectInput> subjects,
  }) : subjects = List.unmodifiable(
         subjects.where((s) => s.entered && s.rawInRange),
       );

  final String examContentItemId;
  final String examTitle;
  final List<ManualSubjectInput> subjects;

  bool get isEmpty => subjects.isEmpty;

  Map<String, dynamic> toJson() => {
    'exam_content_item_id': examContentItemId,
    'input_method': 'self_reported', // 신규 값 확정은 Codex(현재 enum: automatic)
    'subjects': subjects.map((s) => s.toJson()).toList(),
  };
}

/// 저장 결과. 실제 영속화/등급 산출은 Codex 가 연동한다.
class ManualScoreSaveResult {
  const ManualScoreSaveResult.saved() : wired = true, message = null;
  const ManualScoreSaveResult.notWired()
    : wired = false,
      message = '저장 기능은 연동 준비 중이에요.';
  const ManualScoreSaveResult.failed(this.message) : wired = true;

  final bool wired;
  final String? message;

  bool get ok => wired && message == null;
}
