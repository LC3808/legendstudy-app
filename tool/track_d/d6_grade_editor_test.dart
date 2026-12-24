import 'package:legendstudy_app/features/school/presentation/school_search_picker.dart';
import 'package:legendstudy_app/features/school/school_providers.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

import '../../test/day7_school_test.dart' show Schools;

// Opt-in only. Run on an empty isolated fixture, then after d6_revision.sql
// and after the first progress read. The two subsequent runs edit one course.
Future<void> _reveal(WidgetTester t, Finder f) async {
  await Scrollable.ensureVisible(t.element(f), alignment: 0.25);
  await t.pumpAndSettle();
}

class _SqlGrades extends MemoryGradeRepository {
  _SqlGrades() : super('00000000-0000-0000-0000-000000000001');
  dynamic run(String query) {
    final env = Platform.environment;
    if (!(env['PGHOST'] ?? '').startsWith('/') ||
        !(env['PGDATABASE'] ?? '').startsWith('d6r4') ||
        env['PGUSER'] != 'localqa') {
      throw StateError('local test only');
    }
    final p = Process.runSync('psql', [
      '-XAtq',
      '-v',
      'ON_ERROR_STOP=1',
      '-c',
      """
    begin;
    do \$\$begin if current_database() not like 'd6r4%' or session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local test only';end if;end\$\$;
    set local qa.owner='$owner';
    set local request.jwt.claim.sub='$owner';
    set local qa.allowed='true';
    set local role authenticated;
    $query;
    commit;
  """,
    ]);
    if (p.exitCode != 0) {
      debugPrint(p.stderr.toString().split('\n').first);
      throw StateError('grade rpc');
    }
    return jsonDecode(p.stdout as String);
  }

  @override
  Future<List<GradeCourse>> list() async => [
    for (final item in run('select public.internal_grade_list()') as List)
      GradeCourse.fromJson(item as Map<String, dynamic>),
  ];
  @override
  Future<GradeCourse> save({
    required String id,
    required int expectedRevision,
    required String requestId,
    required Map<String, dynamic> context,
    required Map<String, dynamic> values,
  }) async {
    final data = base64.encode(
      utf8.encode(
        jsonEncode({
          'p_id': id,
          'p_expected': expectedRevision,
          'p_request': requestId,
          'p_context': context,
          'p_values': values,
        }),
      ),
    );
    final q =
        """with input as (select convert_from(decode('$data','base64'),'UTF8')::jsonb j)
    select public.internal_grade_save((j->>'p_id')::uuid,(j->>'p_expected')::integer,(j->>'p_request')::uuid,j->'p_context',j->'p_values') from input""";
    final result = run(q);
    expect(run(q), result);
    return GradeCourse.fromJson(result as Map<String, dynamic>);
  }
}

void main() {
  testWidgets('D6 grade storage', (t) async {
    final repo = _SqlGrades();
    final initial = await repo.list();
    if (initial.isEmpty) {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      for (int i = 0; i < 5; i++) {
        await t.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [schoolRepositoryProvider.overrideWithValue(Schools())],
            child: MaterialApp(
              theme: AppTheme.light,
              home: GradeEditor(
                repository: repo,
                initialValues: {
                  'entry_year': 2025,
                  'academic_year': 2025 + i ~/ 2,
                  'grade': 1 + i ~/ 2,
                  'semester': 1 + i % 2,
                  'curriculum': '2022',
                  'scheme': 'rank5',
                },
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final picker = find.byType(SchoolSearchPicker);
        await t.scrollUntilVisible(
          picker,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await t.enterText(
          find.descendant(of: picker, matching: find.byType(TextField)),
          '테스트',
        );
        await t.testTextInput.receiveAction(TextInputAction.search);
        await t.pumpAndSettle();
        for (final e in {
          'subject_name': '국어${i + 1}',
          'credits': '3',
          'rank_grade': i == 0 ? '3' : '2',
        }.entries) {
          final f = find.byKey(ValueKey(e.key));
          await t.scrollUntilVisible(
            f,
            320,
            scrollable: find.byType(Scrollable).first,
          );
          await _reveal(t, f);
          await t.enterText(f, e.value);
          await t.pumpAndSettle();
        }
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        final save = find.widgetWithText(FilledButton, '저장');
        await t.scrollUntilVisible(
          save,
          320,
          scrollable: find.byType(Scrollable).first,
        );
        await _reveal(t, save);
        await t.tap(save);
        await t.pumpAndSettle();
        expect((await repo.list()).length, i + 1);
      }
    }
    final rows = await repo.list();
    expect(rows.length, 5);
    final now = rows.firstWhere((r) => r.values['subject_name'] == '국어1');
    final revision = now.revision;
    if (initial.isNotEmpty) {
      expect(revision, inInclusiveRange(1, 2));
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [schoolRepositoryProvider.overrideWithValue(Schools())],
          child: MaterialApp(
            theme: AppTheme.light,
            home: GradeEditor(repository: repo, course: now),
          ),
        ),
      );
      await t.pumpAndSettle();
      final field = find.byKey(const ValueKey('rank_grade'));
      await t.scrollUntilVisible(
        field,
        280,
        scrollable: find.byType(Scrollable).first,
      );
      await _reveal(t, field);
      await t.enterText(field, revision == 1 ? '1' : '2');
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, '저장');
      await t.scrollUntilVisible(
        save,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await _reveal(t, save);
      await t.tap(save);
      await t.pumpAndSettle();
      final row = (await repo.list()).firstWhere((r) => r.id == now.id);
      expect(row.revision, revision + 1);
      expect(row.values['rank_grade'], revision == 1 ? 1 : 2);
    }
  }, skip: !const bool.fromEnvironment('D6_LOCAL_GRADE_TEST'));
}
