import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';

import 'support/grade_fixture.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_note_host.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/study/presentation/study_page.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_result_view.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/focus/focus_service.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'mock_scoring_test.dart' show FakeScoring, availability;
import 'mock_result_history_test.dart' show HistoryFake, resultRow;
import 'study_focus_test.dart' show TestFocusService;
import 'mock_exam_test.dart' show TestAlerts;

WrongNote sample(int n, {bool reviewed = false, bool unanswered = false}) =>
    WrongNote.fromJson({
      'key_id': 'key-$n',
      'number': n,
      'exam_id': 'exam',
      'exam_subject_id': 'subject',
      'exam_title':
          '[2022년 6월 시행] 2023학년도 6월 모의평가 문제, 답, 해설, 등급컷, 영어듣기 - 국어/영어/수학/사탐/과탐',
      'subject': '경제',
      'submitted': unanswered ? null : 2,
      'accepted': <int>[3],
      'points': 2,
      'answered_wrong_count': unanswered ? 0 : 2,
      'unanswered_count': unanswered ? 1 : 0,
      'review_revision': 0,
      'review_state': reviewed ? 'reviewed' : 'to_review',
    });

class PreviewNotes implements WrongNoteRepository {
  @override
  String get owner => 'A';
  bool reviewed = false;
  @override
  Future<Map<String, dynamic>> filters({String? attemptId}) async => {
    'exams': <Map<String, dynamic>>[
      {'id': 'exam', 'title': '2026년 6월 고2 모의고사'},
    ],
    'subjects': <String>['수학', '영어'],
  };
  @override
  Future<List<WrongNote>> list(
    String kind, {
    WrongNote? after,
    WrongNoteFilter filter = const WrongNoteFilter(),
  }) async => [sample(1, reviewed: reviewed), sample(2, unanswered: true)]
      .where(
        (n) =>
            (kind == 'all' ||
                (kind == 'unanswered'
                    ? n.submitted == null
                    : n.submitted != null)) &&
            (filter.subject == null || filter.subject == n.subject),
      )
      .toList();
  @override
  Future<void> review(WrongNote n, bool value, String event) async {
    reviewed = value;
  }

