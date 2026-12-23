import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:legendstudy_app/features/internal_grades/learning_insight_summary.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insight_presentation.dart';
import 'package:legendstudy_app/features/internal_grades/lab_presentation.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';

import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/study/trends/study_trends.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights_page.dart';
import 'package:legendstudy_app/features/internal_grades/learning_overview_card.dart';

class PendingInsightGrades extends MemoryGradeRepository {
  PendingInsightGrades() : super('owner-a');
  final pending = Completer<List<Map<String, dynamic>>>();
  int calls = 0;
  @override
  Future<List<Map<String, dynamic>>> metrics() {
    calls++;
    return pending.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('APP96_QA')) {
    testWidgets('compact study evidence retains missing prior period', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 12, 3).millisecondsSinceEpoch;
      final records = [
        StudyRecord(
          id: 'study',
          startedMs: now - 60000,
          endedMs: now,
          segments: [ActiveSegment(0, 60000)],
          subject: '영어',
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LearningInsightPresentation(
                summary: buildLearningOverview(records, now),
                records: records,
                onStart: () {},
                compact: true,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('공부 시간 집계 근거'));
      await tester.pumpAndSettle();
      expect(find.textContaining('지난주 같은 기간에 비교할 기록이 없어요.'), findsOneWidget);
    });
  }
  setUpAll(() async {
    if (const bool.fromEnvironment('UI_RENDER')) {
      for (final family in ['Roboto', 'Ahem']) {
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
    }
  });
  testWidgets('account A B A permanently discards pending grade insights', (
    tester,
  ) async {
    final auth = StreamController<AuthStatus>.broadcast();
    addTearDown(auth.close);
    final repo = PendingInsightGrades();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((_) => auth.stream),
          learningStudyGoalProvider.overrideWithValue(null),
          learningLocalRecordsProvider.overrideWithValue([]),
          trendRemoteProvider.overrideWith((_, bounds) async => []),
        ],
        child: MaterialApp(home: LearningInsightsPage(repository: repo)),
      ),
    );
    auth.add(const AuthStatus('owner-a'));
    await tester.pump();
    await tester.pump();
    expect(repo.calls, 1);
    auth.add(const AuthStatus('owner-b'));
    await tester.pump();
    await tester.pump();
    auth.add(const AuthStatus('owner-a'));
    await tester.pump();
    await tester.pump();
    repo.pending.complete([
      {'group': 'overall', 'scheme': 'rank5', 'average': 1.23},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('로그인 상태를 다시 확인해 주세요.'), findsOneWidget);
    expect(find.textContaining('1.23'), findsNothing);
    expect(repo.calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  final now = DateTime.utc(2026, 12, 12, 3).millisecondsSinceEpoch;
  StudyRecord row(String id, int day, int minutes) {
    final begin = DateTime.utc(2026, 12, day).millisecondsSinceEpoch;
    return StudyRecord(
      id: id,
      startedMs: begin,
      endedMs: begin + minutes * 60000,
      segments: [ActiveSegment(0, minutes * 60000)],
      subject: '국어',
    );
  }

  final records = [
    row('mon', 7, 60),
    row('wed', 9, 90),
    row('thu', 10, 40),
    row('fri', 11, 60),
    row('sat', 12, 90),
    row('last', 1, 120),
  ];
  final sample = buildLearningOverview(
    records,
    now,
    goal: {'daily_minutes': 60, 'weekly_minutes': 600},
    gradeMetrics: [
      {
        'group': 'overall',
        'scheme': 'rank5',
        'change': -.6,
        'latest_term': {
          'average': 2.5,
          'missing_count': 0,
          'academic_year': 2026,
          'grade': 2,
          'semester': 2,
        },
        'prior_term': {
          'average': 3.1,
          'missing_count': 0,
          'academic_year': 2026,
          'grade': 2,
          'semester': 1,
        },
      },
      {
        'group': 'subject:수학',
        'scheme': 'rank5',
        'average': 3.5,
        'eligible_count': 1,
        'missing_count': 0,
      },
    ],
  );
  for (final spec in [
    (360.0, 1.0, '360'),
    (390.0, 1.0, '390'),
    (360.0, 2.0, '200pct'),
  ]) {
    testWidgets('real study hierarchy ${spec.$3}', (tester) async {
      tester.view.physicalSize = Size(spec.$1, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var starts = 0;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(spec.$2)),
            child: child!,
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
                  summary: sample,
                  records: records,
                  onStart: () => starts++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1시간'), findsOneWidget);
      expect(find.text('30분'), findsOneWidget);
      expect(find.text('오늘 목표 달성!'), findsOneWidget);
      if (const bool.fromEnvironment('UI_RENDER')) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/internal_lab/insight-after-${spec.$3}.png',
          ),
        );
      }
      await tester.scrollUntilVisible(find.text('지금 공부 시작하기'), 150);
      await tester.tap(find.text('지금 공부 시작하기'));
      expect(starts, 1);
      await tester.scrollUntilVisible(find.byType(LearningWeekBars), 150);
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel('화요일 기록 없음'), findsOneWidget);
      expect(find.bySemanticsLabel('토요일 1시간 30분'), findsOneWidget);
      semantics.dispose();
      await tester.scrollUntilVisible(find.text('성적의 변화'), 150);
      await tester.ensureVisible(find.text('등급이 좋아졌어요'));
      await tester.pumpAndSettle();
      if (const bool.fromEnvironment('UI_RENDER') && spec.$3 == '390') {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/internal_lab/insight-grade-after-390.png'),
        );
      }
      expect(find.text('등급이 좋아졌어요'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('공부하러 가기'), 150);
      await tester.tap(find.text('공부하러 가기'));
      expect(starts, 2);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('compact home shows only useful study summary', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LearningInsightPresentation(
            summary: sample,
            records: records,
            compact: true,
            onStart: () {},
          ),
        ),
      ),
    );
    expect(find.text('1시간'), findsOneWidget);
    expect(find.text('30분'), findsOneWidget);
    expect(find.text('이번 주 5시간 40분'), findsOneWidget);
    expect(find.byType(LearningWeekBars), findsNothing);
    expect(find.text('성적의 변화'), findsNothing);
    expect(find.text('다음 공부는 이렇게'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('insights empty honest and accessible at 360px scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: LearningInsightsPage(
              repository: MemoryGradeRepository('synthetic'),
              preview: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('첫 기록을 기다려요'), 250);
      expect(find.text('첫 기록을 기다려요'), findsOneWidget);
      expect(find.textContaining('2시간 15분'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('지금 공부 시작하기'), 400);
      await tester.tap(find.text('지금 공부 시작하기'));
      await tester.pump();
      expect(find.text('앱에서는 기존 학습 화면으로 연결돼요.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
