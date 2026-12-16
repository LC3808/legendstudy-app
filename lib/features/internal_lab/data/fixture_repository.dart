// In-memory fixture backend for the 내신 LAB 검수판 and widget tests. It stands in
// for Codex's `il_*_v1` RPCs: it enforces `request_id` idempotency and
// `expected_revision` CAS, and it is the single place that computes analysis
// numbers (weighted_rank_v1 / half_up_2) — exactly as the server's
// `grade_analysis` would. The presentation layer never recomputes.
//
// A production build uses [UnavailableInternalLabRepository] instead, so no
// fixture value can ever reach a real product screen.

import '../../../core/supabase/supabase_providers.dart';
import '../domain/internal_lab_repository.dart';
import '../domain/models.dart';
import '../domain/scheme.dart';
import 'fixtures.dart';

/// half-up rounding to 2 decimals (matches `rounding: half_up_2`).
double _halfUp2(double x) => (x * 100).round() / 100;

class FixtureInternalLabRepository implements InternalLabRepository {
  FixtureInternalLabRepository({bool seed = true}) {
    if (seed) {
      for (final t in seedTranscripts()) {
        _store[t.id] = t;
      }
    }
  }

  final Map<String, Transcript> _store = {};
  // request_id -> transcript id, so a retried save is idempotent.
  final Map<String, String> _idempotency = {};

  @override
  Future<List<GradeScheme>> schemes() async => kFixtureSchemes;

  @override
  Future<List<CatalogItem>> subjects({String? query}) async =>
      fixtureSubjects(query);

  @override
  Future<List<Transcript>> transcriptList() async {
    final items = _store.values.toList()
      ..sort((a, b) {
        final c = a.context.academicYear.compareTo(b.context.academicYear);
        if (c != 0) return c;
        final g = a.context.grade.compareTo(b.context.grade);
        if (g != 0) return g;
        return a.context.semester.compareTo(b.context.semester);
      });
    return items;
  }

  @override
  Future<Transcript> transcriptSave(TranscriptSaveInput input) async {
    final prior = _idempotency[input.requestId];
    if (prior != null) return _store[prior]!;

    final existing = _store[input.transcriptId];
    final currentRevision = existing?.revision ?? 0;
    if (input.expectedRevision != currentRevision) {
      throw RevisionConflict(currentRevision);
    }
    _validate(input);

    final hasMissing = input.courses.any(
      (c) =>
          c.completion == Completion.completed &&
          fixtureScheme(c.schemeRevisionId).allowsRank &&
          c.rankGrade == null,
    );
    final saved = Transcript(
      id: input.transcriptId,
      revision: currentRevision + 1,
      context: input.context,
      courses: input.courses,
      sourceKind: input.sourceKind,
      verification: input.sourceKind == SourceKind.manual
          ? 'self_reported'
          : 'user_compared',
      confirmedAt: DateTime.now().toUtc(),
      recordedAt: DateTime.now().toUtc(),
      coverage: hasMissing ? Coverage.partial : Coverage.complete,
    );
    _store[saved.id] = saved;
    _idempotency[input.requestId] = saved.id;
    return saved;
  }

  void _validate(TranscriptSaveInput input) {
    if (input.courses.isEmpty) {
      throw const FieldValidationError('과목을 최소 1개 입력해 주세요.', fieldPath: 'courses');
    }
    for (var i = 0; i < input.courses.length; i++) {
      final c = input.courses[i];
      final scheme = fixtureScheme(c.schemeRevisionId);
      final rankErr = scheme.validateRank(c.rankGrade);
      if (rankErr != null) {
        throw FieldValidationError(rankErr, fieldPath: 'courses/$i/rank_grade');
      }
      final achvErr = scheme.validateAchievement(c.achievement);
      if (achvErr != null) {
        throw FieldValidationError(achvErr, fieldPath: 'courses/$i/achievement');
      }
      if ((c.weight == null) != (c.weightKind == null)) {
        throw FieldValidationError(
          '학점/단위 값과 종류는 함께 입력해야 해요.',
          fieldPath: 'courses/$i/weight',
        );
      }
      if (c.rawScore != null &&
          c.maximumScore != null &&
          c.rawScore! > c.maximumScore!) {
        throw FieldValidationError(
          '원점수가 만점보다 클 수 없어요.',
          fieldPath: 'courses/$i/raw_score',
        );
      }
    }
  }

  @override
  Future<void> transcriptDelete({
    required String requestId,
    required String transcriptId,
    required int expectedRevision,
  }) async {
    if (_idempotency.containsKey(requestId)) return;
    final existing = _store[transcriptId];
    if (existing == null) return; // already gone; delete is idempotent
    if (existing.revision != expectedRevision) {
      throw RevisionConflict(existing.revision);
    }
    _store.remove(transcriptId);
    _idempotency[requestId] = transcriptId;
  }

