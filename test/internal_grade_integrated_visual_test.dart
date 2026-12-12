import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/grade_batch_page.dart';
import 'package:legendstudy_app/features/internal_grades/grade_registration_page.dart';
import 'package:legendstudy_app/features/internal_grades/learning_overview_card.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights_page.dart';
import 'package:legendstudy_app/features/internal_grades/grade_home_page.dart';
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
  testWidgets(
    'integrated home batch analysis empty and large text native evidence',
    (t) async {
      t.view.physicalSize = const Size(360, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final repo = MemoryGradeRepository('synthetic');
      for (var i = 0; i < 4; i++) {
        await repo.save(
          id: 'synthetic-$i',
          expectedRevision: 0,
          requestId: 'seed-$i',
          context: {
            'entry_year': 2025,
            'academic_year': i < 2 ? 2025 : 2026,
            'grade': i < 2 ? 1 : 2,
            'semester': i < 2 ? 2 : 1,
            'curriculum': '2022',
            'school_office': 'SYNTHETIC',
            'school_code': '01',
          },
          values: {
            'subject_name': i.isEven ? '국어' : '수학',
            'subject_group': i.isEven ? '국어' : '수학',
            'category': 'general',
            'scheme': 'rank5',
            'credits': i.isEven ? 3 : 4,
            'rank_grade': i < 2 ? (i.isEven ? 3 : 4) : (i.isEven ? 2 : 3),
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
        const batchOnly = bool.fromEnvironment('BATCH_RENDER_ONLY');
        if (batchOnly && name != 'batch' && name != 'batch-200') return;
        await t.pumpAndSettle();
        await t.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('wiki/assets/internal-lab-ui-quality/after/integrated-$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await mount(
        GradeHome(
          repository: repo,
          targetPage: const Scaffold(),
          targetSummary: '연세대학교 · 국어국문학과',
          learningSummary: LearningOverviewCard(
            repository: repo,
            preview: true,
            compact: true,
          ),
          studyInsights: LearningInsightsPage(repository: repo, preview: true),
        ),
      );
      await shot('home');
      t.view.physicalSize = const Size(390, 900);
      await t.pumpAndSettle();
      await shot('home-390');
      await t.drag(find.byType(ListView).first, const Offset(0, -500));
      await t.pumpAndSettle();
      await shot('home-lower-390');
      await mount(const GradeRegistrationPage());
      await shot('registration-390');
      t.view.physicalSize = const Size(360, 900);
      await t.pumpAndSettle();
      await shot('registration-360');
      await mount(const GradeRegistrationPage(), scale: 2);
      await shot('registration-200');
      await mount(
        GradeBatchPage(
          repository: repo,
          initialContext: {...(await repo.list()).last.context, 'semester': 2},
          initialRows: [
            {
              'subject_name': '국어',
              'scheme': 'rank5',
              'credits': 3,
              'rank_grade': 2,
            },
            {
              'subject_name': '수학',
              'scheme': 'rank5',
              'credits': 4,
              'rank_grade': 3,
            },
          ],
        ),
      );
      await shot('batch');
      await t.ensureVisible(find.byKey(const ValueKey('batch-subject-0')));
      await t.tap(find.byKey(const ValueKey('batch-subject-0')));
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      await shot('batch-keyboard');
      expect(find.byKey(const ValueKey('batch-subject-0')), findsOneWidget);
      t.view.resetViewInsets();
      FocusManager.instance.primaryFocus?.unfocus();
      await mount(GradeAnalysis(repository: repo));
      await shot('analysis');
      await t.tap(find.text('교과별'));
      await t.pumpAndSettle();
      await shot('subjects');
      await t.tap(find.text('학기 추이'));
      await t.pumpAndSettle();
      await shot('trend');
      await mount(GradeHome(repository: MemoryGradeRepository('empty')));
      await shot('empty');
      await mount(GradeHome(repository: repo), scale: 2);
      await shot('home-200');
      await mount(
        GradeBatchPage(
          repository: repo,
          initialContext: (await repo.list()).last.context,
          initialRows: [
            {
              'subject_name': '국어',
              'scheme': 'rank5',
              'credits': 3,
              'rank_grade': 2,
            },
          ],
        ),
        scale: 2,
      );
      await shot('batch-200');
    },
  );
}
