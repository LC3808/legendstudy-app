// Explicit, clearly-labelled example data for the 내신 LAB 검수판 (preview build)
// and widget tests. NEVER compiled into the production entry (gated by
// `kInternalLabPreview`), and surfaced under a visible '예시 데이터 (검수용)' banner
// so it is never mistaken for a real student record. No real student values.

import '../domain/models.dart';
import '../domain/scheme.dart';

// Stable fixture identifiers (uuid-shaped) so saved/analysed rows round-trip.
const String kScheme5Id = '00000000-0000-4000-8000-000000000005';
const String kScheme9Id = '00000000-0000-4000-8000-000000000009';
const String kSchemeAchvId = '00000000-0000-4000-8000-00000000000c';
const String kSchemePassId = '00000000-0000-4000-8000-00000000000f';
const String kCurriculum2022 = '00000000-0000-4000-8000-000000002022';
const String kCurriculum2015 = '00000000-0000-4000-8000-000000002015';

/// Resolved schemes the fixture backend exposes.
const List<GradeScheme> kFixtureSchemes = [
  GradeScheme(
    revisionId: kScheme5Id,
    key: SchemeKey.rank5,
    label: '5등급',
    rankMax: 5,
    achievementLevels: achievementA2E,
    requiresStdDev: false,
    allowsRawScore: true,
    allowsRank: true,
  ),
  GradeScheme(
    revisionId: kScheme9Id,
    key: SchemeKey.rank9,
    label: '9등급',
    rankMax: 9,
    achievementLevels: achievementA2E,
    requiresStdDev: true,
    allowsRawScore: true,
    allowsRank: true,
  ),
  GradeScheme(
    revisionId: kSchemeAchvId,
    key: SchemeKey.achievement,
    label: '성취도(A–C)',
    rankMax: null,
    achievementLevels: achievementA2C,
    requiresStdDev: false,
    allowsRawScore: false,
    allowsRank: false,
  ),
  GradeScheme(
    revisionId: kSchemePassId,
    key: SchemeKey.pass,
    label: '이수(P)',
    rankMax: null,
    achievementLevels: <String>[],
    requiresStdDev: false,
    allowsRawScore: false,
    allowsRank: false,
  ),
];

GradeScheme fixtureScheme(String revisionId) => kFixtureSchemes.firstWhere(
  (s) => s.revisionId == revisionId,
  orElse: () => kFixtureSchemes.first,
);

/// One subject catalog row + its 교과(group) label.
class _Subject {
  const _Subject(this.id, this.label, this.group);
  final String id;
  final String label;
  final String group;
}

const List<_Subject> _subjects = [
  _Subject('11111111-0000-4000-8000-000000000001', '공통국어1', '국어'),
  _Subject('11111111-0000-4000-8000-000000000002', '공통수학1', '수학'),
  _Subject('11111111-0000-4000-8000-000000000003', '공통영어1', '영어'),
  _Subject('11111111-0000-4000-8000-000000000004', '한국사1', '한국사'),
  _Subject('11111111-0000-4000-8000-000000000005', '통합사회1', '사회'),
  _Subject('11111111-0000-4000-8000-000000000006', '통합과학1', '과학'),
  _Subject('11111111-0000-4000-8000-000000000007', '과학탐구실험1', '과학'),
  _Subject('11111111-0000-4000-8000-000000000008', '체육', '체육'),
  _Subject('11111111-0000-4000-8000-000000000009', '음악', '예술'),
  _Subject('11111111-0000-4000-8000-00000000000a', '공통국어2', '국어'),
  _Subject('11111111-0000-4000-8000-00000000000b', '공통수학2', '수학'),
  _Subject('11111111-0000-4000-8000-00000000000c', '공통영어2', '영어'),
];

List<CatalogItem> fixtureSubjects(String? query) {
  final q = (query ?? '').trim();
  return _subjects
      .where((s) => q.isEmpty || s.label.contains(q))
      .map(
        (s) => CatalogItem(id: s.id, label: s.label, state: 'published'),
      )
      .toList();
}

String? fixtureSubjectGroup(String subjectLabel) {
  for (final s in _subjects) {
    if (s.label == subjectLabel) return s.group;
  }
  return null;
}

