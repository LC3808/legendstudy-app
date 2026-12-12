// Riverpod wiring for 내신 LAB. The repository provider is the single switch
// between the fixture backend (preview/tests) and the production no-backend
// repository, so screens stay backend-agnostic.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fixture_repository.dart';
import '../domain/internal_lab_repository.dart';
import '../domain/models.dart';
import '../domain/scheme.dart';
import '../internal_lab.dart';

/// Overridable in tests via ProviderScope(overrides: ...).
final internalLabRepositoryProvider = Provider<InternalLabRepository>((ref) {
  if (kInternalLabPreview) return FixtureInternalLabRepository();
  return const UnavailableInternalLabRepository();
});

final internalLabSchemesProvider = FutureProvider.autoDispose<List<GradeScheme>>(
  (ref) => ref.watch(internalLabRepositoryProvider).schemes(),
);

final internalLabSubjectsProvider =
    FutureProvider.autoDispose<List<CatalogItem>>(
      (ref) => ref.watch(internalLabRepositoryProvider).subjects(),
    );

/// Owner's saved semester snapshots. Invalidate after a save/delete to refresh.
final transcriptsProvider = FutureProvider.autoDispose<List<Transcript>>(
  (ref) => ref.watch(internalLabRepositoryProvider).transcriptList(),
);

/// Canonical analysis across every saved snapshot.
final gradeAnalysisProvider = FutureProvider.autoDispose<GradeAnalysis>((
  ref,
) async {
  final transcripts = await ref.watch(transcriptsProvider.future);
  final refs = transcripts
      .map((t) => TranscriptRef(t.id, t.revision))
      .toList();
  if (refs.isEmpty) {
    return const GradeAnalysis(metrics: [], inputHash: '', limitations: []);
  }
  return ref
      .watch(internalLabRepositoryProvider)
      .gradeAnalysis(refs: refs, subjectGroups: const [], asOf: DateTime.now());
});

/// One point on the 학기별 성적 변화 추이 — the '전체' rank metric of a single
/// semester snapshot. Numbers still come only from `grade_analysis`.
class SemesterTrendPoint {
  const SemesterTrendPoint({required this.context, required this.metric});
  final GradeContext context;
  final GradeMetric metric;
}

final semesterTrendProvider =
    FutureProvider.autoDispose<List<SemesterTrendPoint>>((ref) async {
      final transcripts = await ref.watch(transcriptsProvider.future);
      final repo = ref.watch(internalLabRepositoryProvider);
      final points = <SemesterTrendPoint>[];
      for (final t in transcripts) {
        final analysis = await repo.gradeAnalysis(
          refs: [TranscriptRef(t.id, t.revision)],
          subjectGroups: const [],
          asOf: DateTime.now(),
        );
        for (final m in analysis.metrics.where((m) => m.groupKey == '전체')) {
          points.add(SemesterTrendPoint(context: t.context, metric: m));
        }
      }
      return points;
    });
