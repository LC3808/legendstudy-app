import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/exams/mock_comparison.dart';
import 'package:legendstudy_app/features/exams/mock_loss.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';

import 'mock_result_history_test.dart' show resultRow;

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

  final score = ScoreResult(5.5, 12.5, [
    AnswerReview.typed(
      1,
      null,
      2.5,
      answerType: 'multiple_choice',
      acceptedAnswers: [],
      allCredit: true,
      questionId: 'a',
    ),
    AnswerReview.typed(
      2,
      3,
      3,
      answerType: 'multiple_choice',
      acceptedAnswers: [2, 3],
      questionId: 'b',
    ),
    AnswerReview(3, null, 1, 4),
    AnswerReview(4, 1, 2, 3),
  ]);
  test('decimal points, blank all-credit and multiple accepted answers conserve score', () {
    final loss = LossSummary(score.answers);
    expect(loss.units, {
      AnswerStatus.earned: 5500,
      AnswerStatus.wrong: 3000,
      AnswerStatus.blank: 4000,
    });
    expect(loss.total, 12500);
    expect(loss.label, '감점 7 / 12.5점 · 감점률 56.0%');
  });
  test('strict same paper, same answer rules and actual later success', () {
    final a = MockResultRecord.fromJson(resultRow());
    final b = {
      ...resultRow(id: 'retry'),
      'submitted_at': '2026-12-07T01:00:00Z',
    };
    expect(priorPaper(a, MockResultRecord.fromJson(b)), isTrue);
    expect(
      priorPaper(
        a,
        MockResultRecord.fromJson({...b, 'answer_key_version_id': 'changed'}),
      ),
      isFalse,
    );
    final next = ScoreResult(9.5, 12.5, [
      ...score.answers.take(2),
      AnswerReview(3, 1, 1, 4),
      score.answers.last,
    ]);
    expect(recovered(score, next)!.single.number, 3);
    expect(recovered(next, score), isEmpty);
    expect(
      recovered(
        score,
        ScoreResult(9.5, 12.5, [
          ...score.answers.take(2),
          AnswerReview(3, 2, 2, 4),
          score.answers.last,
        ]),
      ),
      isNull,
    );
  });
  testWidgets(
    'filters, graph switch, question navigation at 360dp and 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 940);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MediaQuery(
                data: const MediaQueryData(
                  textScaler: TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: MockLossPanel(
                  score: score,
                  onQuestion: (n) => opened = n,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final f = find.text(label);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('감점된 오답·미응답\n2문항 보기');
      expect(find.text('감점된 오답·미응답 · 2문항'), findsOneWidget);
      expect(find.text('1 ✓'), findsNothing);
      expect(find.text('2 ✓'), findsNothing);
      expect(find.text('3 –'), findsOneWidget);
      expect(find.text('4 ×'), findsOneWidget);
      await tap('– 미응답 감점 4점');
      expect(find.text('4 ×'), findsNothing);
      await tap('3 –');
      expect(opened, 3);
      await tap('표 보기');
      expect(find.text('3번 · 4점 · 미응답'), findsOneWidget);
      await tap('5문항 구간별');
      await tap('1~4번');
      expect(find.text('4번 · 3점 · 오답'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('loss panel and filtered view at 390dp', (t) async {
    t.view.physicalSize = const Size(390, 960);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    Future<void> mount(Widget child, {double scale = 1}) async {
      await t.pumpWidget(
        SizedBox(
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
        File('/private/tmp/app96-mock-$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String text) async {
      final f = find.text(text).hitTestable().first;
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await mount(
      SingleChildScrollView(
        child: MockLossPanel(score: score, onQuestion: (_) {}),
      ),
    );
    await shot('points');
    await tap('5문항 구간별');
    await tap('– 미응답 감점 4점');
    await shot('blank');
  }, skip: !render);
}
