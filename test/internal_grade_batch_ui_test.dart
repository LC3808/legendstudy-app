import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/grade_batch_page.dart';
import 'package:legendstudy_app/features/internal_grades/grade_home_page.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

Map<String, dynamic> contextFor({bool nine = false}) => {
  'entry_year': nine ? 2024 : 2025,
  'academic_year': 2026,
  'grade': 2,
  'semester': 1,
  'curriculum': nine ? '2015' : '2022',
  'school_office': 'SYNTHETIC',
  'school_code': '01',
};
Map<String, dynamic> valuesFor(String name, {bool nine = false}) => {
  'subject_name': name,
  'subject_group': '국어',
  'category': 'general',
  'scheme': nine ? 'rank9' : 'rank5',
  if (nine) 'units': 3 else 'credits': 3,
  'rank_grade': nine ? 7 : 2,
};

class LostResponseRepository extends MemoryGradeRepository {
  LostResponseRepository({this.loseDraft = false, this.loseBatch = false})
    : super('synthetic');
  bool loseDraft, loseBatch;
  final draftRequests = <String>[], batchRequests = <String>[];
  @override
  Future<GradeDraft> saveDraft({
    required int expectedRevision,
    required String requestId,
    required Map<String, dynamic> payload,
  }) async {
    draftRequests.add(requestId);
    final result = await super.saveDraft(
      expectedRevision: expectedRevision,
      requestId: requestId,
      payload: payload,
    );
    if (loseDraft) {
      loseDraft = false;
      throw TimeoutException('synthetic lost response');
    }
    return result;
  }

  @override
  Future<List<GradeCourse>> saveBatch({
    required String requestId,
    required List<GradeSaveInput> items,
  }) async {
    batchRequests.add(requestId);
    final result = await super.saveBatch(requestId: requestId, items: items);
    if (loseBatch) {
      loseBatch = false;
      throw TimeoutException('synthetic lost response');
    }
    return result;
  }
}

class RejectedBatchRepository extends MemoryGradeRepository {
  RejectedBatchRepository() : super('synthetic');
  bool reject = true;
  @override
  Future<List<GradeCourse>> saveBatch({
    required String requestId,
    required List<GradeSaveInput> items,
  }) {
    if (reject) {
      reject = false;
      throw const FormatException('GRADE_RANGE');
    }
    return super.saveBatch(requestId: requestId, items: items);
  }
}

class MetricRepository extends MemoryGradeRepository {
  MetricRepository() : super('synthetic');
  @override
  Future<List<Map<String, dynamic>>> metrics() async => [
    {
      'group': 'overall',
      'scheme': 'rank5',
      'average': 1.75,
      'eligible_count': 3,
      'change': -0.25,
    },
  ];
}

