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
  String get detail => [
    period,
    basis,
    '표본 $samples개',
    if (comparable)
      '변화 ${value! > 0 ? "+" : ""}${value!.toStringAsFixed(2)}$unit',
    if (reason != null) reason!,
    '계산 기준 $rule',
    if (revisions.contains(null)) '일부 입력 버전 정보가 제공되지 않았어요.',
  ].join('\n');
}
