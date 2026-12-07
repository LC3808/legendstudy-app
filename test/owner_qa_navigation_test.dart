import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/presentation/mock_exam_panel.dart';
import 'package:legendstudy_app/features/study/presentation/official_mock_selector.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_repository.dart';

import 'mock_exam_test.dart' show TestAlerts;
import 'mock_scoring_test.dart' show FakeScoring, availability;
import 'mock_result_history_test.dart' show HistoryFake;
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

class Papers extends FakeScoring {
  Papers() : super('A');
  @override
  Future<List<ScoringPaper>> availablePapers() async => [
    for (final row in [
      ('국어', 'korean', '국어'),
      ('통합사회', 'integrated_social', '통합'),
      ('통합과학', 'integrated_science', '통합'),
      ('영어', 'english', '영어'),
      ('한국사', 'korean_history', '한국사'),
      ('수학', 'math', '수학'),
    ])
      ScoringPaper(
        availability(),
        '시험',
        subjectLabel: row.$1,
        subjectCode: row.$2,
        subjectCategory: row.$3,
      ),
  ];
}

void main() {
  testWidgets(
    'official subject changes synchronize displayed duration and actual setup',
    (t) async {
      final scoring = Papers();
      final study = StudyController(
        TestClock(),
        TestStore(),
        () => TestRepo('A'),
        scoringRepository: () => scoring,
        ticking: false,
      );
      addTearDown(study.dispose);
      study.identity('A', resolved: true);
      await study.settled;
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MockExamPanel(
                  study: study,
                  start: () async {},
                  notifications: TestAlerts(),
                  startBusy: false,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final row in [
        (0, '국어', 80),
        (1, '탐구', 30),
        (2, '탐구', 30),
        (3, '영어', 70),
        (4, '한국사', 30),
        (5, '수학', 100),
      ]) {
        await t
            .widget<OfficialMockSelector>(find.byType(OfficialMockSelector))
            .onPaper(row.$1);
        await t.pumpAndSettle();
        final field = find.byKey(ValueKey('mock-duration-${row.$2}'));
        expect(field, findsOneWidget);
        expect(t.state<FormFieldState<String>>(field).value, row.$2);
        expect(study.mockSetup!.plannedSeconds, row.$3 * 60);
        expect(
          study.mockSetup!.subject,
          (await scoring.availablePapers())[row.$1].subjectLabel,
        );
      }
    },
  );
  for (final overlay in [false, true]) {
    testWidgets('score history is visible above root result overlay=$overlay', (
      t,
    ) async {
      final history = HistoryFake('A');
      final router = GoRouter(
        initialLocation: '/study',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => shell,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/study',
                    builder: (context, _) => Scaffold(
                      body: overlay
                          ? TextButton(
                              onPressed: () =>
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const Scaffold(
                                        body: MockResultSyncNotice(
                                          attemptId: 'attempt',
                                          owner: 'A',
                                        ),
                                      ),
                                    ),
                                  ),
                              child: const Text('결과 열기'),
                            )
                          : const MockResultSyncNotice(
                              attemptId: 'attempt',
                              owner: 'A',
                            ),
                    ),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/lab/scores',
                    builder: (_, _) => const Scaffold(body: Text('성적 목록 도착')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(const AuthStatus('A')),
            ),
            mockResultRepositoryProvider.overrideWithValue(() => history),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();
      if (overlay) {
        await t.tap(find.text('결과 열기'));
        await t.pumpAndSettle();
      }
      await t.tap(find.text('수능 LAB 성적 기록 보기'));
      await t.pumpAndSettle();
      expect(find.text('성적 목록 도착'), findsOneWidget);
      expect(find.text('수능 LAB 성적 기록 보기'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
