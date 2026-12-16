import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_research_import.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
Map<String, dynamic> context({int semester = 1}) => {
  'entry_year': 2025,
  'academic_year': 2026,
  'grade': 2,
  'semester': semester,
  'school_office': 'SYNTHETIC',
  'school_code': 'SYNTHETIC-001',
  'curriculum': '2022',
};
Map<String, dynamic> values({int grade = 2}) => {
  'subject_name': '합성 국어',
  'subject_group': '국어',
  'scheme': 'rank5',
  'credits': 3,
  'rank_grade': grade,
  'achievement': 'A',
  'achievement_distribution': {'A': 20, 'B': 30, 'C': 50},
};
ResearchConfirmedCourse course({
  int grade = 2,
  int semester = 1,
  int key = 10,
}) => ResearchConfirmedCourse.fromReviewedValues(
  courseKey: id(key),
  context: context(semester: semester),
  values: values(grade: grade),
  confirmed: true,
);
final moment = DateTime.utc(2026, 12, 12);
ResearchTranscriptRevision stage(
  ResearchTranscriptStaging s,
  ResearchSubjectLink subject, {
  int request = 20,
  int transcript = 30,
  int source = 40,
  int expected = 0,
  List<ResearchConfirmedCourse>? courses,
}) => s.stage(
  subject: subject,
  transcriptId: id(transcript),
  requestId: id(request),
  expectedRevision: expected,
  sourceSha256: 'a' * 64,
  sourceRevision: id(source),
  engineVersion: 'synthetic-parser-v1',
  confirmedAt: moment,
  publishedOn: DateTime.utc(2026, 7, 1),
  courses: courses ?? [course()],
);

