import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

void main() {
  final c = <String, dynamic>{
    'entry_year': 2025,
    'academic_year': 2026,
    'grade': 2,
    'semester': 1,
    'school_office': 'SYNTHETIC',
    'school_code': 'SYNTHETIC-01',
    'curriculum': '2022',
  };
  final v = <String, dynamic>{
    'subject_name': '합성 수학',
    'subject_group': '수학',
    'scheme': 'rank5',
    'credits': 3,
    'rank_grade': 2,
  };
  test(
    'five bins rounded to 99.9 accepted; partial marked by server not filled',
    () {
      validateGrade(c, {
        ...v,
        'achievement_distribution': {
          'A': 20.1,
          'B': 20.1,
          'C': 20.1,
          'D': 20.1,
          'E': 19.5,
        },
      });
      validateGrade(c, {
        ...v,
        'achievement_distribution': {'A': 40.0},
      });
      expect(
        () => validateGrade(c, {
          ...v,
          'achievement_distribution': {
            'A': 20,
            'B': 20,
            'C': 20,
            'D': 20,
            'E': 19,
          },
        }),
        throwsFormatException,
      );
    },
  );
  test('P is a completion mark, never an achievement or rank', () {
    validateGrade(c, {
      'subject_name': '합성 교양',
      'scheme': 'pass',
      'credits': 1,
      'completion_mark': 'P',
    });
    expect(
      () => validateGrade(c, {...v, 'achievement': 'P'}),
      throwsFormatException,
    );
    expect(
      () => validateGrade(c, {...v, 'completion_mark': 'P'}),
      throwsFormatException,
    );
  });
  test('AC omits raw/distribution, AE requires source exception evidence', () {
    validateGrade(c, {
      'subject_name': '합성 체육',
      'scheme': 'achievement',
      'course_profile': 'achievement_ac',
      'credits': 2,
      'achievement': 'A',
    });
    expect(
      () => validateGrade(c, {
        'subject_name': '합성 융합',
        'scheme': 'achievement',
        'achievement': 'A',
      }),
      throwsFormatException,
    );
    validateGrade(c, {
      'subject_name': '합성 융합',
      'scheme': 'achievement',
      'achievement': 'A',
      'recording_context': {'exception_evidence': '합성 지정 융합 과목'},
    });
  });
  test('zero earned credits is preserved while weight must be positive', () {
    validateGrade(c, {...v, 'earned_credits': 0, 'raw_score': 0});
    expect(() => validateGrade(c, {...v, 'credits': 0}), throwsFormatException);
    expect(
      () => validateGrade(c, {...v, 'earned_credits': 4}),
      throwsFormatException,
    );
  });
  test(
    'recording year and delivery are explicit not inferred from current date',
    () {
      validateGrade({...c, 'academic_year': 2027}, v);
      expect(
        () => validateGrade(c, {
          ...v,
          'recording_context': {'record_academic_year': 2025},
        }),
        throwsFormatException,
      );
      expect(
        () => validateGrade(c, {
          ...v,
          'recording_context': {
            'delivery': 'joint',
            'exception_evidence': '합성 공동교육',
          },
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'memory snapshots deep immutable and retry ignores map key order',
    () async {
      final repo = MemoryGradeRepository('fixture');
      final values = {
        ...v,
        'achievement_distribution': <String, dynamic>{'A': 40.0},
      };
      final row = await repo.save(
        id: 'a',
        expectedRevision: 0,
        requestId: 'r',
        context: c,
        values: values,
      );
      (values['achievement_distribution'] as Map)['A'] = 90;
      expect((row.values['achievement_distribution'] as Map)['A'], 40);
      expect(
        () => (row.values['achievement_distribution'] as Map)['A'] = 10,
        throwsUnsupportedError,
      );
      final reordered = Map<String, dynamic>.fromEntries(
        c.entries.toList().reversed,
      );
      expect(
        (await repo.save(
          id: 'a',
          expectedRevision: 0,
          requestId: 'r',
          context: reordered,
          values: {
            ...v,
            'achievement_distribution': {'A': 40.0},
          },
        )).revision,
        1,
      );
    },
  );
  test(
    'term cannot change in-place and replacement metrics exclude prior row',
    () async {
      final repo = MemoryGradeRepository('fixture');
      await repo.save(
        id: '10000000-0000-0000-0000-000000000001',
        expectedRevision: 0,
        requestId: 'r',
        context: c,
        values: v,
      );
      await expectLater(
        repo.save(
          id: '10000000-0000-0000-0000-000000000001',
          expectedRevision: 1,
          requestId: 'x',
          context: {...c, 'semester': 2},
          values: v,
        ),
        throwsStateError,
      );
      await repo.save(
        id: '10000000-0000-0000-0000-000000000002',
        expectedRevision: 0,
        requestId: 's',
        context: {...c, 'semester': 2},
        values: {
          ...v,
          'rank_grade': 1,
          'completion_status': 'retaken',
          'replaces_course_key': '10000000-0000-0000-0000-000000000001',
        },
      );
      expect(
        (await repo.metrics()).firstWhere(
          (m) => m['group'] == 'overall',
        )['average'],
        1,
      );
      await expectLater(
        repo.save(
          id: '10000000-0000-0000-0000-000000000001',
          expectedRevision: 1,
          requestId: 't',
          context: c,
          values: {
            ...v,
            'completion_status': 'retaken',
            'replaces_course_key': '10000000-0000-0000-0000-000000000002',
          },
        ),
        throwsStateError,
      );
    },
  );
  test(
    'replacement UUID normalization, reverse scope and subject delimiter',
    () async {
      final repo = MemoryGradeRepository('fixture');
      const a = 'aaaaaaaa-0000-0000-0000-000000000001';
      const b = 'bbbbbbbb-0000-0000-0000-000000000002';
      await repo.save(
        id: a,
        expectedRevision: 0,
        requestId: 'a',
        context: c,
        values: v,
      );
      final replacement = await repo.save(
        id: b,
        expectedRevision: 0,
        requestId: 'b',
        context: c,
        values: {
          ...v,
          'subject_group': '교과|별칭',
          'completion_status': 'retaken',
          'replaces_course_key': a.toUpperCase(),
        },
      );
      expect(replacement.values['replaces_course_key'], a);
      expect(replacement.values['assessment_scheme_revision'], 2);
      expect(
        (await repo.metrics()).any((m) => m['group'] == 'subject:교과|별칭'),
        isTrue,
      );
      await expectLater(
        repo.save(
          id: a,
          expectedRevision: 1,
          requestId: 'c',
          context: {...c, 'curriculum': '2015', 'entry_year': 2024},
          values: {...v, 'scheme': 'rank9'},
        ),
        throwsStateError,
      );
    },
  );
  test('not taken differs from zero and noncompleted not averaged', () {
    validateGrade(c, {
      'subject_name': '합성 미수강',
      'scheme': 'rank5',
      'completion_status': 'not_taken',
    });
    expect(
      () => validateGrade(c, {...v, 'completion_status': 'not_taken'}),
      throwsFormatException,
    );
    final metrics = gradeMetrics([
      GradeCourse(
        id: 'a',
        revision: 1,
        context: c,
        values: {...v, 'completion_status': 'not_completed'},
      ),
    ]);
    expect(metrics, isEmpty);
  });
}
