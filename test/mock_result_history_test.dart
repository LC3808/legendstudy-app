import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_repository.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'mock_scoring_test.dart' show FakeScoring;
import 'study_repository_test.dart' show config;
import 'support/grade_fixture.dart';

Map<String, dynamic> resultRow({String id = 'attempt', int? grade = 2}) => {
  'attempt_id': id,
  'exam_id': 'exam',
  'exam_title': '2026년 6월 고2 모의고사',
  'subject_label': '국어',
  'subject_id': 'subject',
  'exam_subject_id': 'occurrence',
  'answer_key_version_id': 'key-v1',
  'paper_variant': 'common',
  'year': 2026,
  'academic_year': null,
  'grade_level': 2,
  'exam_date': '2026-06-04',
  'raw_score': 88,
  'max_score': 100,
  'grade_best': grade,
  'grade_worst': grade,
  'grade_kind': grade == null ? 'unavailable' : 'estimated',
  'actual_grade': null,
  'grade_basis': {'source_name': 'Synthetic verified fixture'},
  'cutoff_revision': 'fixture-v1',
  'submitted_at': '2026-12-06T01:00:00Z',
  'attempt_number': 1,
};

class HistoryFake implements MockResultHistoryRepository {
  HistoryFake(this.owner);
  @override
  final String? owner;
  final queries = <MockResultQuery>[];
  bool fail = false, filterFail = false;
  Completer<List<MockResultRecord>>? pending;
  List<MockResultRecord> rows = [MockResultRecord.fromJson(resultRow())];
  @override
  Future<List<MockResultRecord>> results(MockResultQuery query) async {
    queries.add(query);
    if (fail) throw const ScoringFailure();
    return pending == null ? rows : pending!.future;
  }

  @override
  Future<MockResultFilters> filters() async {
    if (filterFail) throw const ScoringFailure();
    return MockResultFilters.fromJson({
      'years': [2026, 2025, 2024],
      'grade_levels': [1, 2, 3],
      'subjects': [
        {'id': 'subject', 'label': '국어'},
        {'id': 'math', 'label': '수학'},
      ],
    });
  }