  @override
  Future<GradeAnalysis> gradeAnalysis({
    required List<TranscriptRef> refs,
    required List<String> subjectGroups,
    required DateTime asOf,
  }) async {
    final courses = <CourseFacts>[];
    for (final ref in refs) {
      final t = _store[ref.id];
      if (t == null || t.revision != ref.revision) continue;
      courses.addAll(t.courses);
    }

    final metrics = <GradeMetric>[];
    final limitations = <String>[];

    // One rank-average per rank scheme × group. Achievement-only / P rows never
    // enter a rank average (no silent conversion).
    final rankSchemes = courses
        .map((c) => c.schemeRevisionId)
        .toSet()
        .where((id) => fixtureScheme(id).allowsRank)
        .toList();

    for (final schemeId in rankSchemes) {
      final scheme = fixtureScheme(schemeId);
      final inScheme = courses.where((c) => c.schemeRevisionId == schemeId);

      final groups = <String>{'전체'};
      for (final c in inScheme) {
        final g = c.subjectGroupLabel;
        if (g != null && (subjectGroups.isEmpty || subjectGroups.contains(g))) {
          groups.add(g);
        }
      }

      for (final group in groups) {
        final rows = group == '전체'
            ? inScheme.toList()
            : inScheme.where((c) => c.subjectGroupLabel == group).toList();
        metrics.add(_metric(scheme, group, rows));
      }
    }

    final achvOnly = courses
        .where((c) => !fixtureScheme(c.schemeRevisionId).allowsRank)
        .length;
    if (achvOnly > 0) {
      limitations.add('성취도만 기재하는 과목 $achvOnly개는 등급 평균에 포함하지 않았어요.');
    }
    metrics.sort((a, b) {
      final s = a.schemeRevisionId.compareTo(b.schemeRevisionId);
      if (s != 0) return s;
      if (a.groupKey == '전체') return -1;
      if (b.groupKey == '전체') return 1;
      return a.groupKey.compareTo(b.groupKey);
    });

    return GradeAnalysis(
      metrics: metrics,
      inputHash: 'fixture:${refs.map((r) => '${r.id}@${r.revision}').join(',')}',
      limitations: limitations,
    );
  }

  GradeMetric _metric(GradeScheme scheme, String group, List<CourseFacts> rows) {
    final notTaken = rows.where((c) => c.completion == Completion.notTaken).length;
    final eligible = rows
        .where(
          (c) =>
              c.completion == Completion.completed &&
              c.rankGrade != null &&
              c.weight != null,
        )
        .toList();
    final missing = rows
        .where(
          (c) =>
              c.completion == Completion.completed &&
              (c.rankGrade == null || c.weight == null),
        )
        .length;

    double weightSum = 0;
    double weighted = 0;
    for (final c in eligible) {
      weightSum += c.weight!;
      weighted += c.rankGrade! * c.weight!;
    }
    final complete = missing == 0 && eligible.isNotEmpty;
    final average = (eligible.isEmpty || weightSum == 0)
        ? null
        : _halfUp2(weighted / weightSum);

    return GradeMetric(
      schemeRevisionId: scheme.revisionId,
      groupKey: group,
      average: average,
      weightSum: weightSum,
      eligibleCount: eligible.length,
      missingCount: missing,
      notTakenCount: notTaken,
      method: 'weighted_rank_v1',
      rounding: 'half_up_2',
      inputHash: 'fixture',
      complete: complete,
    );
  }
}

/// Production/no-backend repository: every operation reports the service is not
/// available yet. Guarantees no fixture value reaches a real product screen.
class UnavailableInternalLabRepository implements InternalLabRepository {
  const UnavailableInternalLabRepository();
  Never _unavailable() =>
      throw const BackendUnavailable('내신 LAB 서비스는 아직 준비 중이에요.');

  @override
  Future<List<GradeScheme>> schemes() async => _unavailable();
  @override
  Future<List<CatalogItem>> subjects({String? query}) async => _unavailable();
  @override
  Future<List<Transcript>> transcriptList() async => _unavailable();
  @override
  Future<Transcript> transcriptSave(TranscriptSaveInput input) async =>
      _unavailable();
  @override
  Future<void> transcriptDelete({
    required String requestId,
    required String transcriptId,
    required int expectedRevision,
  }) async => _unavailable();
  @override
  Future<GradeAnalysis> gradeAnalysis({
    required List<TranscriptRef> refs,
    required List<String> subjectGroups,
    required DateTime asOf,
  }) async => _unavailable();
}
