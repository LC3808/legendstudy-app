import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';

const context = <String, dynamic>{
  'entry_year': 2025,
  'academic_year': 2025,
  'grade': 1,
  'semester': 1,
  'school_office': 'SYNTHETIC',
  'school_code': 'SYNTHETIC-01',
  'curriculum': '2022',
};
GradeSaveInput item(String id, {int grade = 2, int revision = 0}) =>
    GradeSaveInput(
      id: id == 'a'
          ? '00000000-0000-0000-0000-000000000011'
          : id == 'b'
          ? '00000000-0000-0000-0000-000000000012'
          : id,
      expectedRevision: revision,
      context: context,
      values: {
        'subject_name': '합성 과목',
        'subject_group': '국어',
        'scheme': 'rank5',
        'rank_grade': grade,
        'credits': 3,
      },
    );
void main() {
  test(
    'batch is all or nothing; changed request payload cannot replay',
    () async {
      final repo = MemoryGradeRepository('synthetic');
      await expectLater(
        repo.saveBatch(
          requestId: 'one',
          items: [item('a'), item('b', grade: 9)],
        ),
        throwsFormatException,
      );
      expect(await repo.list(), isEmpty);
      final saved = await repo.saveBatch(
        requestId: 'one',
        items: [item('a'), item('b', grade: 3)],
      );
      expect(saved.map((e) => e.revision), [1, 1]);
      expect(
        (await repo.saveBatch(
          requestId: 'one',
          items: [item('a'), item('b', grade: 3)],
        )).map((e) => e.revision),
        [1, 1],
      );
      await expectLater(
        repo.saveBatch(requestId: 'one', items: [item('a', grade: 1)]),
        throwsStateError,
      );
      await expectLater(
        repo.saveBatch(
          requestId: 'two',
          items: [item('a', revision: 1, grade: 1), item('b')],
        ),
        throwsStateError,
      );
      expect((await repo.list()).first.values['rank_grade'], 2);
    },
  );
  test('deleted batch receipt cannot resurrect a grade', () async {
    final repo = MemoryGradeRepository('synthetic');
    await repo.saveBatch(requestId: 'one', items: [item('a'), item('b')]);
    await repo.remove(
      id: '00000000-0000-0000-0000-000000000011',
      expectedRevision: 1,
      requestId: 'delete',
    );
    await expectLater(
      repo.saveBatch(requestId: 'one', items: [item('a'), item('b')]),
      throwsStateError,
    );
    expect((await repo.list()).map((r) => r.id), [
      '00000000-0000-0000-0000-000000000012',
    ]);
  });
  test(
    'draft CAS, privacy allowlist and stale replay after deletion',
    () async {
      final repo = MemoryGradeRepository('synthetic');
      final payload = {
        'version': 1,
        'context': context,
        'rows': [
          {
            'id': '00000000-0000-0000-0000-000000000010',
            'expected_revision': 0,
            'values': {'subject_name': '합성 국어'},
          },
        ],
      };
      expect((await repo.getDraft()).revision, 0);
      final draft = await repo.saveDraft(
        expectedRevision: 0,
        requestId: 'd1',
        payload: payload,
      );
      expect(draft.revision, 1);
      await expectLater(
        repo.saveDraft(expectedRevision: 0, requestId: 'd2', payload: payload),
        throwsStateError,
      );
      await expectLater(
        repo.saveDraft(
          expectedRevision: 1,
          requestId: 'd3',
          payload: {...payload, 'source_image': 'private'},
        ),
        throwsFormatException,
      );
      expect(
        (await repo.removeDraft(expectedRevision: 1, requestId: 'd4')).payload,
        isNull,
      );
      await expectLater(
        repo.saveDraft(expectedRevision: 0, requestId: 'd1', payload: payload),
        throwsStateError,
      );
      expect(await repo.list(), isEmpty);
    },
  );
  final now = DateTime.utc(2026, 12, 12, 9).millisecondsSinceEpoch;
  StudyRecord record(
    String id,
    int offset,
    int minutes, {
    String subject = '국어',
  }) => StudyRecord(
    id: id,
    startedMs: now + offset * 60000,
    endedMs: now + (offset + minutes) * 60000,
    segments: [ActiveSegment(0, minutes * 60000)],
    subject: subject,
  );
  test('study source duplicate and overlapping time is counted once', () {
    final a = record('a', -120, 60);
    final b = record('b', -90, 60, subject: '수학');
    final snapshot = learningInsight([a, a, b], now);
    expect(snapshot.totalMs, 90 * 60000);
    expect(snapshot.recordCount, 2);
    expect(
      snapshot.subjectMs.values.fold<int>(0, (a, b) => a + b),
      snapshot.totalMs,
    );
    expect(snapshot.source, 'study_sessions');
    expect(snapshot.expiresAtMs, now + 300000);
  });
  test('future sessions and conflicting duplicate facts are excluded', () {
    final snapshot = learningInsight([
      record('a', -120, 60),
      record('a', -120, 30),
      record('future', 1, 10),
    ], now);
    expect(
      learningInsight([
        record('same', -120, 60),
        record('same', 1, 10),
      ], now).hasRecords,
      isFalse,
    );
    expect(snapshot.hasRecords, isFalse);
    expect(snapshot.totalMs, 0);
    expect(snapshot.comment, contains('기록이 없어요'));
  });
  test('missing records do not produce invented peer or growth claims', () {
    final snapshot = learningInsight([], now);
    expect(snapshot.hasRecords, isFalse);
    expect(snapshot.subjectMs, isEmpty);
    expect(snapshot.comment, isNot(contains('평균')));
    expect(() => learningInsight([], now, days: 14), throwsArgumentError);
  });
}
