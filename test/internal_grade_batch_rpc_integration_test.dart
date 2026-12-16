import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/review_grade_repository.dart';
import 'package:uuid/uuid.dart';

void main() {
  const server = String.fromEnvironment('INTERNAL_LAB_REVIEW_SERVER');
  TestWidgetsFlutterBinding.ensureInitialized();
  if (server.isNotEmpty) HttpOverrides.global = null;
  test(
    'real SQL batch and draft transport: atomicity, idempotency and delete',
    () async {
      final repo = ReviewGradeRepository(server);
      addTearDown(repo.dispose);
      const uuid = Uuid();
      final ids = [uuid.v4(), uuid.v4()];
      const c = <String, dynamic>{
        'entry_year': 2025,
        'academic_year': 2026,
        'grade': 2,
        'semester': 1,
        'school_office': 'SYNTHETIC',
        'school_code': 'SYNTHETIC-01',
        'curriculum': '2022',
      };
      final items = [
        for (var n = 0; n < 2; n++)
          GradeSaveInput(
            id: ids[n],
            expectedRevision: 0,
            context: c,
            values: {
              'subject_name': '합성 batch $n',
              'subject_group': '통합 배치',
              'scheme': 'rank5',
              'rank_grade': n + 1,
              'credits': 3,
            },
          ),
      ];
      var draft = await repo.getDraft();
      final payload = {
        'version': 1,
        'context': c,
        'rows': items
            .map(
              (i) => {'id': i.id, 'expected_revision': 0, 'values': i.values},
            )
            .toList(),
      };
      final dr = uuid.v4();
      draft = await repo.saveDraft(
        expectedRevision: draft.revision,
        requestId: dr,
        payload: payload,
      );
      expect(draft.payload!['rows'], hasLength(2));
      final read = await repo.getDraft();
      expect(read.revision, draft.revision);
      await expectLater(
        repo.saveBatch(
          requestId: uuid.v4(),
          items: [
            items[0],
            GradeSaveInput(
              id: ids[1],
              expectedRevision: 0,
              context: c,
              values: {...items[1].values, 'rank_grade': 9},
            ),
          ],
        ),
        throwsStateError,
      );
      expect((await repo.list()).where((r) => ids.contains(r.id)), isEmpty);
      final request = uuid.v4();
      final created = await repo.saveBatch(requestId: request, items: items);
      expect(created.map((r) => r.revision), [1, 1]);
      expect(
        (await repo.saveBatch(
          requestId: request,
          items: items,
        )).map((r) => r.id),
        ids,
      );
      final metrics = await repo.metrics();
      expect(
        metrics.firstWhere((m) => m['group'] == 'subject:통합 배치')['average'],
        1.5,
      );
      draft = await repo.removeDraft(
        expectedRevision: draft.revision,
        requestId: uuid.v4(),
      );
      expect(draft.payload, isNull);
      for (final row in created) {
        await repo.remove(
          id: row.id,
          expectedRevision: row.revision,
          requestId: uuid.v4(),
        );
      }
      await expectLater(
        repo.saveBatch(requestId: request, items: items),
        throwsStateError,
      );
    },
    skip: server.isEmpty
        ? 'Explicit isolated synthetic SQL server required'
        : false,
  );
}
