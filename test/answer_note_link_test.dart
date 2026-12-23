import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_result_view.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_note_host.dart';
import 'package:legendstudy_app/features/wrong_notes/verified_papers.dart';
import 'package:legendstudy_app/features/resources/domain/content_resource.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'wrong_note_flow_render_test.dart' show PreviewNotes;

const key = 'c71f4d87-36a9-5928-828d-8e658109daa6';
final entry = verifiedPapers[key]!;
const title = '2025학년도 9월 모의평가';
const subject = '국어(언매)';
WrongNote note(int number, [Map<String, dynamic> patch = const {}]) =>
    WrongNote.fromJson({
      'attempt_id': 'saved',
      'key_id': key,
      'number': number,
      'exam_id': entry.exam,
      'exam_subject_id': entry.subject,
      'variant': entry.variant,
      'exam_title': title,
      'subject': subject,
      'submitted': number == 45 ? null : 1,
      'accepted': [number == 45 ? 3 : 4],
      'points': 2,
      'answered_wrong_count': number == 45 ? 0 : 1,
      'unanswered_count': number == 45 ? 1 : 0,
      'review_revision': 2,
      ...patch,
    });

class Notes extends PreviewNotes {
  int writes = 0;
  bool missing = false, offline = false;
  @override
  Future<List<WrongNote>> list(
    String kind, {
    WrongNote? after,
    WrongNoteFilter filter = const WrongNoteFilter(),
  }) async {
    expect(filter.attemptId, 'saved');
    expect(filter.hidden, isFalse);
    if (offline) throw StateError('offline');
    return [
      note(35, {'attempt_id': 'repeat'}),
      if (!missing)
        note(35, {'review_state': reviewed ? 'reviewed' : 'to_review'}),
      note(45),
    ];
  }

  @override
  Future<void> review(WrongNote n, bool value, String event) async {
    expect(n.number, 35);
    writes++;
    reviewed = value;
  }

