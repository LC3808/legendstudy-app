import 'practice_grade_policy_data.dart';
import 'practice_grade_reference_data.dart';
import 'scoring_models.dart';

/// Version-pinned practice derivation. Never modifies an issued or stored grade.
class PracticeGrade {
  const PracticeGrade({
    required this.best,
    required this.worst,
    required this.estimated,
    required this.method,
    required this.revision,
    required this.basis,
    required this.urls,
    this.absolute = false,
    this.evidenceTier = 'C',
    this.gradeCount = 9,
    this.provenance = const {},
    this.thresholds = const [],
  });
  final int best, worst, gradeCount;
  final bool estimated, absolute;
  final List<List<num>> thresholds;
  final String method, revision, evidenceTier;
  final List<String> basis, urls;
  final Map<String, dynamic> provenance;
  bool get official => absolute || evidenceTier == 'A' || evidenceTier == 'B';
  String get label =>
      '${official
          ? ''
          : estimated
          ? '추정 '
          : '예상 '}'
      '${best == worst ? '$best' : '$best~$worst'}등급';

  static PracticeGrade? forAttempt(ScoringAttempt attempt) {
    final score = attempt.result;
    if (score == null) return null;
    return resolve(
      availability: attempt.draft.availability,
      raw: score.rawScore,
      maximum: score.maxScore,
      answerCount: score.answers.length,
    );
  }

  /// Injection is for deterministic contract tests, not a runtime policy override.
  /// An explicit malformed higher-priority policy fails closed.
  static PracticeGrade? resolve({
    required MockScoringAvailability availability,
    required num raw,
    required num maximum,
    required int answerCount,
    Map<dynamic, dynamic>? policyData,
    Map<dynamic, dynamic>? referenceData,
  }) {
    final a = availability;
    if (!a.available ||
        a.verificationStatus != 'READY' ||
        a.questionCount != answerCount ||
        a.maxScore != maximum) {
      return null;
    }
    final policies = policyData ?? practiceGradePolicyData;
    final references = referenceData ?? practiceGradeReferenceData;
    final newKey = (policies['keys'] as Map?)?[a.answerKeyVersionId];
    final oldKey = (references['keys'] as Map?)?[a.answerKeyVersionId];
    bool matches(Map<dynamic, dynamic> key) =>
        key['exam_subject_id'] == a.examSubjectId &&
        key['variant'] == a.paperVariant &&
        key['key_version'] == a.answerKeyVersion &&
        key['max_score'] == maximum &&
        key['question_count'] == answerCount;
    if (newKey != null && (newKey is! Map || !matches(newKey))) return null;
    if (oldKey != null && (oldKey is! Map || !matches(oldKey))) return null;
    final entries = newKey is Map ? newKey['policies'] : null;
    if (entries != null && entries is! List) return null;
    if (entries is List &&
        entries.any(
          (p) =>
              p is! Map || !['A', 'B', 'C', 'D'].contains(p['evidence_tier']),
        )) {
      return null;
    }
    Map<dynamic, dynamic>? legacy;
    if (oldKey is Map) {
      final candidate = (references['curves'] as Map?)?[oldKey['curve']];
      if (candidate is Map) legacy = candidate;
    }
    final legacyTier =
        legacy?['assessment_method'] == 'absolute' &&
            legacy?['certainty'] == 'confirmed'
        ? 'A'
        : 'C';
    for (final tier in ['A', 'B', 'C', 'D']) {
      final applicable = entries is List
          ? entries
                .whereType<Map<dynamic, dynamic>>()
                .where((p) => p['evidence_tier'] == tier)
                .toList()
          : <Map<dynamic, dynamic>>[];
      if (applicable.length > 1) return null;
      if (applicable.isNotEmpty) {
        return fromCurve(raw, maximum, applicable.single);
      }
      if (legacy != null && legacyTier == tier) {
        return fromCurve(raw, maximum, legacy);
      }
    }
    return null;
  }

  /// Exact integer units avoid rounding at fractional raw-score boundaries.
  /// Each low/high pair propagates to an interval; no midpoint is fabricated.
  static PracticeGrade? fromCurve(
    num raw,
    num max,
    Map<dynamic, dynamic> curve,
  ) {
    try {
      final rawUnits = scoreUnits(raw), maxUnits = scoreUnits(max);
      final count = curve['grade_count'] ?? 9;
      final rows = curve['bands'];
      if (count is! int ||
          (count < 2 || count > 9) ||
          maxUnits <= 0 ||
          rawUnits < 0 ||
          rawUnits > maxUnits ||
          rows is! List ||
          rows.length != count - 1) {
        return null;
      }
      final low = <int>[], high = <int>[];
      for (final row in rows) {
        if (row is! List ||
            row.length != 2 ||
            row[0] is! num ||
            row[1] is! num) {
          return null;
        }
        final lower = scoreUnits(row[0] as num),
            upper = scoreUnits(row[1] as num);
        if (lower < 0 || lower > upper || upper > maxUnits) return null;
        low.add(lower);
        high.add(upper);
      }
      for (var i = 1; i < count - 1; i++) {
        if (low[i] > low[i - 1] || high[i] > high[i - 1]) return null;
      }
      final tier =
          curve['evidence_tier'] ??
          (curve['assessment_method'] == 'absolute' &&
                  curve['certainty'] == 'confirmed'
              ? 'A'
              : curve['estimated'] == true
              ? 'D'
              : 'C');
      if (!['A', 'B', 'C', 'D'].contains(tier)) return null;
      if (['A', 'B'].contains(tier) &&
          List.generate(count - 1, (i) => low[i] != high[i]).any((v) => v)) {
        return null;
      }
      if (curve['method'] is! String || curve['revision'] is! String) {
        return null;
      }
      final basis = curve['basis'] ?? const <String>[];
      final urls = curve['urls'] ?? const <String>[];
      if (basis is! List ||
          urls is! List ||
          basis.any((v) => v is! String) ||
          urls.any((v) => v is! String)) {
        return null;
      }
      int grade(List<int> thresholds) {
        for (var i = 0; i < count - 1; i++) {
          if (rawUnits >= thresholds[i]) return i + 1;
        }
        return count;
      }

      return PracticeGrade(
        best: grade(low),
        worst: grade(high),
        estimated: tier == 'D',
        absolute: tier == 'A',
        evidenceTier: tier as String,
        gradeCount: count,
        method: curve['method'] as String,
        revision: curve['revision'] as String,
        basis: List<String>.from(basis),
        urls: List<String>.from(urls),
        provenance: curve['provenance'] is Map
            ? Map<String, dynamic>.from(curve['provenance'] as Map)
            : const {},
        thresholds: List.generate(
          count - 1,
          (i) => [scoreValue(low[i]), scoreValue(high[i])],
        ),
      );
    } on FormatException {
      return null;
    }
  }
}
