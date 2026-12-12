import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

Map<String, dynamic> contextFor({
  int year = 2026,
  int term = 1,
  bool nine = false,
}) => {
  'entry_year': nine ? 2024 : 2025,
  'academic_year': year,
  'grade': 2,
  'semester': term,
  'curriculum': nine ? '2015' : '2022',
  'school_office': 'SYNTHETIC',
  'school_code': '01',
  'future_context': 'preserve',
};
Map<String, dynamic> valuesFor(String name, {bool nine = false}) => {
  'subject_name': name,
  'subject_group': '국어',
  'category': 'general',
  'scheme': nine ? 'rank9' : 'rank5',
  'credits': 3,
  'rank_grade': nine ? 7 : 2,
  'course_profile': 'standard',
  'completion_status': 'completed',
  'recording_context': {
    'document_kind': 'student_record',
    'notes': 'confirmed synthetic note',
  },
  'future_value': {'preserve': true},
};
Future<void> seed(
  MemoryGradeRepository repo,
  String name, {
  int year = 2026,
  int term = 1,
  bool nine = false,
}) async {
  await repo.save(
    id: name,
    expectedRevision: 0,
    requestId: name,
    context: contextFor(year: year, term: term, nine: nine),
    values: valuesFor(name, nine: nine),
  );
}

class PendingGrades extends MemoryGradeRepository {
  PendingGrades() : super('old');
  final pending = Completer<List<GradeCourse>>();
  @override
  Future<List<GradeCourse>> list() => pending.future;
}

class PrivateUiGrades extends SupabaseGradeRepository {
  PrivateUiGrades()
    : super(
        SupabaseClient(
          'https://synthetic.invalid',
          'synthetic-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  @override
  String? get owner => 'owner';
  @override
  Future<List<GradeCourse>> list() async => [
    GradeCourse(
      id: 'private',
      revision: 1,
      context: contextFor(),
      values: valuesFor('비공개 과목'),
    ),
  ];
}

void main() {
  Future<void> mount(WidgetTester t, Widget child) async {
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: child),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester t, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      finder,
      300,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 80,
    );
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
  }

  testWidgets('academic term filter shows only selected actual records', (
    t,
  ) async {
    final repo = MemoryGradeRepository('synthetic');
    await seed(repo, '1학기 과목');
    await seed(repo, '2학기 과목', term: 2);
    await mount(t, GradeRecordsPage(repository: repo));
    final filter = find.byType(DropdownButtonFormField<String>);
    await reveal(t, filter);
    await t.tap(filter);
    await t.pumpAndSettle();
    await t.tap(find.text('2026학년도 · 2학년 1학기').last);
    await t.pumpAndSettle();
    await reveal(t, find.text('1학기 과목'));
    expect(find.text('2학기 과목'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'analysis separates five and nine and shows chronological terms',
    (t) async {
      final repo = MemoryGradeRepository('synthetic');
      await seed(repo, '새척도', term: 2);
      await seed(repo, '이전학기', year: 2025);
      await seed(repo, '구척도', nine: true);
      await mount(t, GradeAnalysis(repository: repo));
      expect(find.text('2.00등급'), findsWidgets);
      expect(find.text('7.00등급'), findsNothing);
      await t.tap(find.text('학기 추이'));
      await t.pumpAndSettle();
      expect(find.text('2학년 1학기'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('analysis-scheme-rank5')));
      await t.pumpAndSettle();
      await t.tap(find.text('9등급제').last);
      await t.pumpAndSettle();
      await t.tap(find.text('전체 · 학년'));
      await t.pumpAndSettle();
      expect(find.text('7.00등급'), findsWidgets);
      expect(find.text('2.00등급'), findsNothing);
    },
  );
  testWidgets('editing preserves additive context and recording fields', (
    t,
  ) async {
    final repo = MemoryGradeRepository('synthetic');
    await seed(repo, '원과목');
    await mount(
      t,
      GradeEditor(repository: repo, course: (await repo.list()).single),
    );
    final subject = find.byKey(const ValueKey('subject_name'));
    await reveal(t, subject);
    await t.enterText(subject, '정정과목');
    final save = find.widgetWithText(FilledButton, '저장');
    await reveal(t, save);
    await t.tap(save);
    await t.pumpAndSettle();
    final row = (await repo.list()).single;
    expect(row.values['subject_name'], '정정과목');
    expect(row.revision, 2);
    expect(row.context['future_context'], 'preserve');
    expect(row.values['future_value'], {'preserve': true});
    expect(
      (row.values['recording_context'] as Map)['notes'],
      'confirmed synthetic note',
    );
  });
  testWidgets('delete cancel preserves and confirm refreshes home', (t) async {
    final repo = MemoryGradeRepository('synthetic');
    await seed(repo, '삭제대상');
    await mount(t, GradeRecordsPage(repository: repo));
    await reveal(t, find.text('삭제대상'));
    await t.tap(find.text('삭제대상'));
    await t.pumpAndSettle();
    final remove = find.widgetWithText(TextButton, '성적 삭제');
    await reveal(t, remove);
    await t.tap(remove);
    await t.pumpAndSettle();
    await t.tap(find.text('취소'));
    await t.pumpAndSettle();
    expect(await repo.list(), hasLength(1));
    await t.tap(remove);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, '삭제'));
    await t.pumpAndSettle();
    expect(await repo.list(), isEmpty);
    expect(find.textContaining('아직 입력한 성적'), findsOneWidget);
  });
  testWidgets('late response cannot repaint a replacement repository', (
    t,
  ) async {
    final old = PendingGrades(), current = MemoryGradeRepository('new');
    await seed(current, '현재 계정 과목');
    final selected = ValueNotifier<GradeRepository>(old);
    addTearDown(selected.dispose);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<GradeRepository>(
              valueListenable: selected,
              builder: (_, repo, child) => GradeRecordsPage(repository: repo),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    selected.value = current;
    await t.pumpAndSettle();
    old.pending.complete([
      GradeCourse(
        id: 'old',
        revision: 1,
        context: contextFor(),
        values: valuesFor('이전 계정 과목'),
      ),
    ]);
    await t.pumpAndSettle();
    await reveal(t, find.text('현재 계정 과목'));
    expect(find.text('이전 계정 과목'), findsNothing);
  });
  testWidgets('private editor stays locked after A B A account changes', (
    t,
  ) async {
    final auth = StreamController<AuthStatus>();
    final container = ProviderContainer(
      overrides: [authStateProvider.overrideWith((ref) => auth.stream)],
    );
    final repo = PrivateUiGrades();
    final row = (await repo.list()).single;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: GradeEditor(repository: repo, course: row),
        ),
      ),
    );
    auth.add(const AuthStatus('owner'));
    await t.pumpAndSettle();
    expect(find.text('계정이 변경되었어요. 다시 진입해 주세요.'), findsNothing);
    auth.add(const AuthStatus('other'));
    await t.pumpAndSettle();
    expect(find.text('계정이 변경되었어요. 다시 진입해 주세요.'), findsOneWidget);
    auth.add(const AuthStatus('owner'));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    await t.pumpWidget(const SizedBox());
    repo.dispose();
    container.dispose();
    unawaited(auth.close());
  });
}
