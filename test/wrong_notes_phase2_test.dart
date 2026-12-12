import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';

WrongNote note({bool hidden = false}) => WrongNote.fromJson({
  'hidden': hidden,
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
  @override
  Future<Map<String, dynamic>> filters({String? attemptId}) async => {
    'exams': <Map<String, dynamic>>[],
    'subjects': <String>[],
  };
  @override
  Future<void> remove(WrongNote n, String event) async {
    mutations.add('delete');
  }

  @override
  Future<void> hide(WrongNote n, bool hidden, String event) async {
    mutations.add(hidden ? 'hide' : 'restore');
  }

  final mutations = <String>[];
  final visibility = <bool>[];
  bool hiddenResult = false;
  bool fail = false;
  final events = <String>[];
  @override
  Future<List<WrongNote>> list(
    String kind, {
    WrongNote? after,
    WrongNoteFilter filter = const WrongNoteFilter(),
  }) async {
    visibility.add(filter.hidden);
    if (completion != null) return completion!.future;
    if (!hiddenResult) return [note()];
    return [
      WrongNote.fromJson({
        'key_id': 'key',
        'number': 1,
        'exam_id': 'exam',
        'exam_subject_id': 'subject',
        'exam_title': '검수 시험',
        'subject': '수학',
        'accepted': [3],
        'points': 1.5,
        'answered_wrong_count': 1,
        'unanswered_count': 0,
        'review_revision': 1,
        'review_state': 'to_review',
        'hidden': true,
      }),
    ];
  }

  @override
  Future<void> review(WrongNote n, bool value, String id) async {
    events.add(id);
    if (fail) throw StateError('offline');
  }
}

void main() {
  test('points never fabricates missing or invalid numeric evidence', () {
    for (final value in [
      null,
      '',
      'null',
      'bad',
      double.nan,
      double.infinity,
      -1,
      true,
      <int>[],
    ]) {
      expect(WrongNote.parsePoints(value), isNull, reason: '$value');
    }
    expect(WrongNote.parsePoints(2), '2');
    expect(WrongNote.parsePoints(1.5), '1.5');
    expect(WrongNote.parsePoints('2.125'), '2.125');
    expect(WrongNote.parsePoints(0), '0');
  });

  for (final action in ['복습 완료', '오답 숨김', '숨긴 오답 복원', '오답 삭제']) {
    testWidgets('detail $action shows busy, prevents duplicates and recovers', (
      t,
    ) async {
      final done = Completer<bool>();
      var calls = 0;
      Future<bool> save() {
        calls++;
        return done.future;
      }

      await t.pumpWidget(
        MaterialApp(
          home: WrongNoteDetail(
            note: note(hidden: action == '숨긴 오답 복원'),
            currentOwner: () => 'a',
            owner: 'a',
            openOriginal: (_) async {},
            onReview: save,
            onHide: save,
            onRemove: save,
          ),
        ),
      );
      await t.ensureVisible(
        find.widgetWithText(TextButton, action).evaluate().isNotEmpty
            ? find.widgetWithText(TextButton, action)
            : find.widgetWithText(OutlinedButton, action),
      );
      final button = action == '복습 완료'
          ? find.widgetWithText(OutlinedButton, action)
          : find.widgetWithText(TextButton, action);
      await t.tap(button);
      await t.pump();
      expect(find.text('저장 중이에요.'), findsOneWidget);
      expect(
        t
            .widget<TextButton>(find.widgetWithText(TextButton, '오답 삭제'))
            .onPressed,
        isNull,
      );
      expect(
        t.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      expect(calls, 1);
      done.complete(false);
      await t.pumpAndSettle();
      expect(find.text('저장 중이에요.'), findsNothing);
      expect(
        t
            .widget<TextButton>(find.widgetWithText(TextButton, '오답 삭제'))
            .onPressed,
        isNotNull,
      );
    });
  }

  testWidgets('pending detail save cannot dismiss a changed account route', (
    t,
  ) async {
    var owner = 'a';
    final session = ValueNotifier(0);
    final done = Completer<bool>();
    await t.pumpWidget(
      MaterialApp(
        home: WrongNoteDetail(
          note: note(),
          owner: 'a',
          currentOwner: () => owner,
          sessionChanges: session,
          openOriginal: (_) async {},
          onReview: () => done.future,
          onHide: () async => false,
          onRemove: () async => false,
        ),
      ),
    );
    await t.ensureVisible(find.widgetWithText(OutlinedButton, '복습 완료'));
    await t.tap(find.widgetWithText(OutlinedButton, '복습 완료'));
    await t.pump();
    owner = 'b';
    session.value++;
    await t.pump();
    expect(find.text('계정이 변경되었어요.'), findsOneWidget);
    done.complete(true);
    await t.pumpAndSettle();
    expect(find.byType(WrongNoteDetail), findsOneWidget);
    expect(find.text('계정이 변경되었어요.'), findsOneWidget);
    session.dispose();
  });

  test(
    'legacy missing answer evidence stays unknown instead of fabricated',
    () {
      final n = WrongNote.fromJson({
        'key_id': 'legacy',
        'number': 1,
        'exam_subject_id': 's',
        'accepted': null,
        'points': 2,
        'answered_wrong_count': 1,
        'unanswered_count': 0,
        'review_revision': 0,
      });
      expect(n.accepted, isEmpty);
    },
  );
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
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('원본 시험지'));
    await t.pumpAndSettle();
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
  testWidgets('detail keeps route on cancelled delete or failed review', (
    t,
  ) async {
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
    await t.ensureVisible(find.text('오답 상세'));
    await t.tap(find.text('오답 상세'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('오답 삭제'));
    await t.tap(find.text('오답 삭제'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.text('취소'));
    await t.pumpAndSettle();
    expect(find.byType(WrongNoteDetail), findsOneWidget);
    await t.ensureVisible(find.text('복습 완료'));
    await t.tap(find.text('복습 완료'));
    await t.pumpAndSettle();
    expect(find.byType(WrongNoteDetail), findsOneWidget);
    expect(r.events.length, 1);
  });
  testWidgets('detail immediately hides former account after identity event', (
    t,
  ) async {
    final changed = ValueNotifier<int>(0);
    String owner = 'a';
    await t.pumpWidget(
      MaterialApp(
        home: WrongNoteDetail(
          note: note(),
          owner: 'a',
          currentOwner: () => owner,
          sessionChanges: changed,
          openOriginal: (_) async {},
          onReview: () async => true,
          onRemove: () async => true,
          onHide: () async => true,
        ),
      ),
    );
    expect(find.text('검수 시험'), findsOneWidget);
    owner = 'b';
    changed.value++;
    await t.pump();
    expect(find.text('검수 시험'), findsNothing);
    expect(find.text('계정이 변경되었어요.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    changed.dispose();
  });
  testWidgets('hide restore and explicit delete use distinct actions', (
    t,
  ) async {
    final r = FakeRepo('a');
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
    Future<void> openDetail() async {
      await t.ensureVisible(find.text('오답 상세'));
      await t.tap(find.text('오답 상세'));
      await t.pumpAndSettle();
    }

    await openDetail();
    await t.ensureVisible(find.text('오답 숨김'));
    await t.tap(find.text('오답 숨김'));
    await t.pumpAndSettle();
    expect(r.mutations, ['hide']);
    expect(find.byType(AlertDialog), findsNothing);
    r.hiddenResult = true;
    await t.ensureVisible(find.text('숨긴 오답 보기'));
    await t.tap(find.text('숨긴 오답 보기'));
    await t.pumpAndSettle();
    expect(r.visibility.last, isTrue);
    await openDetail();
    await t.ensureVisible(find.text('숨긴 오답 복원'));
    await t.tap(find.text('숨긴 오답 복원'));
    await t.pumpAndSettle();
    expect(r.mutations, ['hide', 'restore']);
    await openDetail();
    await t.ensureVisible(find.text('오답 삭제'));
    await t.tap(find.text('오답 삭제'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('원래 성적은 유지돼요'), findsOneWidget);
    expect(r.mutations, ['hide', 'restore']);
    await t.tap(find.text('삭제'));
    await t.pumpAndSettle();
    expect(r.mutations, ['hide', 'restore', 'delete']);
    expect(find.byType(WrongNoteDetail), findsNothing);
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
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('복습 완료로 표시'));
    await t.tap(find.text('복습 완료로 표시'));
    await t.pumpAndSettle();
    expect(r.events.length, 2);
    expect(r.events[0], r.events[1]);
  });
}