  @override
  Future<void> remove(WrongNote n, String event) async {}
  @override
  Future<void> hide(WrongNote n, bool hidden, String event) async {}
}

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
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
  for (final width in <double>[390, 360, 320]) {
    for (final name in [
      'score',
      'expanded',
      'answers',
      'decimal',
      '01-lab-entry',
      '02-result-entry',
      '03-main',
      '04-exam',
      '05-subject',
      '06-unanswered',
      '07-detail',
      '08-reviewed',
      '09-study-entry',
      '10-history-entry',
    ]) {
      testWidgets('$name $width native flow', (t) async {
        t.view.physicalSize = Size(width, 1000);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = width == 320 ? 2 : 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final c = StudyController(
          TestClock(),
          TestStore(),
          () => TestRepo('A'),
          ticking: false,
          scoringRepository: () => FakeScoring('A'),
        );
        c.identity('A', resolved: true);
        await c.settled;
        await c.configureScoring(availability(20));
        c.configureMock(const MockSetup('2026년 6월 고2 모의고사', '수학', 4800));
        await c.startMock();
        await c.selectAnswer(1, 2);
        await c.end();
        await c.sync();
        await c.settled;
        final history = HistoryFake('A')
          ..rows = [MockResultRecord.fromJson(resultRow())];
        final notes = PreviewNotes()..reviewed = name == '08-reviewed';
        final frame = GlobalKey();
        String? routedAttempt;
        Widget page;
        if (['score', 'expanded', 'answers', 'decimal'].contains(name)) {
          final decimal = name == 'decimal';
          final reviews = List.generate(decimal ? 25 : 45, (i) {
            final correct = decimal ? i < 3 : [2, 5, 11, 12].contains(i);
            return AnswerReview.typed(
              i + 1,
              decimal && i >= 3 || i == 44
                  ? null
                  : correct
                  ? 2
                  : 1,
              decimal
                  ? i < 3
                        ? 1.5
                        : i < 6
                        ? 2.5
                        : 2
                  : i < 10
                  ? 3
                  : 2,
              answerType: 'multiple_choice',
              acceptedAnswers: [2],
              questionId: 'q$i',
            );
          });
          final attempt = ScoringAttempt(
            id: 'fixture',
            title: decimal
                ? '2026년 6월 고1 모의고사'
                : '[2024년 9월 시행] 2025학년도 9월 모의평가 문제, 답, 해설',
            subject: decimal ? '통합사회' : '국어(언매)',
            draft: gradeDraft('unavailable', List.filled(100, 1)),
            result: ScoreResult(
              decimal ? 4.5 : 10,
              decimal ? 50 : 100,
              reviews,
            ),
          );
          final record = MockResultRecord.fromJson({
            ...resultRow(grade: 9),
            'grade_level': null,
            'exam_date': null,
            'raw_score': decimal ? 4.5 : 10,
            'max_score': decimal ? 50 : 100,
            'grade_basis': {
              'source_name': '내부 검증 문구',
              'source_url': 'https://blog.kakaocdn.net/test',
              'lower_bounds': decimal
                  ? [50, 46, 42.5, 38.5, 32.5, 23, 13, 9.5]
                  : [96, 90, 84, 74, 60, 35, 21, 17],
              'upper_bounds': decimal
                  ? [50, 46, 42.5, 38.5, 32.5, 23, 13, 9.5]
                  : [96, 91, 84, 75, 61, 36, 21, 17],
            },
          });
          page = Scaffold(
            appBar: AppBar(title: const Text('시험 결과')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ScoringResultView(
                attempt: attempt,
                guest: false,
                storedResult: record,
              ),
            ),
          );
        } else if (name == '01-lab-entry') {
          page = Scaffold(
            appBar: AppBar(title: const Text('수능 LAB')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: MockResultsPanel(owner: 'A', study: c),
            ),
          );
        } else if (name == '02-result-entry' || name == '10-history-entry') {
          page = Scaffold(
            appBar: AppBar(title: const Text('시험 결과')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ScoringResultView(
                attempt: c.attempts.single,
                guest: false,
                storedResult: name == '10-history-entry'
                    ? history.rows.single
                    : null,
              ),
            ),
          );
        } else if (name == '09-study-entry') {
          c.selectMock(true);
          page = const StudyPage();
        } else if (name == '07-detail') {
          page = WrongNoteDetail(
            note: sample(1),
            owner: 'A',
            currentOwner: () => 'A',
            openOriginal: (_) async {},
            onReview: () async => true,
            onRemove: () async => false,
            onHide: () async => true,
          );
        } else {
          page = WrongNotesPage(
            repository: notes,
            currentOwner: () => 'A',
            openOriginal: (_) async {},
            initialFilter: WrongNoteFilter(
              examId: name == '04-exam' ? 'exam' : null,
              subject: name == '05-subject' ? '수학' : null,
            ),
            synthetic: false,
          );
        }
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => page),
            GoRoute(
              path: '/wrong-notes',
              builder: (_, s) {
                routedAttempt = s.uri.queryParameters['attempt'];
                return WrongNotesPage(
                  repository: notes,
                  currentOwner: () => 'A',
                  openOriginal: (_) async {},
                  initialFilter: WrongNoteFilter(attemptId: routedAttempt),
                  synthetic: false,
                );
              },
            ),
          ],
        );
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              wrongNoteEnabledProvider.overrideWithValue(true),
              authStateProvider.overrideWith(
                (ref) => Stream.value(const AuthStatus('A')),
              ),
              studyControllerProvider.overrideWith((ref) => c),
              mockResultRepositoryProvider.overrideWithValue(() => history),
              focusServiceProvider.overrideWithValue(
                TestFocusService()..capability = FocusCapability.unsupported,
              ),
              mockNotificationProvider.overrideWithValue(TestAlerts()),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light.copyWith(
                appBarTheme: AppTheme.light.appBarTheme.copyWith(
                  titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                      ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
                ),
                chipTheme: AppTheme.light.chipTheme.copyWith(
                  labelStyle: AppTheme.light.chipTheme.labelStyle?.copyWith(
                    fontFamily: render ? 'PreviewKorean' : null,
                  ),
                ),
                textTheme: AppTheme.light.textTheme.apply(
                  fontFamily: render ? 'PreviewKorean' : null,
                ),
              ),
              builder: (context, child) => RepaintBoundary(
                key: frame,
                child: Column(
                  children: [
                    const Material(
                      color: Color(0xffffedcf),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.all(6),
                          child: Center(
                            child: Text(
                              '합성 데이터 · Flutter 검수용',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: child!),
                  ],
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (['score', 'expanded', 'answers', 'decimal'].contains(name)) {
          expect(find.text('예상 등급'), findsOneWidget);
          expect(find.text('90~91점'), findsNothing);
          expect(find.text('오답노트 확인'), findsOneWidget);
          if (name == 'expanded' || name == 'decimal') {
            if (find.text('적용 등급컷').hitTestable().evaluate().isEmpty) {
              await t.ensureVisible(find.text('적용 등급컷'));
            }
            await t.tap(find.text('적용 등급컷'));
            await t.pumpAndSettle();
            expect(
              find.text(name == 'decimal' ? '42.5점' : '90~91점'),
              findsOneWidget,
            );
            expect(find.textContaining('https://'), findsNothing);
            expect(find.textContaining('내부 검증'), findsNothing);
          }
          if (name == 'answers') {
            await t.ensureVisible(find.text('답안 확인'));
            await t.tap(find.text('답안 확인'));
            await t.pumpAndSettle();
            expect(find.text('내 답'), findsOneWidget);
          }
        }
        if (name == '06-unanswered') {
          await t.tap(find.widgetWithText(ChoiceChip, '미응답'));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
        if (render) {
          await t.runAsync(() async {
            final image =
                await (frame.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final dir = Directory(
              Platform.environment['WRONG_NOTE_RENDER_DIR']!,
            );
            await dir.create(recursive: true);
            await File('${dir.path}/$width-$name.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (name == 'decimal' || name == 'expanded') {
          await t.tap(find.text('적용 등급컷'));
          await t.pumpAndSettle();
          expect(
            find.text(name == 'decimal' ? '42.5점' : '90~91점'),
            findsNothing,
          );
        }
        if (name == '07-detail' || name == '03-main') {
          expect(find.text('2023학년도 6월 모의평가'), findsWidgets);
          expect(find.textContaining('영어듣기'), findsNothing);
        }
        if (name.endsWith('entry')) {
          final label = switch (name) {
            '01-lab-entry' => '나의 오답노트',
            '02-result-entry' => '오답노트 확인',
            '10-history-entry' => '오답노트 확인',
            _ => '누적 오답 및 복습',
          };
          await t.ensureVisible(find.text(label));
          await t.pumpAndSettle();
          await t.tap(find.text(label));
          await t.pumpAndSettle();
          expect(find.byType(WrongNotesPage), findsOneWidget);
          expect(
            routedAttempt,
            (name == '02-result-entry' || name == '10-history-entry')
                ? c.attempts.single.id
                : null,
          );
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        router.dispose();
      });
    }
  }
}
