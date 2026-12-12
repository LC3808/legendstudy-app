import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

void main() {
  final context = <String, dynamic>{
    'entry_year': 2025,
    'academic_year': 2026,
    'grade': 2,
    'semester': 1,
    'school_office': 'TEST',
    'school_code': 'SYNTHETIC',
    'curriculum': '2022',
  };
  final values = <String, dynamic>{
    'subject_name': '수학',
    'subject_group': '수학',
    'scheme': 'rank5',
    'credits': 3.5,
    'rank_grade': 2,
    'raw_score': null,
  };
  test('half-up decimal parity with PostgreSQL', () async {
    final r = MemoryGradeRepository('fixture');
    await r.save(
      id: 'r1',
      expectedRevision: 0,
      requestId: 'r1',
      context: context,
      values: {...values, 'credits': 7, 'rank_grade': 1},
    );
    await r.save(
      id: 'r2',
      expectedRevision: 0,
      requestId: 'r2',
      context: context,
      values: {...values, 'credits': 1, 'rank_grade': 2},
    );
    expect(
      (await r.metrics()).firstWhere((m) => m['group'] == 'overall')['average'],
      1.13,
    );
  });
  test('weighted decimal, null, separate schemes and achievement', () async {
    final r = MemoryGradeRepository('fixture');
    await r.save(
      id: 'a',
      expectedRevision: 0,
      requestId: '1',
      context: context,
      values: values,
    );
    await r.save(
      id: 'b',
      expectedRevision: 0,
      requestId: '2',
      context: context,
      values: {...values, 'credits': 1.5, 'rank_grade': 3},
    );
    await r.save(
      id: 'c',
      expectedRevision: 0,
      requestId: '3',
      context: {...context, 'entry_year': 2024, 'curriculum': '2015'},
      values: {...values, 'scheme': 'rank9', 'rank_grade': 7},
    );
    await r.save(
      id: 'd',
      expectedRevision: 0,
      requestId: '4',
      context: context,
      values: {
        ...values,
        'scheme': 'achievement',
        'recording_context': {'exception_evidence': '합성 융합선택 fixture'},
        'rank_grade': null,
        'achievement': 'A',
      },
    );
    final m = await r.metrics();
    expect(
      m.firstWhere(
        (x) => x['scheme'] == 'rank5' && x['group'] == 'overall',
      )['average'],
      2.3,
    );
    expect(
      m.firstWhere(
        (x) => x['scheme'] == 'rank9' && x['group'] == 'overall',
      )['average'],
      7,
    );
    expect(
      m.firstWhere(
        (x) => x['scheme'] == 'achievement' && x['group'] == 'overall',
      )['average'],
      null,
    );
  });
  test(
    'revision conflict, request binding, deletion and owner isolation',
    () async {
      final a = MemoryGradeRepository('a'), b = MemoryGradeRepository('b');
      final first = await a.save(
        id: 'a',
        expectedRevision: 0,
        requestId: '1',
        context: context,
        values: values,
      );
      expect(
        (await a.save(
          id: 'a',
          expectedRevision: 0,
          requestId: '1',
          context: context,
          values: values,
        )).revision,
        first.revision,
      );
      await expectLater(
        a.save(
          id: 'a',
          expectedRevision: 0,
          requestId: '2',
          context: context,
          values: values,
        ),
        throwsStateError,
      );
      expect(await b.list(), isEmpty);
      await a.remove(id: 'a', expectedRevision: 1, requestId: '3');
      expect(await a.list(), isEmpty);
      await expectLater(
        a.save(
          id: 'a',
          expectedRevision: 0,
          requestId: '1',
          context: context,
          values: values,
        ),
        throwsStateError,
      );
      await expectLater(
        a.save(
          id: 'a',
          expectedRevision: 0,
          requestId: '4',
          context: context,
          values: values,
        ),
        throwsStateError,
      );
    },
  );
  test(
    'invalid scale, decimal precision, cohort, career, missing remain null',
    () {
      for (final v in [
        {...values, 'rank_grade': 6},
        {...values, 'credits': 1.111},
        {...values, 'scheme': 'achievement'},
        {
          ...values,
          'achievement_distribution': {
            'A': 40,
            'B': 40,
            'C': 0,
            'D': 0,
            'E': 0,
          },
        },
      ]) {
        expect(() => validateGrade(context, v), throwsFormatException);
      }
      expect(
        () => validateGrade({...context, 'entry_year': 2024}, values),
        throwsFormatException,
      );
      expect(
        () => validateGrade(
          {...context, 'entry_year': 2024, 'curriculum': '2015'},
          {...values, 'scheme': 'rank9', 'category': 'career'},
        ),
        throwsFormatException,
      );
      validateGrade(context, {...values, 'credits': null, 'rank_grade': null});
    },
  );
}
