import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/review_grade_repository.dart';

const academic = <String, dynamic>{
  'entry_year': 2025,
  'academic_year': 2026,
  'grade': 2,
  'semester': 1,
  'school_office': 'SYNTHETIC',
  'school_code': 'SYNTHETIC',
  'curriculum': '2022',
};
const facts = <String, dynamic>{
  'subject_name': '합성 수학',
  'scheme': 'rank5',
  'credits': 3,
  'rank_grade': 2,
};
GradeCourse row(
  String id,
  Map<String, dynamic> context,
  Map<String, dynamic> values,
) => GradeCourse(id: id, revision: 1, context: context, values: values);
void main() {
  test(
    'decimal validation rejects sub-cent values instead of epsilon rounding',
    () {
      for (final value in [1e-10, 3.0000000001, 0.1 + 0.2]) {
        expect(
          () => validateGrade(academic, {...facts, 'credits': value}),
          throwsFormatException,
        );
      }
      validateGrade(academic, {...facts, 'credits': 0.3});
      validateGrade(academic, {...facts, 'credits': 3.0});
    },
  );
  test('typed draft byte limit includes PostgreSQL JSONB separators', () {
    final payload = <String, dynamic>{
      'version': 1,
      'context': <String, dynamic>{},
      'rows': [
        for (var i = 0; i < 100; i++)
          {
            'id': '00000000-0000-0000-0000-${i.toString().padLeft(12, '0')}',
            'expected_revision': 0,
            'values': {
              'subject_name': List.filled(100, 'a').join(),
              'recording_context': {
                'notes': List.filled(945, 'n').join(),
                'exception_evidence': List.filled(100, 'e').join(),
              },
            },
          },
      ],
    };
    expect(utf8.encode(jsonEncode(payload)).length, 129935);
    expect(() => validateGradeDraft(payload), throwsFormatException);
  });
  test('term order follows academic year and semester before grade', () {
    final metrics = gradeMetrics([
      row(
        'first',
        {...academic, 'grade': 3, 'semester': 1},
        {...facts, 'rank_grade': 4},
      ),
      row(
        'second',
        {...academic, 'grade': 2, 'semester': 2},
        {...facts, 'rank_grade': 2},
      ),
    ]);
    final overall = metrics.firstWhere((m) => m['group'] == 'overall');
    expect((overall['latest_term'] as Map)['semester'], 2);
    expect(overall['change'], -2);
  });
  test('nonrank term comparison remains absent and credit sums are exact', () {
    final metrics = gradeMetrics([
      row('one', academic, {
        'subject_name': '합성 교양',
        'scheme': 'pass',
        'credits': 0.1,
      }),
      row('two', academic, {
        'subject_name': '합성 교양2',
        'scheme': 'pass',
        'credits': 0.2,
      }),
    ]);
    final overall = metrics.firstWhere((m) => m['group'] == 'overall');
    expect(overall['latest_term'], isNull);
    expect(overall['prior_term'], isNull);
    expect(overall['change'], isNull);
    expect(overall['credits'], 0.3);
  });
  test(
    'UUID case in single save and delete matches PostgreSQL identity',
    () async {
      final repo = MemoryGradeRepository('synthetic');
      const id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
      const request = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
      final first = await repo.save(
        id: id.toUpperCase(),
        expectedRevision: 0,
        requestId: request.toUpperCase(),
        context: academic,
        values: facts,
      );
      final retry = await repo.save(
        id: id,
        expectedRevision: 0,
        requestId: request,
        context: academic,
        values: facts,
      );
      expect(first.id, id);
      expect(retry.revision, 1);
      await repo.remove(
        id: id.toUpperCase(),
        expectedRevision: 1,
        requestId: 'delete',
      );
      expect(await repo.list(), isEmpty);
    },
  );
  test(
    'numeric integer academic context normalizes before metric grouping',
    () async {
      final repo = MemoryGradeRepository('synthetic');
      final saved = await repo.save(
        id: 'numeric',
        expectedRevision: 0,
        requestId: 'one',
        context: {
          ...academic,
          'entry_year': 2025.0,
          'academic_year': 2026.0,
          'grade': 2.0,
          'semester': 1.0,
        },
        values: facts,
      );
      expect(saved.context['academic_year'], isA<int>());
      expect(
        (saved.values['recording_context'] as Map)['record_academic_year'],
        isA<int>(),
      );
      expect(
        (await repo.metrics()).any((r) => r['group'] == 'term:2026:2:1'),
        isTrue,
      );
    },
  );
  test(
    'disposed preview cannot expose previously held grades or draft',
    () async {
      final repo = MemoryGradeRepository('synthetic');
      await repo.save(
        id: 'a',
        expectedRevision: 0,
        requestId: 'one',
        context: academic,
        values: facts,
      );
      repo.dispose();
      await expectLater(repo.list(), throwsStateError);
      await expectLater(repo.getDraft(), throwsStateError);
      await expectLater(repo.metrics(), throwsStateError);
      await expectLater(
        repo.save(
          id: 'b',
          expectedRevision: 0,
          requestId: 'two',
          context: academic,
          values: facts,
        ),
        throwsStateError,
      );
    },
  );
  test('review transport refuses redirects to a different endpoint', () async {
    var calls = 0;
    final repo = ReviewGradeRepository(
      'http://127.0.0.1:8766',
      client: MockClient((request) async {
        calls++;
        expect(request.followRedirects, isFalse);
        return http.Response(
          '',
          307,
          headers: {'location': 'https://example.invalid/private'},
        );
      }),
    );
    addTearDown(repo.dispose);
    await expectLater(
      repo.list(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'REVIEW_SERVER_REDIRECT',
        ),
      ),
    );
    expect(calls, 1);
  });
  test('review disposal drops a delayed draft response', () async {
    final response = Completer<http.Response>();
    final repo = ReviewGradeRepository(
      'http://127.0.0.1:8766',
      client: MockClient((_) => response.future),
    );
    final pending = repo.getDraft();
    repo.dispose();
    response.complete(
      http.Response('{"revision":1,"payload":null,"updated_at":null}', 200),
    );
    await expectLater(pending, throwsStateError);
  });
}
