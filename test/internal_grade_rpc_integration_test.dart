import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/review_grade_repository.dart';
import 'package:uuid/uuid.dart';

void main() {
  const server = String.fromEnvironment('INTERNAL_LAB_REVIEW_SERVER');
  TestWidgetsFlutterBinding.ensureInitialized();
  if (server.isNotEmpty) HttpOverrides.global = null;
  test(
    'Flutter transport executes real isolated SQL CRUD and both scale analyses',
    () async {
      final repository = ReviewGradeRepository(server);
      addTearDown(repository.dispose);
      const uuid = Uuid();
      final ids = <String>[];
      final context = <String, dynamic>{
        'entry_year': 2025,
        'academic_year': 2026,
        'grade': 2,
        'semester': 1,
        'school_office': 'SYNTHETIC',
        'school_code': 'SYNTHETIC-01',
        'curriculum': '2022',
      };
      final values = <String, dynamic>{
        'subject_name': '통합 검수 수학',
        'subject_group': '통합 검수',
        'scheme': 'rank5',
        'credits': 3,
        'rank_grade': 2,
      };
      final id = uuid.v4();
      ids.add(id);
      final request = uuid.v4();
      final created = await repository.save(
        id: id,
        expectedRevision: 0,
        requestId: request,
        context: context,
        values: values,
      );
      expect(created.revision, 1);
      expect(
        (await repository.save(
          id: id,
          expectedRevision: 0,
          requestId: request,
          context: context,
          values: values,
        )).revision,
        1,
      );
      final second = uuid.v4();
      ids.add(second);
      await repository.save(
        id: second,
        expectedRevision: 0,
        requestId: uuid.v4(),
        context: context,
        values: {...values, 'credits': 1, 'rank_grade': 4},
      );
      var metrics = await repository.metrics();
      expect(
        metrics.firstWhere(
          (m) => m['group'] == 'subject:통합 검수' && m['scheme'] == 'rank5',
        )['average'],
        2.5,
      );
      final third = uuid.v4();
      ids.add(third);
      await repository.save(
        id: third,
        expectedRevision: 0,
        requestId: uuid.v4(),
        context: {
          ...context,
          'entry_year': 2024,
          'curriculum': '2015',
          'grade': 3,
        },
        values: {...values, 'scheme': 'rank9', 'rank_grade': 7},
      );
      metrics = await repository.metrics();
      expect(
        metrics.firstWhere(
          (m) => m['group'] == 'subject:통합 검수' && m['scheme'] == 'rank9',
        )['average'],
        7,
      );
      await repository.save(
        id: id,
        expectedRevision: 1,
        requestId: uuid.v4(),
        context: context,
        values: {...values, 'rank_grade': 1},
      );
      await expectLater(
        repository.save(
          id: id,
          expectedRevision: 1,
          requestId: uuid.v4(),
          context: context,
          values: values,
        ),
        throwsStateError,
      );
      final freshClient = ReviewGradeRepository(server);
      addTearDown(freshClient.dispose);
      expect(
        (await freshClient.list())
            .firstWhere((r) => r.id == id)
            .values['rank_grade'],
        1,
      );
      for (final row in (await freshClient.list()).where(
        (r) => ids.contains(r.id),
      )) {
        await freshClient.remove(
          id: row.id,
          expectedRevision: row.revision,
          requestId: uuid.v4(),
        );
      }
      expect(
        (await repository.list()).where((r) => ids.contains(r.id)),
        isEmpty,
      );
    },
    skip: server.isEmpty ? 'Explicit isolated SQL server required' : false,
  );

  test('preview refuses production URLs', () {
    for (final url in [
      'https://example.com',
      'http://example.com',
      'http://user@127.0.0.1',
      'http://localhost/path',
    ]) {
      expect(() => ReviewGradeRepository(url), throwsArgumentError);
    }
  });
}