RecordingContext _rc(int year, String category) => RecordingContext(
  academicYear: year,
  category: category,
  delivery: 'regular',
  documentKind: 'manual',
);

CourseFacts _rankCourse({
  required String key,
  required String label,
  required String group,
  required String category,
  required double credits,
  required int rank,
  required String achievement,
  required int year,
}) => CourseFacts(
  courseKey: key,
  subjectLabel: label,
  schemeRevisionId: kScheme5Id,
  weightKind: WeightKind.credits,
  weight: credits,
  rankGrade: rank,
  achievement: achievement,
  completion: Completion.completed,
  subjectGroupLabel: group,
  categoryLabel: category,
  recordingContext: _rc(year, category),
);

/// Two example semesters (2025 입학 cohort, 5등급) for the 검수판.
List<Transcript> seedTranscripts() {
  final now = DateTime.utc(2026, 12, 12, 3);
  return [
    Transcript(
      id: '22222222-0000-4000-8000-000000000001',
      revision: 1,
      context: const GradeContext(
        contextKey: '33333333-0000-4000-8000-000000000001',
        entryYear: 2025,
        academicYear: 2025,
        grade: 1,
        semester: 1,
        officeCode: 'B10',
        schoolCode: 'EXAMPLE',
        schoolNameSnapshot: '예시 고등학교',
        curriculumId: kCurriculum2022,
      ),
      courses: [
        _rankCourse(key: '44444444-0000-4000-8000-000000000001', label: '공통국어1', group: '국어', category: 'common', credits: 4, rank: 2, achievement: 'A', year: 2025),
        _rankCourse(key: '44444444-0000-4000-8000-000000000002', label: '공통수학1', group: '수학', category: 'common', credits: 4, rank: 3, achievement: 'B', year: 2025),
        _rankCourse(key: '44444444-0000-4000-8000-000000000003', label: '공통영어1', group: '영어', category: 'common', credits: 4, rank: 2, achievement: 'A', year: 2025),
        _rankCourse(key: '44444444-0000-4000-8000-000000000004', label: '통합사회1', group: '사회', category: 'common', credits: 3, rank: 1, achievement: 'A', year: 2025),
        _rankCourse(key: '44444444-0000-4000-8000-000000000005', label: '통합과학1', group: '과학', category: 'common', credits: 3, rank: 3, achievement: 'B', year: 2025),
        // 체육: 성취도만(A–C), 석차 미산출.
        CourseFacts(
          courseKey: '44444444-0000-4000-8000-000000000006',
          subjectLabel: '체육',
          schemeRevisionId: kSchemeAchvId,
          weightKind: WeightKind.credits,
          weight: 2,
          achievement: 'A',
          completion: Completion.completed,
          subjectGroupLabel: '체육',
          categoryLabel: 'general',
          recordingContext: _rc(2025, 'general'),
        ),
      ],
      sourceKind: SourceKind.manual,
      verification: 'self_reported',
      confirmedAt: now,
      recordedAt: now,
      coverage: Coverage.complete,
    ),
    Transcript(
      id: '22222222-0000-4000-8000-000000000002',
      revision: 1,
      context: const GradeContext(
        contextKey: '33333333-0000-4000-8000-000000000002',
        entryYear: 2025,
        academicYear: 2025,
        grade: 1,
        semester: 2,
        officeCode: 'B10',
        schoolCode: 'EXAMPLE',
        schoolNameSnapshot: '예시 고등학교',
        curriculumId: kCurriculum2022,
      ),
      courses: [
        _rankCourse(key: '44444444-0000-4000-8000-000000000011', label: '공통국어2', group: '국어', category: 'common', credits: 4, rank: 1, achievement: 'A', year: 2025),
        _rankCourse(key: '44444444-0000-4000-8000-000000000012', label: '공통수학2', group: '수학', category: 'common', credits: 4, rank: 2, achievement: 'A', year: 2025),
        _rankCourse(key: '44444444-0000-4000-8000-000000000013', label: '공통영어2', group: '영어', category: 'common', credits: 4, rank: 2, achievement: 'A', year: 2025),
      ],
      sourceKind: SourceKind.manual,
      verification: 'self_reported',
      confirmedAt: now,
      recordedAt: now,
      coverage: Coverage.partial,
    ),
  ];
}
