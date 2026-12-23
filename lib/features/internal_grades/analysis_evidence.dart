/// In-memory projection only. Missing revisions are explicitly unknown.
enum AnalysisState {
  available,
  partial,
  insufficient,
  noGoal,
  noOfficialSource,
  incompatible,
  failed,
  withheld,
  deleted,
}

class AnalysisEvidence {
  AnalysisEvidence({
    required this.metric,
    required this.value,
    required this.unit,
    required this.period,
    required this.samples,
    required this.state,
    required this.basis,
    required List<String> sources,
    required List<String?> revisions,
    required this.rule,
    required this.action,
    required this.comparable,
    this.reason,
  }) : sources = List.unmodifiable(sources),
       revisions = List.unmodifiable(revisions) {
    if (samples < 0 ||
        revisions.length != sources.length ||
        value?.isFinite == false ||
        (comparable && (samples < 2 || value == null || reason != null)) ||
        (!comparable && (reason == null || reason!.isEmpty)) ||
        (value != null &&
            state != AnalysisState.available &&
            state != AnalysisState.partial)) {
      throw const FormatException('Invalid analysis evidence');
    }
  }
  final String metric, unit, period, basis, rule;
  final String? action, reason;
  final num? value;
  final int samples;
  final AnalysisState state;
  final List<String> sources;
  final List<String?> revisions;
  final bool comparable;
  Map<String, Object?> toJson() => {
    'metric': metric,
    'value': value,
    'unit': unit,
    'period': period,
    'samples': samples,
    'state': state.name,
    'basis': basis,
    'sources': sources,
    'revisions': revisions,
    'rule': rule,
    'action': action,
    'comparable': comparable,
    'reason': reason,
  };
  String get detail => [
    period,
    basis,
    '분석 대상 $samples개',
    if (comparable)
      '변화 ${value! > 0 ? "+" : ""}${value!.toStringAsFixed(2)}$unit',
    if (reason != null) reason!,
  ].join('\n');
}

/// Adapts an already computed observation. No owner identifiers leave memory.
/// A single aggregate does not imply a valid longitudinal comparison.
AnalysisEvidence observe(
  String metric,
  num? value,
  String period,
  Iterable<(String, String?)> inputs, {
  int? samples,
  bool partial = false,
  bool comparison = false,
  bool verifiedClassification = false,
  String? reason,
}) {
  final def = metricDefinitions[metric];
  if (def == null || period.trim().isEmpty) {
    throw const FormatException('Unknown metric or period');
  }
  final rows = inputs.toList();
  final blocked =
      metric == 'X4' ||
      metric == 'M9' &&
          (!verifiedClassification ||
              rows.any((r) => r.$2 == null || r.$2!.trim().isEmpty));
  final n = samples ?? rows.length;
  if (n < 0 ||
      rows.any((r) => r.$1.trim().isEmpty) ||
      value?.isFinite == false) {
    throw const FormatException('Invalid observation');
  }
  final result = blocked || rows.isEmpty || n == 0 || comparison && n < 2
      ? null
      : value;
  final compare = comparison && result != null;
  return AnalysisEvidence(
    metric: metric,
    value: result,
    unit: def[0],
    period: period,
    samples: n,
    state: blocked
        ? AnalysisState.withheld
        : result == null
        ? AnalysisState.insufficient
        : partial
        ? AnalysisState.partial
        : AnalysisState.available,
    basis: def[1],
    sources: rows.map((r) => r.$1).toList(),
    revisions: rows.map((r) => r.$2).toList(),
    rule: def[2],
    action: blocked ? null : def[3],
    comparable: compare,
    reason: compare
        ? null
        : blocked
        ? def[1]
        : reason ?? (result == null ? '기록 부족' : '조회 범위 집계'),
  );
}