  @override
  Future<void> remove(WrongNote n, String event) =>
      throw StateError('unexpected removal');
  @override
  Future<void> hide(WrongNote n, bool value, String event) =>
      throw StateError('unexpected hide');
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
  test('only the requested visible attempt and original answer can match', () {
    final target = (
      owner: 'A',
      attemptId: 'saved',
      examId: entry.exam,
      keyId: key,
      subjectId: entry.subject,
      variant: entry.variant,
      number: 35,
      submitted: 1,
    );
    expect(matchesAttempt(note(35), target), isTrue);
    for (final field in [
      'attempt_id',
      'exam_id',
      'key_id',
      'exam_subject_id',
      'variant',
      'number',
      'hidden',
      'score_deleted',
      'submitted',
    ]) {
      expect(
        matchesAttempt(
          note(35, {
            field: switch (field) {
              'number' => 36,
              'submitted' => 2,
              'hidden' || 'score_deleted' => true,
              _ => 'another',
            },
          }),
          target,
        ),
        isFalse,
        reason: field,
      );
    }
  });
  test(
    'verified paper identity, shared electives, page ranges and fallback',
    () {
      int count = 0;
      for (final row in verifiedPapers.entries) {
        final p = row.value;
        ContentResource file(String id) => ContentResource(
          id: id,
          contentItemId: p.exam,
          examSubjectId: p.sourceSubject,
          resourceType: 'question',
          title: '문제.pdf',
          sourceUrl: '',
          fileUrl: 'https://files.example.com/source.pdf',
          linkKind: 'file',
          fileExtension: 'pdf',
        );
        WrongNote sample(int i, String variant) => note(i, {
          'key_id': row.key,
          'exam_id': p.exam,
          'exam_subject_id': p.subject,
          'variant': variant,
        });
        expect(
          questionPaper(sample(1, p.variant), p.exam, [file(p.resource)])?.id,
          p.resource,
        );
        expect(
          questionPaper(sample(1, p.variant), p.exam, [file('another')]),
          isNull,
        );
        expect(
          questionPaper(sample(1, '짝수형'), p.exam, [file(p.resource)]),
          isNull,
        );
        expect(
          paperPage(sample(p.pages.length + 1, p.variant), p.resource),
          isNull,
        );
        expect(p.digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        for (var i = 1; i <= p.pages.length; i++) {
          final hint = paperPage(sample(i, p.variant), p.resource)!;
          expect(hint.$2, greaterThan(0));
          count++;
        }
      }
      expect(count, 2035);
      expect(verifiedPapers.values.map((e) => e.resource).toSet().length, 51);
    },
  );
  testWidgets(
    'multiple accepted answers, numeric zero and fractional points stay readable',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final reviews = [
        AnswerReview.typed(
          1,
          0,
          1.5,
          answerType: 'numeric',
          acceptedAnswers: [315, 316],
          questionId: 'q1',
        ),
        AnswerReview.typed(
          2,
          1,
          2.5,
          answerType: 'multiple_choice',
          acceptedAnswers: [1, 3],
          questionId: 'q2',
        ),
      ];
      final draft = AnswerDraft(
        MockScoringAvailability.fromJson({
          'exam_subject_id': 'x',
          'paper_variant': 'common',
          'answer_key_version_id': 'version',
          'answer_key_version': 1,
          'question_count': 2,
          'max_score': 4,
          'grade_status': 'unavailable',
          'scoring_version': 'mixed-v3-decimal',
          'verification_status': 'READY',
          'availability': 'scoring_available',
        }),
        reviews
            .map(
              (a) => AnswerEntryQuestion(
                a.number,
                a.points,
                answerType: a.answerType,
              ),
            )
            .toList(),
        [0, 1],
      );
      await t.pumpWidget(
        MaterialApp(
          home: ScoringAnswersPage(
            attempt: ScoringAttempt(
              id: 'a',
              title: '수학',
              draft: draft,
              result: ScoreResult(2.5, 4, reviews),
            ),
          ),
        ),
      );
      for (final label in ['0', '315 / 316', '① / ③', '1.5점', '2.5점']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('오답노트'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  for (final width in [360, 390, 320]) {
    testWidgets(
      'attempt answer to detail, return, retry and preserve filter at $width',
      (t) async {
        t.view.physicalSize = Size(width.toDouble(), width == 360 ? 800 : 844);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = width == 320 ? 2 : 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final answers = List.generate(
          45,
          (i) => AnswerReview(
            i + 1,
            i == 44
                ? null
                : [2, 5, 11, 12].contains(i)
                ? (i + 3) % 5 + 1
                : i == 34
                ? 1
                : (i % 5) + 1,
            i == 34 ? 4 : (i + 3) % 5 + 1,
            i < 10 ? 3 : 2,
          ),
        );
        final draft = AnswerDraft(
          MockScoringAvailability.fromJson({
            'exam_subject_id': entry.subject,
            'paper_variant': entry.variant,
            'answer_key_version_id': key,
            'answer_key_version': 1,
            'question_count': 45,
            'max_score': 100,
            'grade_status': 'unavailable',
            'scoring_version': 'mcq5-v1',
            'availability': 'scoring_available',
          }),
          answers.map((a) => AnswerEntryQuestion(a.number, a.points)).toList(),
          answers.map((a) => a.submitted).toList(),
        );
        final score = ScoreResult(10, 100, answers);
        final attempt = ScoringAttempt(
          id: 'saved',
          title: title,
          subject: subject,
          draft: draft,
          result: score,
          outcome: ScoringOutcome.complete,
        );
        final notes = Notes();
        StudyController makeStudy() => StudyController(
          TestClock(),
          TestStore(),
          () => TestRepo('A'),
          ticking: false,
        );
        final frame = GlobalKey();
        var owner = 'A';
        final theme = AppTheme.light;
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              wrongNoteSessionProvider.overrideWithValue(() => owner),
              wrongNoteRepositoryProvider.overrideWithValue(notes),
              wrongNoteEnabledProvider.overrideWithValue(true),
              authStateProvider.overrideWith(
                (ref) => Stream.value(const AuthStatus('A')),
              ),
              studyControllerProvider.overrideWith((ref) => makeStudy()),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: render
                  ? theme.copyWith(
                      appBarTheme: theme.appBarTheme.copyWith(
                        titleTextStyle: theme.appBarTheme.titleTextStyle
                            ?.copyWith(fontFamily: 'PreviewKorean'),
                      ),
                      textTheme: theme.textTheme.apply(
                        fontFamily: 'PreviewKorean',
                      ),
                      chipTheme: theme.chipTheme.copyWith(
                        labelStyle: theme.chipTheme.labelStyle?.copyWith(
                          fontFamily: 'PreviewKorean',
                        ),
                      ),
                    )
                  : theme,
              builder: (_, child) => RepaintBoundary(
                key: frame,
                child: Column(
                  children: [
                    if (render)
                      const Material(
                        color: Color(0xffffedcf),
                        child: Center(
                          child: Text(
                            '합성 응시 · Flutter 검수용',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    Expanded(child: child!),
                  ],
                ),
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ScoringResultView(
                    attempt: attempt,
                    guest: false,
                    canReadResult: () => owner == 'A',
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        Future<void> capture(String name) async {
          expect(t.takeException(), isNull);
          if (!render) return;
          await t.runAsync(() async {
            final img =
                await (frame.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '${Platform.environment['WRONG_NOTE_RENDER_DIR']}/$width-$name.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            img.dispose();
          });
        }

        Future<void> tap(Finder f) async {
          await t.ensureVisible(f);
          await t.pumpAndSettle();
          await t.tap(f);
          await t.pumpAndSettle();
        }

        Finder by(String k) => find.byKey(ValueKey(k));
        if (const bool.fromEnvironment('APP96_QA') && width == 360) {
          await tap(find.text('– 미응답 2점'));
          await tap(find.text('45 –'));
          expect(find.text('오답노트'), findsOneWidget);
          await tap(by('note-45'));
          expect(find.text('국어(언매) · 45번'), findsOneWidget);
          await t.pageBack();
          await t.pumpAndSettle();
          await t.pageBack();
          await t.pumpAndSettle();
        }
        await tap(find.text('답안 확인'));
        expect(find.text('정답 4'), findsOneWidget);
        expect(find.text('전체 45'), findsOneWidget);
        expect(by('note-3'), findsNothing);
        expect(find.text('오답노트'), findsNWidgets(41));
        expect(t.getSize(by('note-1')).height, greaterThanOrEqualTo(48));
        await capture('all');
        await tap(by('answers-filter-2'));
        expect(find.text('45번 –'), findsOneWidget);
        expect(find.text('오답노트'), findsOneWidget);
        await capture('blank');
        await tap(by('note-45'));
        expect(find.text('국어(언매) · 45번'), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        await tap(by('answers-filter-1'));
        expect(find.text('오답노트'), findsNWidgets(40));
        await capture('wrong');
        final link = by('note-35');
        await Scrollable.ensureVisible(t.element(link), alignment: 0.4);
        await t.pumpAndSettle();
        final before = t.getTopLeft(link);
        await t.tap(link);
        await t.pumpAndSettle();
        expect(find.text('국어(언매) · 35번'), findsOneWidget);
        expect(find.text('이번 응시 답'), findsOneWidget);
        expect(notes.writes, 0);
        await capture('detail');
        await tap(find.text('복습 완료'));
        expect(notes.writes, 1);
        expect(t.getTopLeft(link), before);
        expect(find.text('오답노트'), findsNWidgets(40));
        expect(score.wrong.length, 40);
        await capture('return');
        notes.offline = true;
        await t.tap(link);
        await t.pumpAndSettle();
        expect(find.byType(WrongNoteDetail), findsNothing);
        notes.offline = false;
        notes.missing = true;
        await tap(find.text('다시 시도'));
        expect(find.byType(WrongNoteDetail), findsNothing);
        notes.missing = false;
        await tap(find.text('다시 시도'));
        expect(find.text('다시 복습할 문제로 표시'), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        owner = 'B';
        await t.tap(link);
        await t.pumpAndSettle();
        expect(find.byType(WrongNoteDetail), findsNothing);
        expect(notes.writes, 1);
      },
    );
  }
}
