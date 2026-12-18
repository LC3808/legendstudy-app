import 'dart:io';
import 'dart:ui' as ui;

import 'package:legendstudy_app/features/study/scoring/scoring_display_title.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/lab/lab_page.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/presentation/mock_exam_panel.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_pages.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_result_view.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';

import 'package:legendstudy_app/features/study/scoring/scoring_repository.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'mock_scoring_test.dart' show FakeScoring, availability;
import 'mock_exam_test.dart' show TestAlerts;
import 'mock_result_history_test.dart' show HistoryFake, resultRow;

class PreviewScoring extends FakeScoring {
  PreviewScoring() : super(null);
  @override
  Future<List<ScoringPaper>> availablePapers() async => [
    ScoringPaper(
      availability(45),
      '2026년 6월 고2 모의고사',
      year: 2026,
      grade: 2,
      month: 6,
      examId: 'preview',
      subjectLabel: '국어',
      subjectCode: 'korean',
    ),
  ];
}

Future<void> Function(String, WidgetTester)? nativeCapture;

void main() {
  test('verified exam metadata omits missing date and duplicate identity', () {
    expect(
      scoringExamContext(
        '2027학년도 고3 6월 모의평가',
        gradeLevel: 3,
        academicYear: 2027,
      ),
      isEmpty,
    );
    expect(
      scoringExamContext(
        '6월 모의평가',
        gradeLevel: 3,
        academicYear: 2027,
        examDate: '2026-06-04',
      ),
      '2026-06-04 · 고3 · 2027학년도',
    );
    expect(
      scoringExamContext(
        '2026년 6월 고등학교 2학년 시험',
        gradeLevel: 2,
        academicYear: 2026,
      ),
      '2026학년도',
    );
    expect(
      scoringExamContext(
        '2026학년도 고2 시험',
        gradeLevel: 2,
        academicYear: 2026,
        examDate: '  ',
      ),
      isEmpty,
    );
    expect(scoringExamContext('고1 모의고사', gradeLevel: 1), isEmpty);
    expect(scoringExamContext('시험', examDate: null), isEmpty);
    expect(scoringExamContext('고10 시험', gradeLevel: 1), '고1');
  });
  const render = bool.fromEnvironment('UI_RENDER');
  const stage = String.fromEnvironment('UI_STAGE', defaultValue: 'after');
  setUpAll(() async {
    if (!render) return;
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('PreviewKorean')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
  });
  for (final size in [(390.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    if ((stage == 'before' || nativeCapture != null) && size.$1 != 390) {
      continue;
    }
    for (final name in [
      '01-lab',
      '02-scores',
      '03-empty',
      '04-setup',
      '05-running',
      '06-omr',
      '07-result',
    ]) {
      testWidgets(
        'APP90 $name ${size.$1}px ${size.$2}x actual Flutter presentation',
        (t) async {
          if (nativeCapture == null) {
            t.view.physicalSize = Size(size.$1, 844);
            t.view.devicePixelRatio = 1;
            t.platformDispatcher.textScaleFactorTestValue = size.$2;
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
            addTearDown(t.view.resetPhysicalSize);
            addTearDown(t.view.resetDevicePixelRatio);
          }
          final clock = TestClock();
          final c = StudyController(
            clock,
            TestStore(),
            () => TestRepo('A'),
            ticking: false,
            scoringRepository: () => PreviewScoring(),
          );
          c.identity(null, resolved: true);
          await c.settled;
          final history = HistoryFake('A');
          history.rows = name == '03-empty'
              ? []
              : [
                  for (var n = 1; n <= 2; n++)
                    MockResultRecord.fromJson({
                      ...resultRow(id: 'fixture-$n'),
                      'attempt_number': n,
                      'raw_score': n == 1 ? 86 : 88,
                    }),
                ];
          if (['05-running', '06-omr', '07-result'].contains(name)) {
            await c.configureScoring(availability(45));
            c.configureMock(const MockSetup('2026년 6월 고2 모의고사', '국어', 4800));
            await c.startMock();
            for (var n = 1; n <= 8; n++) {
              await c.selectAnswer(n, n % 3 == 0 ? 2 : 1);
            }
            if (name == '07-result') {
              await c.end();
              await c.sync();
              await c.settled;
            }
          }
          final frame = GlobalKey();
          Widget body;
          if (name == '01-lab') {
            body = const LabPage();
          } else if (name == '02-scores' || name == '03-empty') {
            body = SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: MockResultsPanel(owner: 'A', study: c),
            );
          } else if (name == '06-omr') {
            body = AnswerEntryPage(study: c);
          } else if (name == '07-result') {
            body = SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ScoringResultView(attempt: c.attempts.single, guest: true),
            );
          } else {
            body = SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ListenableBuilder(
                listenable: c,
                builder: (context, _) => MockExamPanel(
                  study: c,
                  start: c.startMock,
                  notifications: TestAlerts(),
                  startBusy: false,
                ),
              ),
            );
          }
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                authStateProvider.overrideWith(
                  (ref) => Stream.value(const AuthStatus(null)),
                ),
                mockResultRepositoryProvider.overrideWithValue(() => history),
                studyControllerProvider.overrideWith((ref) => c),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light.copyWith(
                  chipTheme: AppTheme.light.chipTheme.copyWith(
                    labelStyle: AppTheme.light.chipTheme.labelStyle?.copyWith(
                      fontFamily: render ? 'PreviewKorean' : null,
                    ),
                  ),
                  appBarTheme: AppTheme.light.appBarTheme.copyWith(
                    titleTextStyle:
                        (AppTheme.light.appBarTheme.titleTextStyle ??
                                AppTheme.light.textTheme.titleLarge)
                            ?.copyWith(
                              fontFamily: render ? 'PreviewKorean' : null,
                            ),
                  ),
                  textTheme: AppTheme.light.textTheme.apply(
                    fontFamily: render ? 'PreviewKorean' : null,
                  ),
                ),
                home: RepaintBoundary(
                  key: frame,
                  child: Scaffold(
                    appBar: name == '06-omr' || name == '01-lab'
                        ? null
                        : AppBar(
                            title: Text(
                              name == '01-lab'
                                  ? 'LegendStudy+'
                                  : name.contains('scores') ||
                                        name.contains('empty')
                                  ? '수능 LAB'
                                  : name == '07-result'
                                  ? '채점 결과'
                                  : '학습',
                            ),
                          ),
                    body: body,
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          if (name == '04-setup') {
            for (final pick in [
              ('official-year-null', '2026년'),
              ('official-grade-null', '고2'),
              ('official-month-null', '6월'),
            ]) {
              final f = find.byKey(ValueKey(pick.$1));
              await t.ensureVisible(f);
              await t.tap(f);
              await t.pumpAndSettle();
              await t.tap(find.text(pick.$2).last);
              await t.pumpAndSettle();
            }
            final subject = find.widgetWithText(ChoiceChip, '국어');
            await t.ensureVisible(subject);
            await t.tap(subject);
            await t.pumpAndSettle();
            await t.drag(
              find.byType(SingleChildScrollView).first,
              const Offset(0, 2000),
            );
            await t.pumpAndSettle();
          }
          expect(t.takeException(), isNull);
          if (nativeCapture != null) await nativeCapture!(name, t);
          if (render) {
            await t.runAsync(() async {
              final image =
                  await (frame.currentContext!.findRenderObject()
                          as RenderRepaintBoundary)
                      .toImage(pixelRatio: 2);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final dir = Directory('/private/tmp/app90-ui-$stage')
                ..createSync(recursive: true);
              File(
                '${dir.path}/$name-${size.$1.toInt()}-${size.$2.toInt()}x.png',
              ).writeAsBytesSync(data!.buffer.asUint8List());
              image.dispose();
            });
          }
          // Reach and operate core controls; absence of overflow alone is insufficient.
          if (name == '02-scores') {
            expect(find.text('86 / 100점'), findsOneWidget);
            expect(find.text('예상 2등급'), findsNWidgets(2));
            final filter = find.byType(DropdownButton<int>).first;
            await t.ensureVisible(filter);
            expect(filter.hitTestable(), findsOneWidget);
            await t.tap(filter);
            await t.pumpAndSettle();
            expect(find.text('2026년').last.hitTestable(), findsOneWidget);
            await t.tap(find.text('2026년').last);
            await t.pumpAndSettle();
            expect(history.queries.last.year, 2026);
          } else if (name == '04-setup') {
            final start = find.widgetWithText(FilledButton, '시험 시작');
            await t.ensureVisible(start);
            expect(start.hitTestable(), findsOneWidget);
            await t.tap(start);
            await t.pumpAndSettle();
            expect(c.draft, isNotNull);
          } else if (name == '06-omr') {
            final option = find.byKey(const ValueKey('answer-9-5'));
            await t.ensureVisible(option);
            expect(option.hitTestable(), findsOneWidget);
            await t.tap(option);
            await t.pumpAndSettle();
            expect(c.draft!.answers!.answers[8], 5);
            expect(find.text('답안 9 / 45'), findsOneWidget);
            final submit = find.widgetWithText(FilledButton, '제출하고 채점하기');
            await t.ensureVisible(submit);
            expect(submit.hitTestable(), findsOneWidget);
            await t.tap(submit);
            await t.pumpAndSettle();
            expect(find.text('시험을 제출할까요?'), findsOneWidget);
          } else if (name == '07-result') {
            final score = c.attempts.single.result!;
            expect(
              find.text('${score.rawScore} / ${score.maxScore}점'),
              findsOneWidget,
            );
            final answers = find.widgetWithText(FilledButton, '답안 확인');
            await t.ensureVisible(answers);
            expect(answers.hitTestable(), findsOneWidget);
            await t.tap(answers);
            await t.pumpAndSettle();
            expect(find.byType(ScoringAnswersPage), findsOneWidget);
          } else if (name == '05-running') {
            final handle = t.ensureSemantics();
            final timer = find.bySemanticsLabel('남은 시험 시간');
            expect(timer, findsOneWidget);
            expect(t.getSemantics(timer).getSemanticsData().value, '80분');
            expect(
              t
                  .getSemantics(timer)
                  .getSemanticsData()
                  .flagsCollection
                  .isLiveRegion,
              isFalse,
            );
            expect(find.bySemanticsLabel('01:20:00'), findsNothing);
            clock.advance(1000);
            await c.tick();
            await t.pumpAndSettle();
            expect(t.getSemantics(timer).getSemanticsData().value, '80분');
            expect(find.text('01:19:59'), findsOneWidget);
            handle.dispose();
          }
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