void main() {
  Future<void> mount(WidgetTester t, Widget page, {double scale = 1}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.light,
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: Scaffold(body: page),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> reach(
    WidgetTester t,
    Finder finder, {
    double delta = 240,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      finder,
      delta,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 100,
    );
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
  }

  testWidgets('grade and credit fields share a row only at readable sizes', (
    t,
  ) async {
    Future<void> show({double scale = 1}) => mount(
      t,
      GradeBatchPage(
        repository: MemoryGradeRepository('synthetic'),
        initialContext: contextFor(),
        initialRows: [valuesFor('국어'), valuesFor('수학')],
      ),
      scale: scale,
    );
    await show();
    final horizontal = find.byKey(const ValueKey('batch-grade-weight-row-0'));
    expect(horizontal, findsOneWidget);
    final fieldRow = t.widget<Row>(horizontal);
    final gradeRect = t.getRect(
      find.byWidget((fieldRow.children.first as Expanded).child),
    );
    final creditRect = t.getRect(
      find.byWidget((fieldRow.children.last as Expanded).child),
    );
    expect(gradeRect.top, creditRect.top);
    expect(gradeRect.right, lessThan(creditRect.left));
    expect(
      t.getTopLeft(find.byKey(const ValueKey('batch-subject-1'))).dy,
      lessThan(800),
    );
    expect(t.takeException(), isNull);
    await show(scale: 1.5);
    expect(
      find.byKey(const ValueKey('batch-grade-weight-stack-0')),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
    await show();
    t.view.physicalSize = const Size(300, 800);
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('batch-grade-weight-stack-0')),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });
  testWidgets('home shows server result and camera entry without course dump', (
    t,
  ) async {
    await mount(t, GradeHome(repository: MetricRepository()));
    expect(find.text('1.75등급'), findsOneWidget);
    expect(find.textContaining('0.25등급 개선'), findsOneWidget);
    expect(find.text('성적표 촬영'), findsOneWidget);
    expect(find.textContaining('정정'), findsNothing);
  });
  testWidgets('two courses save atomically with shared context', (t) async {
    final repo = MemoryGradeRepository('synthetic');
    await mount(
      t,
      GradeBatchPage(
        repository: repo,
        initialContext: contextFor(),
        initialRows: [valuesFor('국어'), valuesFor('수학')],
      ),
    );
    final save = find.widgetWithText(FilledButton, '2과목 저장하고 분석 보기');
    await reach(t, save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(await repo.list(), hasLength(2));
    expect((await repo.list()).map((r) => r.context['semester']).toSet(), {1});
    expect(t.takeException(), isNull);
  });
  testWidgets('failed atomic batch retains both rows for retry', (t) async {
    final repo = RejectedBatchRepository();
    await mount(
      t,
      GradeBatchPage(
        repository: repo,
        initialContext: contextFor(),
        initialRows: [valuesFor('국어'), valuesFor('수학')],
      ),
    );
    final save = find.widgetWithText(FilledButton, '2과목 저장하고 분석 보기');
    await reach(t, save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(await repo.list(), isEmpty);
    expect(find.textContaining('석차등급은'), findsOneWidget);
    await reach(t, save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(await repo.list(), hasLength(2));
  });
  testWidgets(
    'lost batch response freezes edit and replays identical command',
    (t) async {
      final repo = LostResponseRepository(loseBatch: true);
      await mount(
        t,
        GradeBatchPage(
          repository: repo,
          initialContext: contextFor(),
          initialRows: [valuesFor('국어')],
        ),
      );
      await reach(t, find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
      await t.tap(find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
      await t.pumpAndSettle();
      expect(await repo.list(), hasLength(1));
      expect(find.textContaining('저장 응답'), findsOneWidget);
      await reach(t, find.widgetWithText(FilledButton, '저장 결과 다시 확인'));
      await t.tap(find.widgetWithText(FilledButton, '저장 결과 다시 확인'));
      await t.pumpAndSettle();
      expect(repo.batchRequests, hasLength(2));
      expect(repo.batchRequests.toSet(), hasLength(1));
      expect(await repo.list(), hasLength(1));
    },
  );
  testWidgets(
    'lost draft response recovers receipt before saving later edits',
    (t) async {
      final repo = LostResponseRepository(loseDraft: true);
      await mount(
        t,
        GradeBatchPage(repository: repo, initialContext: contextFor()),
      );
      await reach(t, find.byKey(const ValueKey('batch-subject-0')));
      await t.enterText(find.byKey(const ValueKey('batch-subject-0')), '첫 입력');
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('batch-subject-0')), '최신 입력');
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      expect(repo.draftRequests, hasLength(3));
      expect(repo.draftRequests[0], repo.draftRequests[1]);
      expect(repo.draftRequests[2], isNot(repo.draftRequests[1]));
      expect(
        ((await repo.getDraft()).payload!['rows'] as List)
            .single['values']['subject_name'],
        '최신 입력',
      );
      await t.pumpWidget(const SizedBox());
      await mount(t, GradeBatchPage(repository: repo));
      expect(
        t
            .widget<TextFormField>(
              find.byKey(const ValueKey('batch-subject-0')),
            )
            .controller!
            .text,
        '최신 입력',
      );
    },
  );
  testWidgets(
    'nine grade and achievement records preserve their original scales',
    (t) async {
      final nine = MemoryGradeRepository('nine');
      await mount(
        t,
        GradeBatchPage(
          repository: nine,
          initialContext: contextFor(nine: true),
          initialRows: [valuesFor('국어', nine: true)],
        ),
      );
      await reach(t, find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
      await t.tap(find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
      await t.pumpAndSettle();
      expect((await nine.list()).single.values['rank_grade'], 7);
      final achievement = MemoryGradeRepository('ach');
      await mount(
        t,
        GradeBatchPage(
          repository: achievement,
          initialContext: contextFor(),
          initialRows: [
            {
              'subject_name': '체육',
              'scheme': 'achievement',
              'course_profile': 'achievement_ac',
              'achievement': 'A',
              'credits': 2,
            },
          ],
        ),
      );
      await reach(t, find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
      await t.tap(find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
      await t.pumpAndSettle();
      expect((await achievement.list()).single.values['achievement'], 'A');
      expect((await achievement.list()).single.values['rank_grade'], isNull);
    },
  );
  testWidgets('new OCR batch cannot silently replace an existing draft', (
    t,
  ) async {
    final repo = MemoryGradeRepository('synthetic');
    await repo.saveDraft(
      expectedRevision: 0,
      requestId: 'seed',
      payload: {
        'version': 1,
        'context': contextFor(),
        'rows': [
          {
            'id': '10000000-0000-4000-8000-000000000001',
            'expected_revision': 0,
            'values': valuesFor('기존 초안'),
          },
        ],
      },
    );
    await mount(
      t,
      GradeBatchPage(
        repository: repo,
        initialRows: [valuesFor('새 인식')],
        initialContext: contextFor(),
      ),
    );
    expect(find.text('작성 중인 성적이 있어요'), findsOneWidget);
    await t.tap(find.text('기존 작성 계속'));
    await t.pumpAndSettle();
    expect(
      t
          .widget<TextFormField>(find.byKey(const ValueKey('batch-subject-0')))
          .controller!
          .text,
      '기존 초안',
    );
  });
  testWidgets('summary and batch remain usable at 360px and 200 percent', (
    t,
  ) async {
    await mount(t, GradeHome(repository: MetricRepository()), scale: 2);
    expect(t.takeException(), isNull);
    await mount(
      t,
      GradeBatchPage(
        repository: MemoryGradeRepository('synthetic'),
        initialContext: contextFor(),
        initialRows: [valuesFor('국어')],
      ),
      scale: 2,
    );
    expect(
      find.byKey(const ValueKey('batch-grade-weight-stack-0')),
      findsOneWidget,
    );
    await reach(t, find.widgetWithText(FilledButton, '1과목 저장하고 분석 보기'));
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'first autocomplete row survives context collapse add autosave and validation recovery',
    (t) async {
      final repo = MemoryGradeRepository('synthetic');
      await mount(
        t,
        GradeBatchPage(repository: repo, initialContext: contextFor()),
      );
      final first = find.byKey(const ValueKey('batch-subject-0'));
      await reach(t, first);
      await t.enterText(first, '합성 국어');
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      await reach(t, find.text('변경'), delta: -250);
      await t.tap(find.text('변경'));
      await t.pumpAndSettle();
      await reach(t, find.text('접기'), delta: -250);
      await t.tap(find.text('접기'));
      await t.pumpAndSettle();
      await reach(t, find.widgetWithText(OutlinedButton, '과목 추가'));
      await t.tap(find.widgetWithText(OutlinedButton, '과목 추가'));
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      expect(
        ((await repo.getDraft()).payload!['rows'] as List)
            .first['values']['subject_name'],
        '합성 국어',
      );
      final save = find.widgetWithText(FilledButton, '2과목 저장하고 분석 보기');
      await reach(t, save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(await repo.list(), isEmpty);
      final second = find.byKey(const ValueKey('batch-subject-1'));
      await reach(t, second, delta: -250);
      await t.enterText(second, '합성 수학');
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
      await reach(t, first, delta: -250);
      expect(t.widget<TextFormField>(first).controller!.text, '합성 국어');
      final editable = find.descendant(
        of: first,
        matching: find.byType(EditableText),
      );
      expect(
        t.state<EditableTextState>(editable).renderEditable.text!.toPlainText(),
        '합성 국어',
      );
      await reach(t, save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(
        (await repo.list()).map((row) => row.values['subject_name']).toSet(),
        {'합성 국어', '합성 수학'},
      );
      expect(t.takeException(), isNull);
    },
  );
}