  @override
  Future<ScoringAttempt> resultDetail(MockResultRecord record) =>
      throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'decimal SQL result and derived policy round-trip without losing precision',
    () async {
      final fixture =
          jsonDecode(
                File(
                  'supabase/candidates/grade_policy_20261206/decimal_flutter_fixture.json',
                ).readAsStringSync(),
              )
              as Map;
      final summary = Map<String, dynamic>.from(fixture['summary'] as Map);
      final detail = Map<String, dynamic>.from(fixture['detail'] as Map);
      final repo = SupabaseScoringRepository(
        config,
        MockClient(
          (request) async => http.Response(
            jsonEncode(
              request.url.path.endsWith('/list_own_mock_results')
                  ? [summary]
                  : detail,
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
        owner: detail['user_id'] as String,
        token: 'isolated-token',
        decimalScoring: true,
      );
      final record = (await repo.results(const MockResultQuery())).single;
      final result = await repo.resultDetail(record);
      expect(record.rawScore, 3.5);
      expect(record.gradeLabel, '3등급');
      expect(record.cutoffDescription, contains('3등급: 3.5점'));
      expect(result.result!.rawScore, 3.5);
      expect(result.draft.availability.scoringVersion, 'mixed-v3-decimal');
      expect(result.result!.answers.map((a) => a.points), [1.5, 2, 2.5]);
    },
  );
  test(
    'real isolated SQL response round-trips through Flutter result detail',
    () async {
      final fixture =
          jsonDecode(
                File(
                  'supabase/candidates/mock_results_20261206/flutter_contract_fixture.json',
                ).readAsStringSync(),
              )
              as Map;
      for (final raw in fixture['results'] as List) {
        final item = raw as Map;
        final summary = Map<String, dynamic>.from(item['summary'] as Map);
        final detail = Map<String, dynamic>.from(item['detail'] as Map);
        final repo = SupabaseScoringRepository(
          config,
          MockClient(
            (request) async => http.Response(
              jsonEncode(
                request.url.path.endsWith('/list_own_mock_results')
                    ? [summary]
                    : detail,
              ),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
          owner: detail['user_id'] as String,
          token: 'isolated-fixture',
        );
        final record = (await repo.results(
          MockResultQuery(attemptId: summary['attempt_id'] as String),
        )).single;
        final result = await repo.resultDetail(record);
        expect(record.rawScore, 100);
        expect(record.gradeLabel, '예상 1등급');
        expect(result.result!.rawScore, record.rawScore);
        expect(result.result!.answers.length, 30);
        expect(record.cutoffDescription, contains('1등급:'));
        expect(record.actualGrade, isNull);
      }
    },
  );
  test('server projection keeps expected and actual grades distinct', () {
    final r = MockResultRecord.fromJson(resultRow());
    expect(r.gradeLabel, '예상 2등급');
    expect(r.actualGrade, isNull);
    expect(
      MockResultRecord.fromJson(resultRow(grade: null)).gradeLabel,
      '등급 산출 준비 중',
    );
    expect(
      MockResultRecord.fromJson({
        ...resultRow(),
        'grade_kind': 'confirmed',
      }).gradeLabel,
      '2등급',
    );
    expect(
      MockResultRecord.fromJson({...resultRow(), 'grade_worst': 3}).gradeLabel,
      '예상 2~3등급',
    );
    expect(
      () => MockResultRecord.fromJson({...resultRow(), 'grade_best': 10}),
      throwsFormatException,
    );
    expect(
      () => MockResultRecord.fromJson({...resultRow(), 'raw_score': 101}),
      throwsFormatException,
    );
  });
  test(
    'own RPC uses server filters and exclusive keyset cursor, no user supplied identity',
    () async {
      final requests = <http.Request>[];
      final repo = SupabaseScoringRepository(
        config,
        MockClient((r) async {
          requests.add(r);
          return http.Response(
            jsonEncode([resultRow()]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        owner: 'A',
        token: 'test-token',
      );
      final rows = await repo.results(
        MockResultQuery(
          year: 2026,
          gradeLevel: 2,
          subjectId: 'subject',
          beforeAt: DateTime.utc(2026, 12, 7),
          beforeId: 'z',
        ),
      );
      expect(rows.single.rawScore, 88);
      final body = jsonDecode(requests.single.body) as Map;
      expect(body['p_year'], 2026);
      expect(body['p_grade_level'], 2);
      expect(body.containsKey('user_id'), false);
      expect(requests.single.url.path, endsWith('/rpc/list_own_mock_results'));
    },
  );
  test('duplicate/out-of-order/foreign filter result fails closed', () async {
    for (final data in [
      [resultRow(), resultRow()],
      [
        resultRow(),
        {...resultRow(id: 'b'), 'submitted_at': '2026-12-07T01:00:00Z'},
      ],
      [
        {...resultRow(), 'year': 2025},
      ],
    ]) {
      final repo = SupabaseScoringRepository(
        config,
        MockClient(
          (r) async => http.Response(
            jsonEncode(data),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
        owner: 'A',
        token: 'x',
      );
      await expectLater(
        repo.results(const MockResultQuery(year: 2026)),
        throwsFormatException,
      );
    }
  });
  test(
    'guest never queries private records; HTTP error is not empty',
    () async {
      var count = 0;
      final client = MockClient((r) async {
        count++;
        return http.Response('{"code":"PGRST202"}', 404);
      });
      await expectLater(
        SupabaseScoringRepository(
          config,
          client,
        ).results(const MockResultQuery()),
        throwsA(isA<ScoringFailure>()),
      );
      expect(count, 0);
      await expectLater(
        SupabaseScoringRepository(
          config,
          client,
          owner: 'A',
          token: 'x',
        ).results(const MockResultQuery()),
        throwsA(isA<ScoringFailure>()),
      );
      expect(count, 1);
    },
  );
  test(
    'detail reuses immutable result; owner and score mismatch rejected',
    () async {
      final fixture = GradeFixture('unavailable', owner: 'A');
      final attempt = ScoringAttempt(
        id: 'attempt',
        title: '시험',
        draft: gradeDraft(
          'unavailable',
          List.generate(100, (i) => i < 88 ? 1 : 2),
        ),
      );
      final repo = SupabaseScoringRepository(
        config,
        fixture.transport,
        owner: 'A',
        token: 'x',
      );
      await repo.submit(attempt);
      final row = MockResultRecord.fromJson({
        ...resultRow(),
        'submitted_at': '2026-09-14T00:00:00Z',
      });
      final detail = await repo.resultDetail(row);
      expect(detail.result!.rawScore, 88);
      expect(detail.result!.grade, isNull);
      await expectLater(
        repo.resultDetail(
          MockResultRecord.fromJson({...resultRow(), 'raw_score': 89}),
        ),
        throwsFormatException,
      );
      await expectLater(
        SupabaseScoringRepository(
          config,
          fixture.transport,
          owner: 'B',
          token: 'x',
        ).resultDetail(row),
        throwsFormatException,
      );
    },
  );

  Future<StudyController> mount(
    WidgetTester t,
    HistoryFake history, {
    Stream<AuthStatus>? auth,
  }) async {
    final study = StudyController(
      TestClock(),
      TestStore(),
      () => TestRepo('A'),
    );
    study.identity('A', resolved: true);
    addTearDown(study.dispose);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          mockResultRepositoryProvider.overrideWithValue(() => history),
          scoringRepositoryProvider.overrideWithValue(
            () => FakeScoring(history.owner),
          ),
          authStateProvider.overrideWith(
            (ref) => auth ?? Stream.value(AuthStatus(history.owner)),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MockResultsPanel(owner: history.owner!, study: study),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return study;
  }

  testWidgets(
    'groups subjects under exam, shows expected grade and server filtering',
    (t) async {
      final history = HistoryFake('A');
      history.rows.add(
        MockResultRecord.fromJson({
          ...resultRow(id: 'second'),
          'subject_label': '수학',
          'subject_id': 'math',
          'raw_score': 72,
        }),
      );
      await mount(t, history);
      expect(find.text('2026년 6월 고2 모의고사'), findsOneWidget);
      expect(find.text('88 / 100점'), findsOneWidget);
      expect(find.text('예상 2등급'), findsNWidgets(2));
      await t.tap(find.byKey(const Key('score-grade-filter')));
      await t.pumpAndSettle();
      await t.tap(find.text('고1').last);
      await t.pumpAndSettle();
      expect(history.queries.last.gradeLevel, 1);
    },
  );
  testWidgets('query failure stays error, retry recovers; empty is distinct', (
    t,
  ) async {
    final history = HistoryFake('A')..fail = true;
    await mount(t, history);
    expect(find.textContaining('불러오지 못했어요'), findsOneWidget);
    expect(find.text('아직 저장된 성적이 없어요.'), findsNothing);
    history
      ..fail = false
      ..rows = [];
    await t.tap(find.text('다시 시도'));
    await t.pumpAndSettle();
    expect(find.text('아직 저장된 성적이 없어요.'), findsOneWidget);
    expect(find.text('1페이지'), findsNothing);
    expect(find.text('다음'), findsNothing);
    expect(find.text('모의고사 시작하기'), findsOneWidget);
  });
  testWidgets('pagination cursor uses last visible row, not extra lookahead', (
    t,
  ) async {
    final history = HistoryFake('A')
      ..rows = List.generate(
        21,
        (i) => MockResultRecord.fromJson(resultRow(id: 'id-$i')),
      );
    await mount(t, history);
    await t.ensureVisible(find.text('다음'));
    await t.tap(find.text('다음'));
    await t.pumpAndSettle();
    expect(history.queries.last.beforeId, 'id-19');
    expect(find.text('2페이지'), findsOneWidget);
  });
  test('malformed grade evidence is rejected before rendering', () {
    for (final evidence in [
      {
        'references': [null],
      },
      {
        'references': List.filled(8, {
          'grade': 1,
          'minimum': '90',
          'maximum': 90,
        }),
      },
      {
        'minimum_scores': [90, 80],
      },
    ]) {
      expect(
        () => MockResultRecord.fromJson({
          ...resultRow(),
          'grade_basis': evidence,
        }),
        throwsFormatException,
      );
    }
  });
  testWidgets('private response timeout is an error, never empty success', (
    t,
  ) async {
    final response = Completer<http.Response>();
    final repo = SupabaseScoringRepository(
      config,
      MockClient((_) => response.future),
      owner: 'A',
      token: 'x',
    );
    final expectation = expectLater(
      repo.results(const MockResultQuery()),
      throwsA(isA<TimeoutException>()),
    );
    await t.pump(const Duration(seconds: 21));
    await expectation;
    response.complete(http.Response('[]', 200));
    await t.pump();
  });
  testWidgets(
    'late account A storage confirmation stays hidden after account B signs in',
    (t) async {
      final auth = StreamController<AuthStatus>();
      addTearDown(auth.close);
      final history = HistoryFake('A')
        ..pending = Completer<List<MockResultRecord>>();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            mockResultRepositoryProvider.overrideWithValue(() => history),
            authStateProvider.overrideWith((ref) => auth.stream),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: MockResultSyncNotice(attemptId: 'attempt', owner: 'A'),
            ),
          ),
        ),
      );
      auth.add(const AuthStatus('A'));
      await t.pump();
      await t.pump();
      expect(find.text('수능 LAB 반영 확인 중'), findsOneWidget);
      auth.add(const AuthStatus('B'));
      await t.pump();
      await t.pump();
      history.pending!.complete([MockResultRecord.fromJson(resultRow())]);
      await t.pumpAndSettle();
      expect(find.textContaining('수능 LAB 저장 확인'), findsNothing);
      expect(history.queries.length, 1);
    },
  );
  test(
    'filter metadata is one authenticated call; duplicate subject IDs fail closed',
    () async {
      final calls = <String>[];
      final repo = SupabaseScoringRepository(
        config,
        MockClient((r) async {
          calls.add(r.url.path);
          return http.Response(
            jsonEncode({
              'years': [2026, 2024],
              'grade_levels': [1, 3],
              'subjects': [
                {'id': 'math', 'label': 'Mathematics'},
              ],
            }),
            200,
          );
        }),
        owner: 'A',
        token: 'x',
      );
      final filters = await repo.filters();
      expect(filters.years, [2026, 2024]);
      expect(calls.single, endsWith('/rpc/own_mock_result_filters'));
      expect(
        () => MockResultFilters.fromJson({
          'years': <int>[],
          'grade_levels': <int>[],
          'subjects': [
            {'id': 'math', 'label': 'Math A'},
            {'id': 'math', 'label': 'Math B'},
          ],
        }),
        throwsFormatException,
      );
    },
  );
  testWidgets(
    'filter failure does not hide loaded records and has independent retry',
    (t) async {
      final history = HistoryFake('A')..filterFail = true;
      await mount(t, history);
      expect(find.textContaining('88 / 100점'), findsOneWidget);
      expect(find.text('필터를 불러오지 못했어요. 다시 시도'), findsOneWidget);
      history.filterFail = false;
      await t.tap(find.text('필터를 불러오지 못했어요. 다시 시도'));
      await t.pumpAndSettle();
      expect(find.text('필터를 불러오지 못했어요. 다시 시도'), findsNothing);
      expect(history.queries.length, 1);
    },
  );
  testWidgets('fixture Flutter review render', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await mount(t, HistoryFake('A'));
    expect(t.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/mock_lab_20261206.png'),
    );
  });
}