void main() {
  test(
    'explicit participant link is stable across terms and differs by dataset',
    () {
      final s = ResearchTranscriptStaging(datasetId: id(1));
      final a = s.linkSubject(participantKey: id(2));
      final b = s.linkSubject(participantKey: id(2));
      final other = ResearchTranscriptStaging(datasetId: id(3))
          .linkSubject(participantKey: id(2));
      expect(a.subjectId, b.subjectId);
      expect(a.subjectId, isNot(other.subjectId));
      stage(s, a);
      stage(
        s,
        b,
        request: 21,
        transcript: 31,
        source: 41,
        courses: [course(semester: 2)],
      );
      expect(s.current(a).length, 2);
      expect(s.current(a).map((r) => r.courses.single.context['semester']), [
        1,
        2,
      ]);
    },
  );
  test(
    'participant keys cannot be names or email and foreign dataset rejected',
    () {
      final s = ResearchTranscriptStaging(datasetId: id(1));
      expect(() => s.linkSubject(participantKey: '홍길동'), throwsFormatException);
      final other = ResearchTranscriptStaging(datasetId: id(3))
          .linkSubject(participantKey: id(2));
      expect(() => stage(s, other), throwsStateError);
    },
  );
  test(
    'review confirmation and field allowlist reject raw OCR and arbitrary PII',
    () {
      expect(
        () => ResearchConfirmedCourse.fromReviewedValues(
          courseKey: id(10),
          context: context(),
          values: values(),
          confirmed: false,
        ),
        throwsStateError,
      );
      for (final key in [
        'raw_ocr',
        'student_name',
        'email',
        'auth_user_id',
        'reported_mean',
      ]) {
        expect(
          () => ResearchConfirmedCourse.fromReviewedValues(
            courseKey: id(10),
            context: context(),
            values: {...values(), key: 'synthetic-private'},
            confirmed: true,
          ),
          throwsFormatException,
        );
      }
      expect(
        () => ResearchConfirmedCourse.fromReviewedValues(
          courseKey: id(10),
          context: {...context(), 'student_name': 'synthetic'},
          values: values(),
          confirmed: true,
        ),
        throwsFormatException,
      );
    },
  );
  test('deep immutable snapshots survive changes to caller nested data', () {
    final c = context(), v = values();
    final row = ResearchConfirmedCourse.fromReviewedValues(
      courseKey: id(10),
      context: c,
      values: v,
      confirmed: true,
    );
    c['semester'] = 2;
    (v['achievement_distribution'] as Map)['A'] = 90;
    expect(row.context['semester'], 1);
    expect((row.values['achievement_distribution'] as Map)['A'], 20);
    expect(() => row.context['semester'] = 2, throwsUnsupportedError);
    expect(
      () => (row.values['achievement_distribution'] as Map)['A'] = 99,
      throwsUnsupportedError,
    );
    final s = ResearchTranscriptStaging(
      datasetId: id(1),
      clock: () => moment.add(const Duration(days: 1)),
    );
    final a = s.linkSubject(participantKey: id(2));
    final r = stage(s, a, courses: [row]);
    expect(r.recordedAt, moment.add(const Duration(days: 1)));
    expect(r.confirmedAt, moment);
    expect(r.publishedOn, DateTime.utc(2026, 7, 1));
    expect(() => r.courses.clear(), throwsUnsupportedError);
  });
  test(
    'exact request replay returns original revision; changed payload conflicts',
    () {
      final s = ResearchTranscriptStaging(datasetId: id(1));
      final a = s.linkSubject(participantKey: id(2));
      final first = stage(s, a);
      expect(identical(stage(s, a), first), true);
      expect(() => stage(s, a, courses: [course(grade: 3)]), throwsStateError);
      expect(s.history(a).length, 1);
    },
  );
  test('CAS corrections preserve original context and source revision', () {
    final s = ResearchTranscriptStaging(datasetId: id(1));
    final a = s.linkSubject(participantKey: id(2));
    stage(s, a);
    expect(
      () => stage(s, a, request: 21, source: 41, courses: [course(grade: 3)]),
      throwsStateError,
    );
    final second = stage(
      s,
      a,
      request: 21,
      source: 41,
      expected: 1,
      courses: [course(grade: 3, semester: 2)],
    );
    expect(second.revision, 2);
    expect(s.current(a).length, 1);
    expect(s.history(a).map((r) => r.courses.single.context['semester']), [
      1,
      2,
    ]);
    expect(s.history(a).map((r) => r.courses.single.values['rank_grade']), [
      2,
      3,
    ]);
  });
  test('duplicate source revision, mutated source, course identity and relink reject', () {
    final s = ResearchTranscriptStaging(datasetId: id(1));
    final a = s.linkSubject(participantKey: id(2));
    stage(s, a);
    expect(() => stage(s, a, request: 21, transcript: 31), throwsStateError);
    expect(
      () => stage(s, a, request: 21, expected: 1, courses: [course(grade: 3)]),
      throwsStateError,
    );
    expect(
      () => stage(
        s,
        a,
        request: 21,
        source: 41,
        expected: 1,
        courses: [course(), course()],
      ),
      throwsFormatException,
    );
    expect(
      () => stage(
        s,
        s.linkSubject(participantKey: id(3)),
        request: 21,
        source: 41,
        expected: 1,
      ),
      throwsStateError,
    );
  });
  test(
    'erasure removes all revisions and prevents old and new request replay',
    () {
      final s = ResearchTranscriptStaging(datasetId: id(1));
      final a = s.linkSubject(participantKey: id(2));
      stage(s, a);
      s.eraseSubject(a);
      s.eraseSubject(a);
      expect(s.history(a), isEmpty);
      expect(() => stage(s, a), throwsStateError);
      expect(
        () => stage(
          s,
          s.linkSubject(participantKey: id(2)),
          request: 21,
          source: 41,
        ),
        throwsStateError,
      );
      final b = s.linkSubject(participantKey: id(3));
      stage(s, b, request: 22, source: 42, transcript: 32);
      expect(s.current(b).length, 1);
    },
  );
  test(
    'dispose closes staging permanently, not persistent backend storage',
    () {
      final s = ResearchTranscriptStaging(datasetId: id(1));
      final a = s.linkSubject(participantKey: id(2));
      stage(s, a);
      s.dispose();
      expect(() => s.history(a), throwsStateError);
      expect(() => stage(s, a), throwsStateError);
    },
  );
  test('table adapter saves typed values and blank state but no OCR cells', () {
    final row = TranscriptTableRow(
      scheme: 'rank5',
      fields: {
        'subject_name': const TranscriptValue(
          '합성 국어',
          '합성 국어',
          TranscriptValueState.value,
        ),
        'credits': const TranscriptValue('3', 3, TranscriptValueState.value),
        'rank_grade': const TranscriptValue('2', 2, TranscriptValueState.value),
        'raw_score': const TranscriptValue(
          '',
          null,
          TranscriptValueState.blank,
        ),
      },
      source: const [
        TranscriptCell(
          text: 'SYNTHETIC RAW PRIVATE TEXT',
          region: TranscriptRegion(
            page: 0,
            left: 0,
            top: 0,
            right: 1,
            bottom: 1,
          ),
        ),
      ],
    );
    final c = ResearchConfirmedCourse.fromTable(
      courseKey: id(10),
      context: context(),
      row: row,
      confirmed: true,
    );
    expect(c.values['rank_grade'], 2);
    expect((c.values['field_states'] as Map)['raw_score'], 'blank');
    expect(c.values.toString(), isNot(contains('SYNTHETIC RAW')));
    expect(c.sourcePages, [0]);
    expect(
      () => ResearchConfirmedCourse.fromTable(
        courseKey: id(10),
        context: context(),
        row: row,
        confirmed: false,
      ),
      throwsStateError,
    );
  });
  test('ambiguous OCR is never staged even when caller ticks confirmation', () {
    final row = TranscriptTableRow(
      scheme: 'rank5',
      fields: {
        'subject_name': const TranscriptValue(
          '국어',
          '국어',
          TranscriptValueState.value,
        ),
        'rank_grade': const TranscriptValue(
          'O',
          null,
          TranscriptValueState.ambiguous,
        ),
      },
      source: const [],
    );
    expect(
      () => ResearchConfirmedCourse.fromTable(
        courseKey: id(10),
        context: context(),
        row: row,
        confirmed: true,
      ),
      throwsStateError,
    );
  });
  test(
    'source layout warnings cannot bypass review through confirmed flag',
    () {
      final row = TranscriptTableRow(
        scheme: 'rank5',
        fields: {
          'subject_name': const TranscriptValue(
            '국어',
            '국어',
            TranscriptValueState.value,
          ),
          'rank_grade': const TranscriptValue(
            '2',
            2,
            TranscriptValueState.value,
          ),
        },
        source: const [
          TranscriptCell(
            text: 'SYNTHETIC',
            region: TranscriptRegion(
              page: 0,
              left: 0,
              top: 0,
              right: 1,
              bottom: 1,
            ),
          ),
        ],
        issues: const ['REVIEW:LOW_CONFIDENCE'],
      );
      expect(
        () => ResearchConfirmedCourse.fromTable(
          courseKey: id(10),
          context: context(),
          row: row,
          confirmed: true,
        ),
        throwsStateError,
      );
      final checked = row.withEdits({}, sourceConfirmed: true);
      expect(
        ResearchConfirmedCourse.fromTable(
          courseKey: id(10),
          context: context(),
          row: checked,
          confirmed: true,
        ).values['rank_grade'],
        2,
      );
    },
  );
  test('typed allowlist rejects nested metadata disguised as subject and inconsistent states', () {
    expect(
      () => ResearchConfirmedCourse.fromReviewedValues(
        courseKey: id(10),
        context: context(),
        values: {
          ...values(),
          'subject_group': {'name': 'synthetic-private'},
        },
        confirmed: true,
      ),
      throwsFormatException,
    );
    expect(
      () => ResearchConfirmedCourse.fromReviewedValues(
        courseKey: id(10),
        context: context(),
        values: {
          ...values(),
          'field_states': {'rank_grade': 'blank'},
        },
        confirmed: true,
      ),
      throwsFormatException,
    );
  });
  test('table import without original geometry cannot be source-confirmed', () {
    final row = TranscriptTableRow(
      scheme: 'rank5',
      fields: {
        'subject_name': const TranscriptValue(
          '국어',
          '국어',
          TranscriptValueState.value,
        ),
        'rank_grade': const TranscriptValue('2', 2, TranscriptValueState.value),
      },
      source: const [],
    );
    expect(
      () => ResearchConfirmedCourse.fromTable(
        courseKey: id(10),
        context: context(),
        row: row,
        confirmed: true,
      ),
      throwsStateError,
    );
  });
}
