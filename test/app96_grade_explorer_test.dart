import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/grade_explorer.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart'
    show GradeAnalysis;
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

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
  testWidgets('isolated grade assumptions, chart and table, large type', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final repo = MemoryGradeRepository('synthetic');
    for (var i = 0; i < 3; i++) {
      await repo.save(
        id: 'synthetic-$i',
        expectedRevision: 0,
        requestId: 'seed-$i',
        context: {
          'entry_year': 2025,
          'academic_year': 2025,
          'grade': 1,
          'semester': 1,
          'curriculum': '2022',
          'school_office': 'SYNTHETIC',
          'school_code': '01',
        },
        values: {
          'subject_name': ['수학', '영어', '과학'][i],
          'subject_group': ['수학', '영어', '과학'][i],
          'category': 'general',
          'scheme': 'rank5',
          'credits': [4, 4, 2][i],
          'rank_grade': [3, 2, 4][i],
        },
      );
    }
    final boundary = GlobalKey();
    Future<void> mount(Widget child, {double scale = 1}) async {
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light.copyWith(
              textTheme: AppTheme.light.textTheme.apply(
                fontFamily: 'PreviewKorean',
              ),
              appBarTheme: AppTheme.light.appBarTheme.copyWith(
                titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                    ?.copyWith(fontFamily: 'PreviewKorean'),
              ),
              chipTheme: AppTheme.light.chipTheme.copyWith(
                labelStyle: const TextStyle(
                  fontFamily: 'PreviewKorean',
                  color: AppTokens.textPrimary,
                ),
                secondaryLabelStyle: const TextStyle(
                  fontFamily: 'PreviewKorean',
                ),
              ),
            ),
            builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: w!,
            ),
            home: RepaintBoundary(
              key: boundary,
              child: Scaffold(
                appBar: AppBar(
                  toolbarHeight: 32,
                  title: const Text(
                    '합성 검수 · 실제 학생 아님',
                    style: AppTokens.caption,
                  ),
                ),
                body: child,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    Future<void> shot(String name) async {
      expect(t.takeException(), isNull);
      if (!render) return;
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory('/private/tmp/ls4-ux/grades')
          ..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String text) async {
      final f = find.text(text).hitTestable().first;
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await mount(GradeAnalysis(repository: repo));
    await Scrollable.ensureVisible(
      t.element(find.text('교과 분석 · 시뮬레이터')),
      alignment: 0.12,
    );
    await t.pumpAndSettle();
    await tap('교과 분석 · 시뮬레이터');
    expect(find.text('교과별 성적 차이 2.00등급'), findsOneWidget);
    await shot('subjects');
    await tap('표 보기');
    expect(find.text('그래프 보기'), findsOneWidget);
    await tap('성적 시뮬레이터');
    expect(find.text('예상 평균 2.80등급'), findsOneWidget);
    await t.ensureVisible(find.byType(DropdownButton<int>).at(1));
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButton<int>).at(1));
    await t.pumpAndSettle();
    await tap('예상 2등급');
    expect(find.text('예상 평균 2.40등급'), findsOneWidget);
    await Scrollable.ensureVisible(
      t.element(find.text('예상 평균 2.40등급')),
      alignment: 0.22,
    );
    await t.pumpAndSettle();
    await shot('assumption');
    final goal = find.byType(TextField);
    await t.ensureVisible(goal);
    await t.enterText(goal, '5.01');
    await t.pumpAndSettle();
    expect(find.textContaining('1~5 범위'), findsOneWidget);
    await t.enterText(goal, '2.40');
    await t.pumpAndSettle();
    expect(find.text('실제 2.80 · 0.40등급 개선 필요'), findsOneWidget);
    expect(find.text('예상 2.40 · 목표와 같아요'), findsOneWidget);
    await Scrollable.ensureVisible(t.element(goal), alignment: 0.5);
    await t.pumpAndSettle();
    await shot('goal');
    await Scrollable.ensureVisible(
      t.element(find.text('시뮬레이션 초기화')),
      alignment: 0.3,
    );
    await t.pumpAndSettle();
    await tap('시뮬레이션 초기화');
    expect(find.text('예상 2.80 · 0.40등급 개선 필요'), findsOneWidget);
    expect(find.text('예상 평균 2.80등급'), findsOneWidget);
    expect((await repo.list()).every((r) => r.revision == 1), isTrue);
    final original = (await repo.list()).first;
    await repo.save(
      id: 'next',
      expectedRevision: 0,
      requestId: 'seed-next',
      context: {...original.context, 'semester': 2},
      values: {...original.values, 'rank_grade': 4},
    );
    final summary = (await repo.metrics()).firstWhere(
      (r) => r['group'] == 'overall',
    );
    expect((summary['prior_term'] as Map)['average'], 2.80);
    expect(summary['change'], 1.20);
    await mount(
      ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GradeExplorer(
            repository: repo,
            scheme: 'rank5',
            overall: (await repo.metrics()).firstWhere(
              (r) => r['group'] == 'overall',
            ),
          ),
        ],
      ),
      scale: 2,
    );
    await Scrollable.ensureVisible(
      t.element(find.text('성적 시뮬레이터')),
      alignment: 0.12,
    );
    await t.pumpAndSettle();
    await tap('성적 시뮬레이터');
    expect(t.takeException(), isNull);
    await t.enterText(find.byType(TextField), '3.5');
    await t.pumpAndSettle();
    expect(find.text('실제 4.00 · 0.50등급 개선 필요'), findsOneWidget);

    final mobile = MemoryGradeRepository('synthetic');
    final fixture = jsonDecode(
      File('test/fixtures/grade_mobile_v1.json').readAsStringSync(),
    );
    for (final item in fixture['courses'] as List) {
      await mobile.save(
        id: item['id'] as String,
        expectedRevision: 0,
        requestId: 'seed-${item["id"]}',
        context: item['context'] as Map<String, dynamic>,
        values: item['values'] as Map<String, dynamic>,
      );
    }
    Future<void> align(Finder f) async {
      if (f.evaluate().isEmpty) {
        await t.scrollUntilVisible(
          f,
          300,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await Scrollable.ensureVisible(t.element(f), alignment: 0.07);
      await t.pumpAndSettle();
    }

    for (final size in [1.0, 2.0]) {
      await mount(
        GradeAnalysis(key: UniqueKey(), repository: mobile),
        scale: size,
      );
      await shot('overview-${size.toInt()}');
      await align(find.text('교과 분석 · 시뮬레이터'));
      await tap('교과 분석 · 시뮬레이터');
      await align(find.text('성적 시뮬레이터'));
      await shot('strengths-${size.toInt()}');
      final trend = find.text('수학 · 3학기');
      await align(trend);
      await shot('trend-${size.toInt()}');
      await align(find.text('성적 시뮬레이터'));
      await tap('성적 시뮬레이터');
      expect(find.byKey(const ValueKey('grade-subject-13')), findsOneWidget);
      await align(goal);
      await t.enterText(goal, '2,25');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(t.widget<TextField>(goal).controller!.text, '2.25');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(find.text('목표 평균 2.25등급'), findsOneWidget);
      expect(find.text('예상 평균 2.58등급'), findsOneWidget);
      expect(find.text('다시 불러오기'), findsNothing);
      final effect = find.textContaining('시뮬레이션 · ');
      await align(effect);
      await shot('twelve-before-${size.toInt()}');
      final math = find.byKey(const ValueKey('grade-subject-2'));
      await align(math);
      await t.tap(math);
      await t.pumpAndSettle();
      await tap('예상 1등급');
      expect(find.text('예상 평균 2.45등급'), findsOneWidget);
      await align(effect);
      await shot('twelve-after-${size.toInt()}');
      await align(find.text('과목별 내신 반영 효과'));
      await shot('effects-${size.toInt()}');
      const bulk = '선택 범위 모두 실제보다 한 등급 올리기';
      await align(find.text(bulk));
      await tap(bulk);
      expect(find.text('예상 평균 2.45등급'), findsNothing);
      expect(find.text('목표 평균 2.25등급'), findsOneWidget);
      await align(find.text('융합과학 탐구와 지속가능한 미래'));
      await shot('long-name-${size.toInt()}');
      await align(find.text('시뮬레이션 초기화'));
      await tap('시뮬레이션 초기화');
      expect(find.text('예상 평균 2.58등급'), findsOneWidget);
      expect((await mobile.list()).every((r) => r.revision == 1), isTrue);
    }
  }, skip: !const bool.fromEnvironment('APP96_QA'));
}
