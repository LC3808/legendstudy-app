import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';

WrongNote note() => WrongNote.fromJson({
  'key_id': 'key',
  'number': 1,
  'exam_id': 'exam',
  'exam_subject_id': 'subject',
  'exam_title': '검수 시험',
  'subject': '수학',
  'submitted': 2,
  'accepted': [3],
  'points': 1.5,
  'answered_wrong_count': 2,
  'unanswered_count': 1,
  'review_revision': 0,
  'review_state': 'to_review',
});

class FakeRepo implements WrongNoteRepository {
  FakeRepo(this.owner);
  @override
  final String? owner;
  Completer<List<WrongNote>>? completion;
  bool fail = false;
  final events = <String>[];
  @override
  Future<List<WrongNote>> list(String kind, {WrongNote? after}) async =>
      completion == null ? [note()] : completion!.future;
  @override
  Future<void> review(WrongNote n, bool value, String id) async {
    events.add(id);
    if (fail) throw StateError('offline');
  }
}

void main() {
  test('numeric snapshots retain decimal points and separate counts', () {
    final n = note();
    expect(n.points, '1.5');
    expect(n.answeredCount, 2);
    expect(n.unansweredCount, 1);
  });
  testWidgets('small screen and 200% text preserve actions', (t) async {
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final r = FakeRepo('a');
    int opened = 0;
    await t.pumpWidget(
      MaterialApp(
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: w!,
        ),
        home: WrongNotesPage(
          repository: r,
          currentOwner: () => 'a',
          openOriginal: (_) async {
            opened++;
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(find.text('원본 시험지'), 300);
    await t.tap(find.text('원본 시험지'));
    expect(opened, 1);
    expect(t.takeException(), isNull);
  });
  testWidgets('late response from previous owner is discarded', (t) async {
    final r = FakeRepo('a')..completion = Completer<List<WrongNote>>();
    String owner = 'a';
    await t.pumpWidget(
      MaterialApp(
        home: WrongNotesPage(
          repository: r,
          currentOwner: () => owner,
          openOriginal: (_) async {},
        ),
      ),
    );
    owner = 'b';
    r.completion!.complete([note()]);
    await t.pumpAndSettle();
    expect(find.text('검수 시험'), findsNothing);
    expect(find.text('로그인한 계정의 오답을 확인해 주세요.'), findsOneWidget);
  });
  testWidgets('failed review retries with same idempotency key', (t) async {
    final r = FakeRepo('a')..fail = true;
    await t.pumpWidget(
      MaterialApp(
        home: WrongNotesPage(
          repository: r,
          currentOwner: () => 'a',
          openOriginal: (_) async {},
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('복습 완료로 표시'));
    await t.pumpAndSettle();
    await t.tap(find.text('복습 완료로 표시'));
    await t.pumpAndSettle();
    expect(r.events.length, 2);
    expect(r.events[0], r.events[1]);
  });
}
