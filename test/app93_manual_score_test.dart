import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/lab/manual_score/manual_score_controller.dart';
import 'package:legendstudy_app/features/lab/manual_score/manual_score_entry_page.dart';
import 'package:legendstudy_app/features/lab/manual_score/manual_score_models.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/lab/suneung_lab_page.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_repository.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_note_host.dart';

import 'app82_post_rc_ux_test.dart' show app, screen;
import 'core_ux_test.dart' as preview;
import 'mock_result_history_test.dart' show HistoryFake, resultRow;
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

ScoringPaper paper(
  String id,
  String code,
  String label, [
  String variant = '공통',
]) => ScoringPaper(
  MockScoringAvailability.fromJson({
    'exam_subject_id': id,
    'paper_variant': variant,
    'answer_key_version_id': id,
    'answer_key_version': 1,
    'question_count': 20,
    'max_score': code == 'korean_history' || code == 'physics' ? 50 : 100,
    'availability': 'scoring_available',
    'grade_status': 'unavailable',
    'scoring_version': 'mcq5-v1',
  }),
  '기출',
  examId: 'exam',
  subjectId: code,
  year: 2025,
  grade: 3,
  month: 11,
  academicYear: 2026,
  examType: 'csat',
  subjectCode: code,
  subjectLabel: label,
  subjectCategory: code == 'physics' ? '과학탐구' : '공통',
);

final papers = manualPapers([
  paper('k1', 'korean', '국어', '화법과 작문 · 홀수형'),
  paper('k2', 'korean', '국어', '언어와 매체 · 홀수형'),
  paper('k2', 'korean', '국어', '언어와 매체 · 짝수형'),
  paper('m1', 'math', '수학', '미적분 · 공통'),
  paper('m2', 'math', '수학', '기하 · 공통'),
  paper('e', 'english', '영어'),
  paper('h', 'korean_history', '한국사'),
  paper('p', 'physics', '물리학Ⅰ'),
]);

class ManualFake implements ManualScoreController {
  final records = <ManualRecord>[];
  ManualScoreSubmission? sent;
  @override
  Future<List<ManualRecord>> list() async => records.toList();
  @override
  Future<void> submit(ManualScoreSubmission s) async {
    sent = s;
  }

  @override
  Future<void> remove(ManualRecord r) async {
    records.remove(r);
  }
}

