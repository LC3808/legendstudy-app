import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_lab/data/fixture_repository.dart';
import 'package:legendstudy_app/features/internal_lab/data/fixtures.dart';
import 'package:legendstudy_app/features/internal_lab/domain/internal_lab_repository.dart';
import 'package:legendstudy_app/features/internal_lab/domain/models.dart';

GradeContext _ctx({int year = 2025, int grade = 1, int semester = 1}) =>
    GradeContext(
      contextKey: 'ctx-$year-$grade-$semester',
      entryYear: 2025,
      academicYear: year,
      grade: grade,
      semester: semester,
      officeCode: 'B10',
      schoolCode: 'T',
      schoolNameSnapshot: '테스트고',
      curriculumId: kCurriculum2022,
    );

CourseFacts _course({
  required String key,
  required String label,
  required String group,
  required double credits,
  required int rank,
  String scheme = kScheme5Id,
  Completion completion = Completion.completed,
}) => CourseFacts(
  courseKey: key,
  subjectLabel: label,
  schemeRevisionId: scheme,
  weightKind: WeightKind.credits,
  weight: credits,
  rankGrade: completion == Completion.completed ? rank : null,
  completion: completion,
  subjectGroupLabel: group,
  categoryLabel: 'common',
  recordingContext: const RecordingContext(
    academicYear: 2025,
    category: 'common',
    delivery: 'regular',
    documentKind: 'manual',
  ),
);

TranscriptSaveInput _save({
  required String id,
  required int expected,
  required List<CourseFacts> courses,
  required String requestId,
  GradeContext? ctx,
}) => TranscriptSaveInput(
  requestId: requestId,
  transcriptId: id,
  expectedRevision: expected,
  context: ctx ?? _ctx(),
  courses: courses,
  sourceKind: SourceKind.manual,
  allCellsCompared: false,
  sameStudentTerm: true,
  comparisonIssuesAcknowledged: false,
);

