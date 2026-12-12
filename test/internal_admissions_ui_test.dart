import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_pages.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_repository.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_scenario_page.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

Map<String, dynamic> actualServiceFixture() => jsonDecode(
  File('tool/internal_admissions/response_sample.json').readAsStringSync(),
) as Map<String, dynamic>;
List<AdmissionCatalog> catalogFixtures() {
  final real = Map<String, dynamic>.from(
    actualServiceFixture()['catalog'] as Map,
  );
  return [
    AdmissionCatalog(real),
    AdmissionCatalog({
      ...real,
      'id': 'synthetic-second',
      'campus': '미래',
      'unit': '합성 컴퓨터학과',
      'rank_scale': 9,
      'curriculum': '2015',
      'admission_year': 2027,
    }),
    AdmissionCatalog({
      ...real,
      'id': 'synthetic-third',
      'university_id': 'synthetic-university',
      'university_name': '합성 검수대학교',
      'campus': '부산',
      'unit': '합성 역사학과',
    }),
  ];
}

class FakeAdmissionRepository extends AdmissionRepository {
  @override
  String get owner => 'synthetic-owner';
  @override
  bool get preview => true;
  final catalogRows = catalogFixtures();
  final rows = <AdmissionGoal>[];
  final saves = <Map<String, dynamic>>[],
      removals = <Map<String, dynamic>>[],
      analyses = <Map<String, dynamic>>[];
  bool loseSave = false, failAnalysis = false;
  Completer<AdmissionAnalysis>? pending;
  @override
  Future<List<AdmissionCatalog>> catalog() async => List.of(catalogRows);
  @override
  Future<List<AdmissionGoal>> goals() async => List.of(rows);
  @override
  Future<AdmissionGoal> saveGoal({
    required String id,
    required int expectedRevision,
    required String requestId,
    required String catalogId,
  }) async {
    saves.add({
      'id': id,
      'expected': expectedRevision,
      'request': requestId,
      'catalog': catalogId,
    });
    final old = rows.where((r) => r.id == id).firstOrNull;
    final saved =
        old ??
        AdmissionGoal({
          'id': id,
          'revision': 1,
          'catalog_id': catalogId,
          'catalog': catalogRows.singleWhere((r) => r.id == catalogId).data,
        });
    if (old == null) rows.add(saved);
    if (loseSave) {
      loseSave = false;
      throw TimeoutException('synthetic response lost');
    }
    return saved;
  }

  @override
  Future<void> removeGoal({
    required String id,
    required int expectedRevision,
    required String requestId,
  }) async {
    removals.add({
      'id': id,
      'expected': expectedRevision,
      'request': requestId,
    });
    rows.removeWhere((r) => r.id == id);
  }

  @override
  Future<AdmissionAnalysis> analyze(
    String catalogId, {
    Map<String, dynamic>? scenario,
    Map<String, dynamic>? csat,
  }) async {
    analyses.add(
      admissionSnapshot({
        'catalog': catalogId,
        'scenario': scenario,
        'csat': csat,
      }),
    );
    if (failAnalysis) {
      failAnalysis = false;
      throw StateError('SCENARIO_INVALID');
    }
    if (pending != null) return pending!.future;
    return AdmissionAnalysis(actualServiceFixture());
  }

  final scenarioRows = <AdmissionScenario>[];
  final scenarioCommands = <Map<String, dynamic>>[];
  final scenarioReceipts = <String, AdmissionScenario>{};
  bool loseScenarioSave = false;
  @override
  Future<List<AdmissionScenario>> scenarios(String catalogId) async =>
      scenarioRows.where((r) => r.catalogId == catalogId).toList();
  @override
  Future<AdmissionScenario> saveScenario({
    required String id,
    required int expectedRevision,
    required String requestId,
    required String catalogId,
    required Map<String, dynamic> payload,
  }) async {
    scenarioCommands.add(
      admissionSnapshot({
        'id': id,
        'expected': expectedRevision,
        'request': requestId,
        'payload': payload,
      }),
    );
    final prior = scenarioReceipts[requestId];
    if (prior != null) return prior;
    final next = AdmissionScenario({
      'id': id,
      'revision': expectedRevision + 1,
      'catalog_id': catalogId,
      'catalog': catalogRows.singleWhere((c) => c.id == catalogId).data,
      'payload': payload,
      'baseline_revisions': <Map<String, dynamic>>[],
    });
    scenarioRows.removeWhere((r) => r.id == id);
    scenarioRows.add(next);
    scenarioReceipts[requestId] = next;
    if (loseScenarioSave) {
      loseScenarioSave = false;
      throw TimeoutException('synthetic response lost');
    }
    return next;
  }