void main() {
  setUpAll(() async {
    if (!const bool.fromEnvironment('CORE_RENDER')) return;
    await (FontLoader('CorePreview')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  test('preserve manual overrides, blank, zero and exact catalog', () {
    expect(papers.length, 7);
    expect(
      paper('k2', 'korean', '국어', '언어와 매체 · 짝수형').forAutomaticScoring,
      isFalse,
    );
    expect(
      paper('k2', 'korean', '국어', '언어와 매체 · 홀수형').forAutomaticScoring,
      isTrue,
    );
    expect(papers.first.title, '2026학년도 수능');
    final r = ManualRecord.fromJson({
      ...resultRow(),
      'id': 'a',
      'revision': 2,
      'subject_group': '국어',
      'student_grade': 4,
      'system_grade': 1,
      'raw_score': null,
    });
    expect(r.grade.valueLabel, '4등급');
    expect(r.input.rawScore, isNull);
    final empty = r.input.copy()..grade = null;
    final zero = empty.copy()..rawScore = 0;
    final data = ManualScoreSubmission(
      requestId: 'req',
      examContentItemId: 'exam',
      subjects: [empty, zero, r.input],
    );
    expect(data.subjects.length, 2);
    expect(data.subjects.first.rawScore, 0);
    expect(data.subjects.last.grade, 4);
  });
  for (final width in [360, 390]) {
    testWidgets('APP93 main and direct scores $width', (t) async {
      screen(t, width: width.toDouble(), height: 844);
      final c = StudyController(
        TestClock(),
        TestStore(),
        () => TestRepo('A'),
        ticking: false,
      )..identity('A', resolved: true);
      await c.settled;
      final fake = ManualFake();
      final history = HistoryFake('A');
      fake.records.add(
        ManualRecord.fromJson({
          ...resultRow(),
          'subject_label': '영어',
          'subject_id': 'en',
          'subject_group': '영어',
          'id': 'entry',
          'revision': 1,
          'raw_score': 88.5,
          'grade_kind': 'confirmed',
          'system_grade': 2,
        }),
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              appBar: AppBar(title: const Text('수능 LAB')),
              body: const SuneungLabPage(),
            ),
          ),
          GoRoute(
            path: '/lab/csat-mock/score-input',
            builder: (_, _) => const ManualScoreEntryPage(),
          ),
          GoRoute(
            path: '/wrong-notes',
            builder: (_, _) => const WrongNoteHost(),
          ),
        ],
      );
      addTearDown(router.dispose);
      final base = app(const SizedBox()) as MaterialApp;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            studyControllerProvider.overrideWith((_) => c),
            authStateProvider.overrideWith(
              (_) => Stream.value(const AuthStatus('A')),
            ),
            mockResultRepositoryProvider.overrideWithValue(() => history),
            wrongNoteEnabledProvider.overrideWithValue(true),
            wrongNoteRepositoryProvider.overrideWithValue(null),
            manualScoreControllerProvider.overrideWithValue(fake),
            manualScorePapersProvider.overrideWith((_) async => papers),
          ],
          child: MaterialApp.router(
            theme: base.theme!.copyWith(
              appBarTheme: base.theme!.appBarTheme.copyWith(
                titleTextStyle: base.theme!.textTheme.titleLarge,
              ),
            ),
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            builder: (_, child) =>
                RepaintBoundary(key: preview.frame, child: child),
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      expect(find.text('준비 중'), findsNWidgets(2));
      expect(find.text('2026년 6월 고2 모의고사'), findsOneWidget);
      expect(find.text('예상 2등급'), findsOneWidget);
      expect(find.text('2등급'), findsOneWidget);
      expect(
        const ManualGradeView(
          2,
          ManualGradeSource.systemEstimate,
          3,
        ).valueLabel,
        '예상 2~3등급',
      );
      await preview.capture(t, 'app93-main-$width');
      await tap(find.text('성적 분석'));
      expect(find.text('서비스 준비 중이에요.'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      await tap(find.text('나의 오답노트'));
      expect(find.byType(WrongNoteHost), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      await tap(find.text('영어'));
      expect(find.text('성적 상세 · 직접 입력'), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        '88.5',
      );
      await t.enterText(find.byType(TextField), '91.25');
      await tap(find.text('수정 저장'));
      expect(fake.sent!.edit!.id, 'entry');
      expect(fake.sent!.subjects.single.rawScore, 91.25);
      await tap(find.text('영어'));
      await tap(find.text('삭제'));
      await tap(find.text('삭제').last);
      expect(fake.records, isEmpty);
      await tap(find.text('점수 입력'));
      for (final item in ['2025년', '고3', '11월']) {
        await tap(find.byType(DropdownButtonFormField<int>).last);
        await tap(find.text(item).last);
      }
      expect(find.text('응시한 과목의 점수나 등급을 입력하세요.'), findsOneWidget);
      if (width == 360) await tap(find.text('짝수형'));
      await preview.capture(t, 'form-$width');
      await tap(find.text('언어와 매체'));
      await t.enterText(find.byType(TextField).first, '92.5');
      await tap(find.text('미적분'));
      await t.enterText(find.byType(TextField).at(1), '0');
      await tap(
        find.descendant(
          of: find.byKey(const ValueKey('subject-e:공통')),
          matching: find.byType(DropdownButtonFormField<int?>),
        ),
      );
      await tap(find.text('3등급').last);
      expect(find.text('영어'), findsOneWidget);
      await preview.capture(t, 'app93-input-$width');
      await tap(find.text('저장'));
      expect(fake.sent!.subjects.map((s) => s.rawScore), [92.5, 0, null]);
      expect(fake.sent!.subjects.last.grade, 3);
      expect(fake.sent!.subjects.last.examSubjectId, 'e');
      expect(fake.sent!.subjects.first.examSubjectId, 'k2');
      final form = width == 360 ? '짝수형' : '홀수형';
      expect(fake.sent!.subjects.map((s) => s.toJson()['paper_variant']), [
        '언어와 매체 · $form',
        '미적분 · $form',
        form,
      ]);
      await t.pumpWidget(const SizedBox());
    });
  }
}
