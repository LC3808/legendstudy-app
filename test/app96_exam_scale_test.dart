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
import 'package:legendstudy_app/features/exams/mock_loss.dart';
import 'package:legendstudy_app/features/lab/manual_score/manual_score_controller.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_result_view.dart';

import 'mock_result_history_test.dart' show HistoryFake, resultRow;
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

class _History extends HistoryFake {
  _History() : super('qa');
  final attempts = <String, ScoringAttempt>{};
  @override
  Future<ScoringAttempt> resultDetail(MockResultRecord record) async =>
      attempts[record.id]!;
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

  testWidgets(
    'exam result, interactive map and answer detail with verified paper sizes and synthetic submissions',
    (t) async {
      final papers =
          (jsonDecode(
                    File('data/mock_expansion/task03b/verified_papers.json')
                        .readAsStringSync(),
                  )['papers']
                  as List)
              .cast<Map<String, dynamic>>();
      t.view.physicalSize = const Size(390, 960);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      // All attempts and provider results are synthetic. Only the paper
      // layout, question metadata and point distribution use verified keys.
      final boundary = GlobalKey();
      final history = _History();
      final study = StudyController(
        TestClock(),
        TestStore(),
        () => TestRepo('qa'),
      )..identity('qa', resolved: true);
      addTearDown(study.dispose);
      Future<void> mount(Widget child, {double scale = 1}) async {
        await t.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: ProviderScope(
              key: UniqueKey(),
              overrides: [
                mockResultRepositoryProvider.overrideWithValue(() => history),
                manualRecordsProvider.overrideWith((_) async => []),
                authStateProvider.overrideWith(
                  (_) => Stream.value(const AuthStatus('qa')),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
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
                home: child,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      Future<void> shot(String name) async {
        expect(t.takeException(), isNull);
        if (!render) return;
        Directory('/private/tmp/ls4-exam').createSync(recursive: true);
        await t.pumpAndSettle();
        await t.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('/private/tmp/ls4-exam/$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      Future<void> focus(Finder finder) async {
        await Scrollable.ensureVisible(t.element(finder), alignment: .1);
        await t.pumpAndSettle();
      }

      Future<void> tap(Finder finder) async {
        await focus(finder);
        await t.tap(finder);
        await t.pumpAndSettle();
      }

      for (final (subject, variant, count, expected) in [
        ('korean', '화법과 작문 · 홀수형', 45, 81),
        ('math', '미적분 · 홀수형', 30, 75),
        ('korean_history', '홀수형', 20, null),
      ]) {
        final p = papers.firstWhere(
          (x) =>
              x['subject_code'] == subject &&
              x['paper_variant'] == variant &&
              x['academic_year'] == 2025 &&
              x['exam_type'] == 'csat',
        );
        final answers = (p['questions'] as List)
            .cast<Map<String, dynamic>>()
            .map((q) {
              final n = q['number'] as int;
              final accepted = (q['accepted_answers'] as List).cast<int>();
              return AnswerReview.typed(
                n,
                n == 13 || n == count - 1
                    ? null
                    : n % 6 == 0
                    ? 1 + accepted.first % 5
                    : accepted.first,
                q['points'] as num,
                answerType: q['answer_type'] as String,
                acceptedAnswers: accepted,
                allCredit: q['all_credit'] as bool,
                questionId: q['question_id'] as String,
              );
            })
            .toList();
        expect(answers.length, count);
        final score = ScoreResult(
          sumScores(answers.where((a) => a.isCorrect).map((a) => a.points)),
          p['max_score'] as num,
          answers,
        );
        if (expected != null) expect(score.rawScore, expected);
        final attempt = ScoringAttempt(
          id: 'qa-$subject',
          title: '2025학년도 대학수학능력시험',
          subject: p['subject_label'] as String,
          result: score,
          draft: AnswerDraft(
            MockScoringAvailability.fromJson({
              ...p,
              'answer_key_version_id': 'qa',
              'answer_key_version': 1,
              'scoring_version': 'mixed-v2',
              'availability': 'scoring_available',
              'grade_status': 'unavailable',
              'verification_status': 'READY',
            }),
            [
              for (final a in answers)
                AnswerEntryQuestion(
                  a.number,
                  a.points,
                  answerType: a.answerType,
                ),
            ],
            [for (final a in answers) a.submitted],
          ),
        );
        history.attempts[attempt.id] = attempt;
        final record = MockResultRecord.fromJson({
          ...resultRow(id: attempt.id, grade: null),
          'exam_id': p['content_item_id'],
          'exam_title': attempt.title,
          'subject_label': attempt.subject,
          'exam_subject_id': p['exam_subject_id'],
          'paper_variant': variant,
          'grade_level': 3,
          'year': 2024,
          'academic_year': 2025,
          'exam_date': '2024-11-14',
          'raw_score': score.rawScore,
          'max_score': score.maxScore,
          'answer_key_version_id': 'qa',
        });
        for (final scale in [1.0, 2.0]) {
          t.view.physicalSize = Size(scale == 1 ? 390 : 360, 844);
          await mount(
            MockResultDetailPage(owner: 'qa', record: record),
            scale: scale,
          );
          if (subject == 'korean') {
            expect(score.wrong, hasLength(7));
            expect(score.unanswered, hasLength(2));
            expect(t.widget<Text>(find.text('36 / 45')).softWrap, isFalse);
            expect(
              find.textContaining(RegExp(r'오답·미응답\s9문항 보기')),
              findsOneWidget,
            );
            expect(find.text('전체 오답 9문항 보기'), findsNothing);
          }
          await shot('$subject-summary-$scale');
          await focus(find.text('오답 분석'));
          await shot('$subject-analysis-$scale');
          if (subject == 'korean') {
            await tap(find.textContaining(RegExp(r'오답·미응답\s9문항 보기')));
            expect(find.text('오답·미응답 · 9문항'), findsOneWidget);
            expect(find.text('13 –'), findsOneWidget);
            expect(find.text('6 ×'), findsOneWidget);
            expect(find.text('1 ✓'), findsNothing);
            await shot('korean-filter-$scale');
            await tap(find.text('전체 보기'));
          }
          await focus(find.text('번호를 선택해 내 답과 정답을 확인하세요.'));
          await shot('$subject-map-$scale');
          await tap(
            find.text('$count ${AnswerStatus.of(answers.last).symbol}'),
          );
          expect(find.byType(ScoringAnswersPage), findsOneWidget);
          await shot('$subject-answer-$scale');
        }
      }
      final fixture =
          (jsonDecode(
                    File('test/fixtures/repeated_loss_v1.json')
                        .readAsStringSync(),
                  )['exams']
                  as List)
              .cast<Map<String, dynamic>>();
      history.rows = [];
      for (final e in fixture) {
        final row = e['row'] as Map<String, dynamic>;
        final r = MockResultRecord.fromJson(row);
        history.rows.add(r);
        final answers = (e['detail']['answers'] as List)
            .cast<Map<String, dynamic>>()
            .map(AnswerReview.fromJson)
            .toList();
        history.attempts[r.id] = ScoringAttempt(
          id: r.id,
          title: r.title,
          subject: r.subject,
          result: ScoreResult(r.rawScore, r.maxScore, answers),
          draft: AnswerDraft(
            MockScoringAvailability.fromJson({
              ...row,
              'availability': 'scoring_available',
              'grade_status': 'unavailable',
              'verification_status': 'READY',
              'scoring_version': 'mixed-v3-decimal',
              'question_count': answers.length,
              'answer_key_version': 1,
            }),
            [for (final q in answers) AnswerEntryQuestion(q.number, q.points)],
          ),
        );
      }
      for (final scale in [1.0, 2.0]) {
        t.view.physicalSize = Size(scale == 1 ? 390 : 360, 844);
        await mount(
          Scaffold(
            appBar: AppBar(title: const Text('수능 LAB')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: MockResultsPanel(owner: 'qa', study: study, inLab: true),
              ),
            ),
          ),
          scale: scale,
        );
        expect(find.textContaining('응시일 2026-03-01'), findsWidgets);
        await shot('records-$scale');
        await tap(find.text('배점별 취약점 분석'));
        await tap(find.textContaining('3개 시험'));
        await tap(find.text('2.5점 문항 · 감점률 50.0%'));
        await focus(find.text('2.5점 문항 · 감점률 50.0%'));
        await shot('repeated-$scale');
        await tap(find.text('2회차').first);
        await tap(find.text('다시 풀기 결과와 배점별 비교'));
        await tap(find.text('같은 시험지 · 다시 맞힌 문항 확인'));
        await focus(find.textContaining('다시 풀기 결과 · '));
        expect(find.textContaining('다시 맞힌 문항 · 1문항 · 2번'), findsOneWidget);
        expect(find.textContaining('다시 틀린 문항 · 1문항 · 3번'), findsOneWidget);
        expect(find.byIcon(Icons.check), findsWidgets);
        await shot('retry-$scale');
      }
    },
    skip: !const bool.fromEnvironment('APP96_QA'),
  );
}
