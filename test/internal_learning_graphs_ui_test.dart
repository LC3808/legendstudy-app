import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/lab_presentation.dart';
import 'package:legendstudy_app/features/internal_grades/learning_chart_data.dart';
import 'package:legendstudy_app/features/internal_grades/learning_history_charts.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insight_presentation.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insight_summary.dart';
import 'package:legendstudy_app/features/internal_grades/learning_overview_card.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/trends/study_trends.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_note_host.dart';

import 'internal_learning_graphs_test.dart' as fixture;

import 'package:legendstudy_app/internal_lab_preview_data.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights_page.dart';

class _EmptyMockHistory implements MockResultHistoryRepository {
  @override
  String get owner => 'owner-a';
  @override
  Future<List<MockResultRecord>> results(MockResultQuery query) async => [];
  @override
  Future<MockResultFilters> filters() => throw UnimplementedError();
  @override
  Future<ScoringAttempt> resultDetail(MockResultRecord r) =>
      throw UnimplementedError();
}

class _PendingReview implements WrongNoteRepository {
  final pending = Completer<List<WrongNote>>();
  int calls = 0;
  @override
  String get owner => 'owner-a';
  @override
  Future<List<WrongNote>> list(
    String kind, {
    WrongNote? after,
    WrongNoteFilter filter = const WrongNoteFilter(),
  }) {
    calls++;
    return pending.future;
  }

  @override
  Future<Map<String, dynamic>> filters({String? attemptId}) =>
      throw UnimplementedError();
  @override
  Future<void> review(WrongNote n, bool r, String id) =>
      throw UnimplementedError();
  @override
  Future<void> remove(WrongNote n, String id) => throw UnimplementedError();
  @override
  Future<void> hide(WrongNote n, bool h, String id) =>
      throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (const bool.fromEnvironment('UI_RENDER')) {
      await (FontLoader('Roboto')..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });
  testWidgets('pending wrong-note data cannot repaint after account A B A', (
    tester,
  ) async {
    final auth = StreamController<AuthStatus>.broadcast();
    addTearDown(auth.close);
    final notes = _PendingReview();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((_) => auth.stream),
          learningStudyGoalProvider.overrideWithValue(null),
          learningLocalRecordsProvider.overrideWithValue([]),
          trendRemoteProvider.overrideWith((_, range) async => []),
          mockResultRepositoryProvider.overrideWithValue(
            () => _EmptyMockHistory(),
          ),
          wrongNoteEnabledProvider.overrideWithValue(true),
          wrongNoteRepositoryProvider.overrideWithValue(notes),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LearningOverviewCard(
                repository: MemoryGradeRepository('owner-a'),
              ),
            ),
          ),
        ),
      ),
    );
    auth.add(const AuthStatus('owner-a'));
    await tester.pump();
    await tester.pump();
    expect(notes.calls, 1);
    auth.add(const AuthStatus('owner-b'));
    await tester.pump();
    auth.add(const AuthStatus('owner-a'));
    await tester.pump();
    notes.pending.complete([fixture.graphNote('k', 1)]);
    await tester.pumpAndSettle();
    expect(find.text('복습할 오답 1개'), findsNothing);
    expect(find.byType(LearningReviewCard), findsNothing);
    expect(notes.calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('known zero study is distinct from unrecorded bucket', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LearningWeeklyBars(
            buckets: [
              LearningTimeBucket('확인된 주', 0, 10, 0),
              LearningTimeBucket('빈 주', 10, 20, null),
            ],
          ),
        ),
      ),
    );
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('확인된 주 0분'), findsWidgets);
    expect(find.bySemanticsLabel('빈 주 기록 없음'), findsOneWidget);
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });
  testWidgets('explicit review fixture cannot enter a product page', (
    tester,
  ) async {
    final data = internalLabInsightPreviewData();
    expect(data.mockResults.any((r) => r.rawScore == 0 && r.best == 9), isTrue);
    expect(data.mockResults.any((r) => r.gradeCount == 5), isTrue);
    expect(
      () => LearningInsightsPage(
        repository: MemoryGradeRepository('synthetic'),
        previewData: data,
      ),
      throwsAssertionError,
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: LearningInsightsPage(
            repository: MemoryGradeRepository('synthetic'),
            preview: true,
            previewData: data,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LearningMockGraph), findsOneWidget);
    expect(find.byType(LearningReviewCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  final previewData = internalLabInsightPreviewData();
  final records = previewData.studyRecords, mocks = previewData.mockResults;
  for (final spec in [
    (360.0, 1.0, '360'),
    (390.0, 1.0, '390'),
    (360.0, 2.0, '200pct'),
  ]) {
    testWidgets('integrated real-record charts ${spec.$3}', (tester) async {
      tester.view.physicalSize = Size(spec.$1, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var reviews = 0;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(spec.$2)),
            child: w!,
          ),
          home: LabPageTheme(
            child: Scaffold(
              appBar: AppBar(
                title: const Text('나의 학습 분석', maxLines: 2, softWrap: true),
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(24),
                  child: Text('합성 검수 자료', style: AppTokens.caption),
                ),
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(LabSpace.page),
                child: LearningInsightPresentation(
                  summary: buildLearningOverview(
                    records,
                    previewData.asOfMs,
                    mockResults: mocks,
                  ),
                  records: records,
                  mockResults: mocks,
                  reviewSummary: learningReviewSummary(
                    previewData.reviewNotes,
                    complete: true,
                  ),
                  onStart: () {},
                  onReview: () => reviews++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('주차·과목별 기록'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('주차·과목별 기록'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('최근 4주 공부시간'));
      await tester.pumpAndSettle();
      if (const bool.fromEnvironment('UI_RENDER')) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/internal_lab/insights-weekly-${spec.$3}.png',
          ),
        );
      }
      await tester.ensureVisible(find.text('이번 주 과목 비중'));
      await tester.pumpAndSettle();
      expect(find.textContaining('50%'), findsOneWidget);
      if (const bool.fromEnvironment('UI_RENDER')) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/internal_lab/insights-subject-${spec.$3}.png',
          ),
        );
      }
      await tester.ensureVisible(find.text('모의고사 성적 추이'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<LabGradeTrend>(find.byType(LabGradeTrend)).rankScale,
        9,
      );
      if (const bool.fromEnvironment('UI_RENDER')) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/internal_lab/insights-mock-${spec.$3}.png',
          ),
        );
      }
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('영어 · 고2 · 2026학년도 · 절대평가').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LabGradeTrend>(find.byType(LabGradeTrend))
            .points
            .where((p) => p.value != null)
            .map((p) => p.value),
        [3, 2, 1],
      );
      await tester.scrollUntilVisible(
        find.text('오답 복습 이어가기'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('오답 복습 이어가기'));
      expect(reviews, 1);
      expect(find.text('복습할 오답 2개'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
