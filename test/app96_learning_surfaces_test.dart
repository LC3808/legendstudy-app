import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/essay/essay_growth_page.dart';
import 'package:legendstudy_app/features/essay/evaluation_report.dart';
import 'package:legendstudy_app/features/essay/shared_history.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights_page.dart';
import 'package:legendstudy_app/internal_lab_preview_data.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/trends/study_trend_page.dart';
import 'package:legendstudy_app/features/study/trends/study_trends.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

EvaluationReport _round(bool last) => EvaluationReport(
  id: last ? 'b/q1' : 'a/q1',
  priorId: last ? 'a/q1' : null,
  answer: '',
  question: '',
  summary: '',
  rubric: [
    EvaluationCriterion(
      'structure',
      '글의 구성',
      'SATISFIED',
      last ? 4 : 3,
      '주장을 앞에 두었어요.',
    ),
    EvaluationCriterion(
      'evidence',
      '근거 제시',
      'NEEDS_IMPROVEMENT',
      last ? 3 : 2,
      '제시문에서 근거를 찾아 보세요.',
    ),
  ],
  strengths: const [],
  weaknesses: const [],
  actions: const ['주장을 뒷받침하는 문장을 제시문에서 하나 더 찾아 보세요.'],
  nextSteps: const [],
  pins: const ['same'],
  previousReviews: last
      ? const [
          {'outcome': 'resolved'},
          {'outcome': 'improved', 'reason': '근거가 조금 더 필요해요.'},
          {'outcome': 'unknown'},
        ]
      : const [],
);

void main() {
  const capture = bool.fromEnvironment('UI_RENDER');
  if (capture) {
    setUpAll(() async {
      for (final family in ['Roboto', 'Ahem', 'Pretendard', 'CorePreview']) {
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
  }
  for (final scale in [1.0, 2.0]) {
    for (final screen in ['essay', 'study', 'subjects']) {
      testWidgets('Full $screen page with synthetic records ($scale)', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(
          scale == 1 ? 390 : 360,
          screen == 'essay'
              ? (scale == 1 ? 1720 : 3500)
              : (scale == 1 ? 2730 : 5100),
        );
        addTearDown(tester.view.reset);
        final f = jsonDecode(
          File('test/fixtures/study_execution_v1.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        final now = DateTime.parse(f['asOf'] as String).millisecondsSinceEpoch;
        final rows = (f['rows'] as List)
            .cast<Map<String, dynamic>>()
            .map(StudyRecord.fromJson)
            .toList();
        final study = StudyController(
          TestClock()..utc = now,
          TestStore(),
          () => TestRepo('student'),
          ticking: false,
        );
        study.identity('student', resolved: true);
        await study.settled;
        await study.setStudyGoals(30, 60);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith(
                (ref) => Stream.value(const AuthStatus('student')),
              ),
              studyControllerProvider.overrideWith((ref) => study),
              trendRemoteProvider.overrideWith((ref, range) async => rows),
              sharedEssayHistoryProvider('student').overrideWith(
                (ref) async => [
                  for (final id in ['a', 'b'])
                    SharedEssayRecord(
                      id: id,
                      math: false,
                      exam: true,
                      at: DateTime.utc(2026, 10, id == 'a' ? 20 : 21),
                      rewrite: id == 'b',
                      examData: {
                        'exam_id': 'demo',
                        'university': '예시대학교',
                        'displayExam': '2026학년도 수시 논술',
                        if (id == 'b') 'parent_id': 'a',
                        'question_ids': ['q1'],
                        'questions': [
                          {'dbQuestionId': 'q1', 'label': '1번 문항'},
                        ],
                      },
                      evaluations: [
                        {'id': '$id/q1', 'state': 'COMPLETED'},
                      ],
                    ),
                ],
              ),
              growthReportReaderProvider.overrideWithValue(
                (owner, rounds) async => {
                  'q1': [_round(false), _round(true)],
                },
              ),
            ],
            child: RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: capture
                    ? AppTheme.light.copyWith(
                        chipTheme: AppTheme.light.chipTheme.copyWith(
                          labelStyle: const TextStyle(
                            color: Color(0xff162943),
                            fontFamily: 'CorePreview',
                          ),
                        ),
                        appBarTheme: AppTheme.light.appBarTheme.copyWith(
                          titleTextStyle: AppTheme.light.textTheme.titleLarge
                              ?.copyWith(fontFamily: 'CorePreview'),
                        ),
                        textTheme: AppTheme.light.textTheme.apply(
                          fontFamily: 'CorePreview',
                        ),
                      )
                    : AppTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: switch (screen) {
                  'essay' => const EssayGrowthPage(),
                  'study' => const Scaffold(body: StudyTrendPage()),
                  _ => LearningInsightsPage(
                    repository: MemoryGradeRepository('synthetic'),
                    preview: true,
                    previewData: internalLabInsightPreviewData(),
                  ),
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('APP96_QA')) {
          if (screen == 'essay') {
            expect(find.text('첨삭 결과와 다시 쓰기 안내'), findsOneWidget);
            expect(find.textContaining('판단 불가 1개'), findsOneWidget);
            await tester.tap(find.text('대학별 학습 현황'));
          } else if (screen == 'study') {
            expect(find.textContaining('학습 계획 달성률 48%'), findsOneWidget);
            expect(find.text('최근 7일'), findsOneWidget);
            expect(find.text('총 42분'), findsOneWidget);
            expect(find.byKey(const Key('study-average-label')), findsNothing);
            expect(find.textContaining('주간 32분'), findsOneWidget);
            await tester.tap(find.text('과목별 공부시간과 계획'));
          } else {
            expect(find.text('과목별로 살펴보기'), findsOneWidget);
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        if (capture) {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final img = await render.toImage(pixelRatio: 1.5);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            final out = Directory('/private/tmp/ls4-ux/learning')
              ..createSync(recursive: true);
            File('${out.path}/$screen-$scale.png')
                .writeAsBytesSync(bytes!.buffer.asUint8List());
            img.dispose();
          });
        }
        await tester.pumpWidget(const SizedBox.shrink());
        if (screen != 'study') study.dispose();
      });
    }
  }
}
