import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:legendstudy_app/features/internal_grades/learning_insight_summary.dart';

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
  for (final scale in [1.0, 2.0]) {
    testWidgets('populated overview at 360px scale $scale', (tester) async {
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
            home: Scaffold(
              body: SingleChildScrollView(
                child: LearningOverviewCard(
                  repository: MemoryGradeRepository('synthetic'),
                  preview: true,
                  summaryOverride: const LearningOverviewSummary(
                    asOfMs: 0,
                    todayMs: 5400000,
                    weekMs: 14400000,
                    priorComparableMs: 10800000,
                    streakDays: 4,
                    streakCapped: false,
                    dailyGoalPercent: 150,
                    weeklyGoalPercent: 80,
                    gradeChanges: [
                      AcademicInsightChange(
                        label: '입력한 최근 두 학기 평균 차이',
                        current: 2.5,
                        previous: 3.1,
                        basis: '5등급제 · 입력 내신 기록',
                        sourceIds: [],
                      ),
                    ],
                    mockChanges: [],
                    recommendations: [
                      LearningRecommendation('수학', 'rank5', 3.5, null),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('오늘 기록 1시간 30분'), findsOneWidget);
      expect(find.text('오늘 목표 150%'), findsOneWidget);
      if (const bool.fromEnvironment('UI_RENDER')) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/internal_lab/learning-overview-${scale == 1 ? '360' : '200pct'}.png',
          ),
        );
      }
      await tester.scrollUntilVisible(find.textContaining('수학 학습 계획'), 200);
      expect(find.textContaining('과목 기록 없음'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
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
