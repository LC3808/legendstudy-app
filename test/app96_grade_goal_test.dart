import 'dart:convert';

import 'package:legendstudy_app/features/internal_grades/grade_explorer.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart'
    show GradeAnalysis;
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';

class GoalRepo extends MemoryGradeRepository implements GradeTargetStore {
  GoalRepo() : super('synthetic');
  final targets = <String, Map<String, dynamic>>{};
  @override
  Future<Object?> gradeTarget(Map<String, dynamic> a) async {
    final k = a['p_subject'] as String;
    final last = targets[k] ?? {'revision': 0};
    if (!a.containsKey('p_expected')) return last;
    if (last['revision'] != a['p_expected']) throw StateError('conflict');
    return targets[k] = {
      'revision': (a['p_expected'] as int) + 1,
      'target_hundredths': a['p_target'],
      'deleted': a['p_delete'],
      'subject_group': k,
      'academic_year': a['p_year'],
      'semester': a['p_semester'],
      'scale': a['p_scale'],
      'recorded_at': '2026-12-23T12:00:00Z',
    };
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
  if (!Platform.isIOS && !Platform.isAndroid) {
    final fixture = jsonDecode(
      File('test/fixtures/grade_trend_v1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    testWidgets('shared grade trend G4 G5 G6 includes skipped semester', (
      t,
    ) async {
      final repo = GoalRepo();
      for (final row
          in (fixture['courses'] as List).cast<Map<String, dynamic>>()) {
        await repo.save(
          id: row['id'] as String,
          expectedRevision: 0,
          requestId: row['id'] as String,
          context: row['context'] as Map<String, dynamic>,
          values: row['values'] as Map<String, dynamic>,
        );
      }
      final overall = (await repo.metrics()).firstWhere(
        (r) => r['group'] == 'overall',
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: GradeExplorer(
                repository: repo,
                scheme: 'rank5',
                overall: overall,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.pumpAndSettle();
      for (final key in ['g4', 'g5', 'g6']) {
        expect(find.text(fixture[key] as String), findsOneWidget);
      }
    });
  }
  testWidgets(
    'grade goal write update delete with conflict and original preserved',
    (t) async {
      final device = Platform.isIOS || Platform.isAndroid;
      Future<void> settle() async {
        if (!device) {
          await t.pumpAndSettle();
          return;
        }
        // A live cursor, unlike the fake test clock, may never settle.
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        await t.pump(const Duration(milliseconds: 150));
      }

      if (!device) {
        t.view.physicalSize = const Size(360, 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
      }
      final repo = GoalRepo();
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
        await settle();
      }

      Future<void> shot(String name) async {
        expect(t.takeException(), isNull);
        if (!render) return;
        await settle();
        await t.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('/private/tmp/app96-grade-shared-$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      Future<void> tap(String text) async {
        if (device) debugPrint('APP96 QA tap $text');
        final f = find.text(text).hitTestable().first;
        await t.tap(f);
        await settle();
      }

      await mount(GradeAnalysis(repository: repo));
      await Scrollable.ensureVisible(
        t.element(find.text('교과 분석 · 시뮬레이터')),
        alignment: 0.12,
      );
      await settle();
      await tap('교과 분석 · 시뮬레이터');
      await tap('성적 시뮬레이터');
      final input = find.byType(TextField);
      Future<void> press(String label) async {
        await Scrollable.ensureVisible(
          t.element(find.text(label)),
          alignment: 0.5,
        );
        await settle();
        await tap(label);
      }

      await Scrollable.ensureVisible(t.element(input), alignment: 0.45);
      await settle();
      if (device && const bool.fromEnvironment('APP96_NATIVE_IME')) {
        final keyboard = t.binding.testTextInput;
        keyboard.unregister();
        try {
          await t.tap(input);
          for (var i = 0; i < 20 && t.view.viewInsets.bottom == 0; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          await settle();
          final bottom =
              (t.view.physicalSize.height - t.view.viewInsets.bottom) /
              t.view.devicePixelRatio;
          debugPrint(
            'APP96 native keyboard inset ${t.view.viewInsets.bottom} field bottom ${t.getBottomLeft(input).dy} visible height $bottom',
          );
          expect(t.view.viewInsets.bottom, greaterThan(0));
          expect(t.getBottomLeft(input).dy, lessThanOrEqualTo(bottom));
          expect(t.widget<TextField>(input).keyboardType.decimal, isTrue);
        } finally {
          FocusManager.instance.primaryFocus?.unfocus();
          await settle();
          keyboard.register();
        }
      }
      await t.enterText(input, '2.40');
      await settle();
      await press('목표 저장');
      expect(find.text('저장된 목표 2.40등급'), findsOneWidget);
      await Scrollable.ensureVisible(t.element(input), alignment: 0.38);
      await settle();
      await shot('saved');
      await t.enterText(input, '2.30');
      await settle();
      await press('목표 수정');
      expect(repo.targets['']!['revision'], 2);
      repo.targets['']!['revision'] = 3;
      await press('목표 삭제');
      expect(find.textContaining('목표를 확인하지'), findsOneWidget);
      await press('다시 불러오기');
      await press('목표 삭제');
      expect(repo.targets['']!['deleted'], true);
      expect((await repo.list()).every((r) => r.revision == 1), isTrue);
    },
    skip:
        !const bool.fromEnvironment('APP96_GOALS') ||
        !const bool.fromEnvironment('APP96_QA'),
  );
}
