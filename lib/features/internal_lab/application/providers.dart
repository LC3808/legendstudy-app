// Riverpod wiring for 내신 LAB. The repository provider is the single switch
// between the fixture backend (preview/tests) and the production no-backend
// repository, so screens stay backend-agnostic.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exam_bank_repository_impl.dart';
import '../data/fixture_repository.dart';
import '../domain/exam_bank.dart';
import '../domain/exam_bank_repository.dart';
import '../domain/internal_lab_repository.dart';
import '../domain/models.dart';
import '../domain/scheme.dart';
import '../internal_lab.dart';

/// Overridable in tests via ProviderScope(overrides: ...).
final internalLabRepositoryProvider = Provider<InternalLabRepository>((ref) {
  if (kInternalLabPreview) return FixtureInternalLabRepository();
  return const UnavailableInternalLabRepository();
});

/// 학교별 시험지 DB 서비스 저장소 — preview는 fixture, production은 미연동.
final examBankRepositoryProvider = Provider<ExamBankRepository>((ref) {
  if (kInternalLabPreview) return FixtureExamBankRepository();
  return const UnavailableExamBankRepository();
});

/// 학교별 기출 검색 결과 (화면 B/C).
final examSearchProvider =
    FutureProvider.autoDispose.family<List<Exam>, ExamQuery>(
  (ref, query) => ref.watch(examBankRepositoryProvider).search(query),
);

/// 내 제공 자료 (화면 J). 등록 후 invalidate 하면 갱신된다.
final myUploadsProvider = FutureProvider.autoDispose<List<Upload>>(
  (ref) => ref.watch(examBankRepositoryProvider).myUploads(),
);

/// 나의 응용 문제 (화면 J).
final myGenerationsProvider = FutureProvider.autoDispose<List<Job>>(
  (ref) => ref.watch(examBankRepositoryProvider).myGenerations(),
);

/// 자료 제공 포인트 (미확정이면 confirmed=false).
final pointsBalanceProvider = FutureProvider.autoDispose<PointsBalance>(
  (ref) => ref.watch(examBankRepositoryProvider).pointsBalance(),
);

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