void main() {
  group('FixtureInternalLabRepository', () {
    test('seeds two example semesters', () async {
      final repo = FixtureInternalLabRepository();
      final list = await repo.transcriptList();
      expect(list.length, 2);
      expect(list.first.context.semester, 1);
    });

    test('grade_analysis computes weighted_rank_v1 / half_up_2 for 5등급 전체',
        () async {
      final repo = FixtureInternalLabRepository();
      final list = await repo.transcriptList();
      final refs = list.map((t) => TranscriptRef(t.id, t.revision)).toList();
      final a = await repo.gradeAnalysis(
        refs: refs,
        subjectGroups: const [],
        asOf: DateTime.utc(2026, 12, 12),
      );
      final overall = a.metrics.firstWhere(
        (m) => m.groupKey == '전체' && m.schemeRevisionId == kScheme5Id,
      );
      // (2*4+3*4+2*4+1*3+3*3) + (1*4+2*4+2*4) = 60 over weight 30 ⇒ 2.00.
      expect(overall.average, 2.00);
      expect(overall.eligibleCount, 8);
      expect(overall.complete, isTrue);
      expect(overall.method, 'weighted_rank_v1');
      expect(overall.rounding, 'half_up_2');
      // 체육(성취도만) is excluded from the rank average, surfaced as a note.
      expect(a.limitations, isNotEmpty);
    });

    test('half-up rounds a repeating average up at 2 decimals', () async {
      final repo = FixtureInternalLabRepository(seed: false);
      final saved = await repo.transcriptSave(
        _save(
          id: 't-round',
          expected: 0,
          requestId: 'r1',
          courses: [
            _course(key: 'c1', label: '국어', group: '국어', credits: 1, rank: 2),
            _course(key: 'c2', label: '수학', group: '수학', credits: 2, rank: 3),
          ],
        ),
      );
      final a = await repo.gradeAnalysis(
        refs: [TranscriptRef(saved.id, saved.revision)],
        subjectGroups: const [],
        asOf: DateTime.utc(2026),
      );
      // (2*1 + 3*2) / 3 = 2.666… ⇒ half_up_2 ⇒ 2.67.
      expect(
        a.metrics.firstWhere((m) => m.groupKey == '전체').average,
        2.67,
      );
    });

    test('expected_revision CAS blocks a stale write', () async {
      final repo = FixtureInternalLabRepository(seed: false);
      await repo.transcriptSave(
        _save(id: 't1', expected: 0, requestId: 'a', courses: [
          _course(key: 'c', label: '국어', group: '국어', credits: 4, rank: 2),
        ]),
      );
      // revision is now 1; saving again with expected 0 must conflict.
      expect(
        () => repo.transcriptSave(
          _save(id: 't1', expected: 0, requestId: 'b', courses: [
            _course(key: 'c', label: '국어', group: '국어', credits: 4, rank: 3),
          ]),
        ),
        throwsA(isA<RevisionConflict>()),
      );
    });

    test('request_id makes a retried save idempotent', () async {
      final repo = FixtureInternalLabRepository(seed: false);
      final input = _save(id: 't1', expected: 0, requestId: 'same', courses: [
        _course(key: 'c', label: '국어', group: '국어', credits: 4, rank: 2),
      ]);
      final a = await repo.transcriptSave(input);
      final b = await repo.transcriptSave(input);
      expect(a.revision, b.revision);
      expect((await repo.transcriptList()).length, 1);
    });

    test('rank outside the scheme bound is rejected (no silent coercion)',
        () async {
      final repo = FixtureInternalLabRepository(seed: false);
      expect(
        () => repo.transcriptSave(
          _save(id: 't1', expected: 0, requestId: 'a', courses: [
            // rank 7 is invalid for the 5등급 scheme.
            _course(key: 'c', label: '국어', group: '국어', credits: 4, rank: 7),
          ]),
        ),
        throwsA(isA<FieldValidationError>()),
      );
    });

    test('9등급 and 5등급 are analysed as separate metrics, never merged',
        () async {
      final repo = FixtureInternalLabRepository(seed: false);
      final saved = await repo.transcriptSave(
        _save(id: 't1', expected: 0, requestId: 'a', courses: [
          _course(key: 'c1', label: '국어', group: '국어', credits: 4, rank: 2),
          _course(
            key: 'c2',
            label: '수학',
            group: '수학',
            credits: 4,
            rank: 8,
            scheme: kScheme9Id,
          ),
        ]),
      );
      final a = await repo.gradeAnalysis(
        refs: [TranscriptRef(saved.id, saved.revision)],
        subjectGroups: const [],
        asOf: DateTime.utc(2026),
      );
      final schemes = a.metrics.map((m) => m.schemeRevisionId).toSet();
      expect(schemes, {kScheme5Id, kScheme9Id});
      expect(
        a.metrics.firstWhere(
          (m) => m.groupKey == '전체' && m.schemeRevisionId == kScheme5Id,
        ).average,
        2.00,
      );
      expect(
        a.metrics.firstWhere(
          (m) => m.groupKey == '전체' && m.schemeRevisionId == kScheme9Id,
        ).average,
        8.00,
      );
    });

    test('partial coverage counts missing rank without inventing a 0', () async {
      final repo = FixtureInternalLabRepository(seed: false);
      final saved = await repo.transcriptSave(
        _save(id: 't1', expected: 0, requestId: 'a', courses: [
          _course(key: 'c1', label: '국어', group: '국어', credits: 4, rank: 2),
          _course(
            key: 'c2',
            label: '수학',
            group: '수학',
            credits: 4,
            rank: 1,
            completion: Completion.notTaken,
          ),
        ]),
      );
      final a = await repo.gradeAnalysis(
        refs: [TranscriptRef(saved.id, saved.revision)],
        subjectGroups: const [],
        asOf: DateTime.utc(2026),
      );
      final overall = a.metrics.firstWhere((m) => m.groupKey == '전체');
      expect(overall.average, 2.00); // only the taken course counts
      expect(overall.notTakenCount, 1);
      expect(overall.eligibleCount, 1);
    });

    test('delete removes a snapshot and is idempotent by request_id', () async {
      final repo = FixtureInternalLabRepository(seed: false);
      final saved = await repo.transcriptSave(
        _save(id: 't1', expected: 0, requestId: 'a', courses: [
          _course(key: 'c', label: '국어', group: '국어', credits: 4, rank: 2),
        ]),
      );
      await repo.transcriptDelete(
        requestId: 'del',
        transcriptId: saved.id,
        expectedRevision: saved.revision,
      );
      expect((await repo.transcriptList()), isEmpty);
      // same request_id again is a no-op (no throw).
      await repo.transcriptDelete(
        requestId: 'del',
        transcriptId: saved.id,
        expectedRevision: saved.revision,
      );
      expect((await repo.transcriptList()), isEmpty);
    });
  });
}