const metricDefinitions = <String, List<String>>{
  'G1': ['등급', '동일 등급제 이수 과목 가중 평균', 'weighted_rank_v1', '/lab/school-record'],
  'G2': ['등급', '동일 등급제 두 학기 차이', 'weighted_rank_v1', '/lab/school-record'],
  'G3': ['등급', '교과 평균과 해당 학기 평균 차이', 'weighted_rank_v1', '/lab/school-record'],
  'G4': [
    '등급',
    '교과별 성적 차이 · 같은 학기 최고와 최저 교과 평균의 차이',
    'weighted_rank_v1',
    '/lab/school-record',
  ],
  'G5': [
    '등급/학기',
    '학기당 평균 변화 · 같은 교과의 첫 기록과 최근 기록 차이를 경과 학기 수로 나눈 값',
    'weighted_rank_v1',
    '/lab/school-record',
  ],
  'G6': [
    '등급',
    '성적 범위 · 같은 교과 세 학기 이상의 최고와 최저',
    'weighted_rank_v1',
    '/lab/school-record',
  ],
  'G7': [
    '등급',
    '과목별 내신 반영 효과 · 한 등급 올랐을 때의 예상 변화',
    'weighted_rank_v1',
    '/lab/school-record',
  ],
  'G8': [
    '등급',
    '동일 학기와 범위의 실제 평균과 목표 차이',
    'grade_goal_v1',
    '/lab/school-record',
  ],
  'M1': [
    '등급',
    '공식 첫 채점 동일 영역과 등급 기준',
    'personal_learning_v2',
    '/lab/csat-mock',
  ],
  'M2': ['점', '동일 영역·학년·만점의 원점수 범위', 'personal_learning_v2', '/lab/csat-mock'],
  'M3': ['점', '배점별 만점에서 득점 제외', 'personal_learning_v2', '/lab/csat-mock'],
  'M4': ['문항', '실제 미응답 수', 'personal_learning_v2', '/lab/csat-mock'],
  'M5': ['점', '5문항 구간별 감점', 'personal_learning_v2', '/lab/csat-mock'],
  'M6': [
    '%',
    '비교 가능한 시험의 첫 풀이에서 배점별 만점 대비 감점률',
    'repeated_loss_v1',
    '/lab/csat-mock',
  ],
  'M7': [
    '문항',
    '같은 시험지와 채점 기준으로 다시 맞힌 문항',
    'personal_learning_v2',
    '/lab/csat-mock',
  ],
  'M8': [
    '문항',
    '두 풀이 사이에 복습 후 다시 틀린 문제',
    'personal_learning_v2',
    '/lab/csat-mock',
  ],
  'M9': ['문항', '근거가 확인된 문항만 분석해요', 'm9_classified_v1', '/lab/csat-mock'],
  'E1': ['단계', '동일 문항과 평가 기준의 저장된 단계', 'essay_history_v1', '/lab/essay/growth'],
  'E2': ['단계', '동일 문항과 평가 기준의 단계 차이', 'essay_history_v1', '/lab/essay/growth'],
  'E3': [
    '%',
    '보완 사항 개선율 · 판단 가능한 항목 중 개선된 비율',
    'essay_history_v1',
    '/lab/essay/growth',
  ],
  'E4': ['개', '최근 두 회차에 반복되는 보완점', 'essay_history_v1', '/lab/essay/growth'],
  'E5': ['문항', '대학별 완료 시험과 문항 중복 제거', 'essay_history_v1', '/lab/essay/growth'],
  'S1': ['ms', '한국 시간 기준으로 겹친 공부시간은 한 번만 계산', 'study_execution_v1', '/study'],
  'S2': ['일', '최근 28일 중 공부 기록이 있는 날 수', 'study_execution_v1', '/study'],
  'S3': ['일', '연속 공부일 · 오늘 또는 어제부터 최대 30일', 'study_execution_v1', '/study'],
  'S4': ['ms', '과목별 공부시간 · 미분류와 겹친 시간 구분', 'study_execution_v1', '/study'],
  'S5': [
    '%',
    '학습 계획 달성률 · 계획이 있는 완료 기록의 실제 시간과 계획 시간 비교',
    'study_execution_v1',
    '/study',
  ],
  'S6': ['%', '일별 또는 주별 목표 대비 활동', 'study_execution_v1', '/study'],
  'X1': ['ms', '같은 과목명 최근 7일 활동', 'personal_learning_v2', '/study'],
  'X2': ['문항', '복습 기록', 'personal_learning_v2', '/wrong-notes'],
  'X3': ['개', '공식 조건이 확인된 관심 전형', 'personal_learning_v2', '/lab/admissions'],
  'X4': ['등급', '내 성적과 직접 비교할 자료가 없어요', 'personal_learning_v2', '/study'],
};