  @override
  Future<void> removeScenario({
    required String id,
    required int expectedRevision,
    required String requestId,
  }) async {
    scenarioRows.removeWhere((r) => r.id == id);
  }

  @override
  void dispose() {}
}

class ReadOnlyGradeProbe implements GradeRepository {
  @override
  String get owner => 'synthetic-owner';
  int reads = 0, unexpectedCalls = 0;
  final row = GradeCourse(
    id: 'synthetic-grade',
    revision: 3,
    context: {
      'entry_year': 2025,
      'academic_year': 2026,
      'grade': 2,
      'semester': 1,
      'curriculum': '2022',
    },
    values: {
      'subject_name': '합성 국어',
      'scheme': 'rank5',
      'credits': 3,
      'rank_grade': 3,
    },
  );
  @override
  Future<List<GradeCourse>> list() async {
    reads++;
    return [row];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    unexpectedCalls++;
    throw StateError('Actual grades are read only: ${invocation.memberName}');
  }
}

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
  setUpAll(() async {
    if (!render) return;
    for (final family in ['Roboto', 'PreviewKorean']) {
      await (FontLoader(family)..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  Future<void> mount(
    WidgetTester t,
    Widget page, {
    double scale = 1,
    double width = 360,
  }) async {
    t.view.physicalSize = Size(width, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.light.copyWith(
            chipTheme: AppTheme.light.chipTheme.copyWith(
              labelStyle: AppTheme.light.chipTheme.labelStyle?.copyWith(
                fontFamily: render ? 'PreviewKorean' : null,
              ),
            ),
            textTheme: AppTheme.light.textTheme.apply(
              fontFamily: render ? 'PreviewKorean' : null,
            ),
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                  ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
            ),
          ),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: RepaintBoundary(
            child: Scaffold(
              appBar: AppBar(
                toolbarHeight: 32,
                title: const Text(
                  '합성 검수 · 실제 학생 아님',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              body: page,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> reach(WidgetTester t, Finder f, {double delta = 300}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      f,
      delta,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 80,
    );
    await t.ensureVisible(f);
    await t.pumpAndSettle();
  }

  Finder input(String label) => find.ancestor(
    of: find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    ),
    matching: find.byType(TextFormField),
  );
  Finder dropdown(String label) => find.byWidgetPredicate(
    (w) =>
        (w is DropdownButtonFormField<String> &&
            w.decoration.labelText == label) ||
        (w is DropdownButtonFormField<int> && w.decoration.labelText == label),
  );
  Future<void> choose(WidgetTester t, String label, String value) async {
    final field = dropdown(label);
    await reach(t, field);
    await t.tap(field);
    await t.pumpAndSettle();
    await t.tap(find.text(value).last);
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) async {
    expect(t.takeException(), isNull);
    if (!render) return;
    await t.runAsync(() async {
      RenderObject? boundary = t.renderObject(find.byType(Scaffold).first);
      while (boundary is! RenderRepaintBoundary) {
        boundary = boundary?.parent;
      }
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('wiki/assets/internal-lab-followup')
          .create(recursive: true);
      await File('wiki/assets/internal-lab-followup/admissions-$name.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> fillPlan(WidgetTester t) async {
    await reach(t, input('과목명'));
    await t.enterText(input('과목명'), '합성 수학');
    await reach(t, input('학점'));
    await t.enterText(input('학점'), '3');
  }

  testWidgets('catalog filters university campus unit scale and empty query', (
    t,
  ) async {
    await mount(
      t,
      AdmissionCatalogPage(catalog: catalogFixtures(), preview: true),
    );
    await t.tap(find.text('상세 조건'));
    await t.pumpAndSettle();
    await choose(t, '대학', '연세대학교');
    await choose(t, '캠퍼스', '서울');
    await choose(t, '학과 · 모집단위', '국어국문학과');
    await reach(t, find.text('이 전형 선택'));
    expect(find.text('이 전형 선택'), findsOneWidget);
    await reach(t, find.text('9등급제'), delta: -300);
    await t.tap(find.text('9등급제'));
    await t.pumpAndSettle();
    expect(find.textContaining('이 조건의 전형은 아직 없어요'), findsOneWidget);
    await t.tap(find.text('5등급제'));
    await t.pumpAndSettle();
    await reach(t, find.byType(TextField), delta: -300);
    await t.enterText(find.byType(TextField), '없는 전형');
    await t.pumpAndSettle();
    expect(find.text('이 전형 선택'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'goal select save retry preserves command and confirmed deletion preserves actual grades',
    (t) async {
      final repo = FakeAdmissionRepository()..loseSave = true;
      final grades = ReadOnlyGradeProbe();
      await mount(t, AdmissionGoalsPage(repository: repo, grades: grades));
      await reach(t, find.text('목표 대학 · 학과 선택'));
      await t.tap(find.text('목표 대학 · 학과 선택'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '국어국문');
      await t.pumpAndSettle();
      await reach(t, find.text('이 전형 선택'));
      await t.tap(find.text('이 전형 선택'));
      await t.pumpAndSettle();
      expect(find.text('목표 저장 확인'), findsOneWidget);
      await t.tap(find.text('다시 시도'));
      await t.pumpAndSettle();
      expect(repo.rows, hasLength(1));
      expect(repo.saves, hasLength(2));
      expect(repo.saves[0], repo.saves[1]);
      await reach(t, find.byTooltip('목표 삭제'), delta: -300);
      await t.tap(find.byTooltip('목표 삭제'));
      await t.pumpAndSettle();
      await t.tap(find.text('취소'));
      await t.pumpAndSettle();
      expect(repo.removals, isEmpty);
      await t.tap(find.byTooltip('목표 삭제'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, '목표 삭제'));
      await t.pumpAndSettle();
      expect(repo.rows, isEmpty);
      expect(repo.removals.single['expected'], 1);
      expect(grades.unexpectedCalls, 0);
      expect(grades.row.revision, 3);
    },
  );
  testWidgets(
    'analysis consumes actual service component and never presents total or probability',
    (t) async {
      final repo = FakeAdmissionRepository();
      final grades = ReadOnlyGradeProbe();
      await mount(
        t,
        AdmissionAnalysisPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
      );
      expect(find.text('86.50점'), findsOneWidget);
      expect(find.text('전형 총점은 아니에요'), findsOneWidget);
      await reach(t, find.text('+5.40점'));
      expect(find.text('합성 과목 3'), findsOneWidget);
      expect(repo.analyses.single['scenario'], isNull);
      expect(grades.unexpectedCalls, 0);
    },
  );
  testWidgets(
    'scenario captures next term CSAT areas and keeps actual grades unchanged after failure retry',
    (t) async {
      final repo = FakeAdmissionRepository()..failAnalysis = true;
      final grades = ReadOnlyGradeProbe();
      final before = jsonEncode({
        'context': grades.row.context,
        'values': grades.row.values,
        'revision': grades.row.revision,
      });
      await mount(
        t,
        AdmissionScenarioPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
      );
      expect(t.widget<TextFormField>(input('다음 학년도')).controller!.text, '2026');
      await fillPlan(t);
      await reach(t, find.text('수능 목표 입력'));
      await t.tap(find.text('수능 목표 입력'));
      await t.pumpAndSettle();
      await choose(t, '국어', '2등급');
      await reach(t, find.text('시뮬레이션 실행'));
      await t.tap(find.text('시뮬레이션 실행'));
      await t.pumpAndSettle();
      expect(find.textContaining('다음 학기의 학년·학기와 목표 성적'), findsOneWidget);
      await reach(t, find.text('시뮬레이션 실행'));
      await t.tap(find.text('시뮬레이션 실행'));
      await t.pumpAndSettle();
      await reach(t, find.text('91.90점').first, delta: -350);
      expect(find.text('현재 86.50점'), findsOneWidget);
      final call = repo.analyses.last;
      expect(call['scenario']['next_semester']['context'], {
        'academic_year': 2026,
        'grade': 2,
        'semester': 2,
      });
      expect(
        call['scenario']['next_semester']['courses'][0]['subject_name'],
        '합성 수학',
      );
      expect(call['csat'], {
        'source_kind': 'scenario',
        'areas': {'korean': 2},
      });
      expect(repo.analyses[0], repo.analyses[1]);
      expect(grades.unexpectedCalls, 0);
      expect(
        jsonEncode({
          'context': grades.row.context,
          'values': grades.row.values,
          'revision': grades.row.revision,
        }),
        before,
      );
      await reach(t, input('학점'), delta: 350);
      await t.enterText(input('학점'), '4');
      await t.pumpAndSettle();
      expect(find.text('91.90점'), findsNothing);
    },
  );
  testWidgets('late analysis response is discarded after screen disposal', (
    t,
  ) async {
    final repo = FakeAdmissionRepository()
      ..pending = Completer<AdmissionAnalysis>();
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AdmissionAnalysisPage(
            repository: repo,
            grades: ReadOnlyGradeProbe(),
            catalog: repo.catalogRows.first,
          ),
        ),
      ),
    );
    await t.pump();
    await t.pumpWidget(const SizedBox.shrink());
    repo.pending!.complete(AdmissionAnalysis(actualServiceFixture()));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('86.50점'), findsNothing);
  });
  testWidgets('360px and 200 percent catalog analysis scenario remain usable', (
    t,
  ) async {
    final repo = FakeAdmissionRepository();
    final grades = ReadOnlyGradeProbe();
    await mount(
      t,
      AdmissionCatalogPage(catalog: repo.catalogRows, preview: true),
      scale: 2,
    );
    await reach(t, find.text('이 전형 선택').last);
    expect(t.takeException(), isNull);
    await mount(
      t,
      AdmissionAnalysisPage(
        repository: repo,
        grades: grades,
        catalog: repo.catalogRows.first,
      ),
      scale: 2,
    );
    await reach(t, find.text('공식 자료와 계산 범위'));
    expect(t.takeException(), isNull);
    await mount(
      t,
      AdmissionScenarioPage(
        repository: repo,
        grades: grades,
        catalog: repo.catalogRows.first,
      ),
      scale: 2,
    );
    await fillPlan(t);
    await reach(t, find.text('시뮬레이션 실행'));
    await t.tap(find.text('시뮬레이션 실행'));
    await t.pumpAndSettle();
    await reach(t, find.text('91.90점').first, delta: -350);
    expect(t.takeException(), isNull);
    expect(grades.unexpectedCalls, 0);
  });
  testWidgets(
    'native admissions review screenshots use explicitly synthetic student fixture',
    (t) async {
      final repo = FakeAdmissionRepository();
      final grades = ReadOnlyGradeProbe();
      await repo.saveGoal(
        id: 'synthetic-goal',
        expectedRevision: 0,
        requestId: 'synthetic-request',
        catalogId: repo.catalogRows.first.id,
      );
      await mount(
        t,
        AdmissionGoalsPage(repository: repo, grades: grades),
        width: 390,
      );
      await shot(t, 'goals');
      await mount(
        t,
        AdmissionCatalogPage(catalog: repo.catalogRows, preview: true),
      );
      await shot(t, 'catalog');
      await mount(
        t,
        AdmissionAnalysisPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
      );
      await shot(t, 'analysis');
      await mount(
        t,
        AdmissionScenarioPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
      );
      await fillPlan(t);
      await reach(t, find.text('시뮬레이션 실행'));
      await t.tap(find.text('시뮬레이션 실행'));
      await t.pumpAndSettle();
      await reach(t, find.text('91.90점').first, delta: -350);
      await shot(t, 'scenario');
      await mount(
        t,
        AdmissionScenarioPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
        scale: 2,
      );
      await fillPlan(t);
      await reach(t, find.text('시뮬레이션 실행'));
      await shot(t, 'scenario-200');
    },
  );
  testWidgets(
    'score hierarchy uses shared 38sp and keeps technical source detail behind info',
    (t) async {
      final repo = FakeAdmissionRepository();
      await mount(
        t,
        AdmissionAnalysisPage(
          repository: repo,
          grades: ReadOnlyGradeProbe(),
          catalog: repo.catalogRows.first,
        ),
      );
      expect(t.widget<Text>(find.text('86.50점')).style!.fontSize, 38);
      expect(find.text('교과 환산점수'), findsOneWidget);
      expect(find.textContaining('교과 A'), findsNothing);
      expect(find.text('2028학년도 · 서울캠퍼스'), findsOneWidget);
      expect(find.textContaining('공식 기준이 확인되지 않은'), findsNothing);
      await t.tap(find.byTooltip('환산점수 안내'));
      await t.pumpAndSettle();
      expect(find.text('공식 자료 열기'), findsOneWidget);
      expect(find.textContaining('공식 기준이 확인되지 않은'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    '360 and390 result screenshots with readable ranked rows and 200pct',
    (t) async {
      final repo = FakeAdmissionRepository();
      for (final width in [360.0, 390.0]) {
        await mount(
          t,
          AdmissionAnalysisPage(
            repository: repo,
            grades: ReadOnlyGradeProbe(),
            catalog: repo.catalogRows.first,
          ),
          width: width,
        );
        await shot(t, 'analysis-${width.toInt()}');
        await reach(t, find.text('+5.40점'));
        await shot(t, 'improvements-${width.toInt()}');
        if (width == 390) {
          await Scrollable.ensureVisible(
            t.element(find.text('개선 우선순위')),
            alignment: 0,
          );
          await t.pumpAndSettle();
          await shot(t, 'priorities-390');
        }
      }
      await mount(
        t,
        AdmissionAnalysisPage(
          repository: repo,
          grades: ReadOnlyGradeProbe(),
          catalog: repo.catalogRows.first,
        ),
        scale: 2,
      );
      await reach(t, find.text('86.50점'));
      await shot(t, 'analysis-200');
      await reach(t, find.text('+5.40점'));
      await shot(t, 'improvements-200');
    },
  );

  testWidgets(
    'scenario keyboard and advanced inputs keep spacing and actual grade read only',
    (t) async {
      final repo = FakeAdmissionRepository();
      final grades = ReadOnlyGradeProbe();
      await mount(
        t,
        AdmissionScenarioPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
        width: 390,
      );
      await fillPlan(t);
      await reach(t, find.text('과목 상세'));
      await t.tap(find.text('과목 상세'));
      await t.pumpAndSettle();
      await reach(t, find.text('성취도 분포 가정 (선택)'));
      await t.tap(find.text('성취도 분포 가정 (선택)'));
      await t.pumpAndSettle();
      await reach(t, input('A 비율 (%)'));
      await t.enterText(input('A 비율 (%)'), '20');
      await reach(t, input('B 비율 (%)'));
      await t.enterText(input('B 비율 (%)'), '30');
      final a = t.getRect(input('A 비율 (%)'));
      final b = t.getRect(input('B 비율 (%)'));
      expect(b.top - a.bottom, greaterThanOrEqualTo(16));
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      await t.ensureVisible(input('B 비율 (%)'));
      await t.pumpAndSettle();
      await shot(t, 'scenario-keyboard');
      expect(t.takeException(), isNull);
      t.view.resetViewInsets();
      await reach(t, find.text('시뮬레이션 실행'));
      expect(
        t.getSize(find.widgetWithText(FilledButton, '시뮬레이션 실행')).height,
        greaterThanOrEqualTo(54),
      );
      await t.tap(find.text('시뮬레이션 실행'));
      await t.pumpAndSettle();
      final course =
          repo.analyses.last['scenario']['next_semester']['courses'][0];
      expect(course['achievement_distribution'], {'A': '20', 'B': '30'});
      expect(grades.unexpectedCalls, 0);
    },
  );
  testWidgets('normal and compact admissions screens render separately', (
    t,
  ) async {
    final repo = FakeAdmissionRepository();
    final grades = ReadOnlyGradeProbe();
    await repo.saveGoal(
      id: 'synthetic-goal',
      expectedRevision: 0,
      requestId: 'synthetic-request',
      catalogId: repo.catalogRows.first.id,
    );
    for (final width in [360.0, 390.0]) {
      await mount(
        t,
        AdmissionGoalsPage(repository: repo, grades: grades),
        width: width,
      );
      await shot(t, 'goals-${width.toInt()}');
      await mount(
        t,
        AdmissionCatalogPage(catalog: repo.catalogRows, preview: true),
        width: width,
      );
      await shot(t, 'catalog-${width.toInt()}');
      await mount(
        t,
        AdmissionScenarioPage(
          repository: repo,
          grades: grades,
          catalog: repo.catalogRows.first,
        ),
        width: width,
      );
      await fillPlan(t);
      await reach(t, find.text('목표 과목 1'), delta: -250);
      await shot(t, 'scenario-input-${width.toInt()}');
      await reach(t, find.text('시뮬레이션 실행'));
      await t.tap(find.text('시뮬레이션 실행'));
      await t.pumpAndSettle();
      await shot(t, 'scenario-result-${width.toInt()}');
    }
    await mount(
      t,
      AdmissionGoalsPage(repository: repo, grades: grades),
      scale: 2,
    );
    await reach(t, find.text('환산점수 보기'));
    await shot(t, 'goals-200');
    await mount(
      t,
      AdmissionCatalogPage(catalog: repo.catalogRows, preview: true),
      scale: 2,
    );
    await reach(t, find.text('이 전형 선택').first);
    await shot(t, 'catalog-200');
  });
  testWidgets(
    'saved target restores on new page and retry uses immutable same request',
    (t) async {
      final repo = FakeAdmissionRepository()..loseScenarioSave = true;
      final grades = ReadOnlyGradeProbe();
      Widget page() => AdmissionScenarioPage(
        repository: repo,
        grades: grades,
        catalog: repo.catalogRows.first,
      );
      await mount(t, page());
      await fillPlan(t);
      await reach(t, find.text('목표 저장'));
      await t.tap(find.text('목표 저장'));
      await t.pumpAndSettle();
      expect(repo.scenarioRows, hasLength(1));
      await reach(t, find.text('같은 요청으로 저장 재시도'));
      await t.tap(find.text('같은 요청으로 저장 재시도'));
      await t.pumpAndSettle();
      expect(repo.scenarioCommands, hasLength(2));
      expect(repo.scenarioCommands[0], repo.scenarioCommands[1]);
      await mount(t, page());
      expect(find.text('저장한 목표 · 수정 1'), findsOneWidget);
      await reach(t, input('과목명'));
      expect(t.widget<TextFormField>(input('과목명')).controller!.text, '합성 수학');
      await t.enterText(input('과목명'), '합성 수정 수학');
      await reach(t, find.text('목표 저장'));
      await t.tap(find.text('목표 저장'));
      await t.pumpAndSettle();
      expect(repo.scenarioRows.single.revision, 2);
      await mount(t, page());
      await shot(t, 'saved-target-restored-360');
      expect(find.text('저장한 목표 · 수정 2'), findsOneWidget);
      await reach(t, find.text('저장한 목표 삭제'));
      await t.tap(find.text('저장한 목표 삭제'));
      await t.pumpAndSettle();
      await t.tap(find.text('삭제').last);
      await t.pumpAndSettle();
      expect(repo.scenarioRows, isEmpty);
      expect(grades.unexpectedCalls, 0);
      expect(grades.row.revision, 3);
    },
  );
  testWidgets(
    'current target comparison graphs render at compact normal and 200 percent',
    (t) async {
      if (!render) return;
      for (final setting in [(360.0, 1.0), (390.0, 1.0), (360.0, 2.0)]) {
        final repo = FakeAdmissionRepository();
        final grades = ReadOnlyGradeProbe();
        await mount(
          t,
          AdmissionScenarioPage(
            repository: repo,
            grades: grades,
            catalog: repo.catalogRows.first,
          ),
          width: setting.$1,
          scale: setting.$2,
        );
        await fillPlan(t);
        await reach(t, find.text('시뮬레이션 실행'));
        await t.tap(find.text('시뮬레이션 실행'));
        await t.pumpAndSettle();
        await reach(t, find.text('현재와 목표 비교'), delta: -250);
        expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
        await shot(
          t,
          'comparison-${setting.$1.toInt()}-${setting.$2 == 2 ? '200' : 'normal'}',
        );
        await reach(t, find.text('목표 저장'));
        await t.tap(find.text('목표 저장'));
        await t.pumpAndSettle();
        await mount(
          t,
          AdmissionScenarioPage(
            repository: repo,
            grades: grades,
            catalog: repo.catalogRows.first,
          ),
          width: setting.$1,
          scale: setting.$2,
        );
        await shot(
          t,
          'restored-${setting.$1.toInt()}-${setting.$2 == 2 ? '200' : 'normal'}',
        );
      }
    },
  );
}
