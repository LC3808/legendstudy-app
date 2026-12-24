import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/admissions/admissions.dart';
import 'package:legendstudy_app/features/analytics/domain/analytics_service.dart';
import 'package:legendstudy_app/features/analytics/usage_actions.dart';
import 'package:legendstudy_app/features/applications/application_repository.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/lab/mock_results_panel.dart';
import 'package:legendstudy_app/features/home/university_news/university_news.dart';
import 'package:legendstudy_app/features/home/university_news/university_news_widgets.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';

class _Events implements AnalyticsService {
  final events = <String>[];
  @override
  void logEvent(String name, [Map<String, Object?>? params]) {
    expect(params?.values.toList(), [2]);
    events.add(name);
  }

  @override
  void setScreen(String name) {}
  @override
  void setUserId(String? id) {}
}

class _History extends Fake implements MockResultHistoryRepository {
  @override
  String get owner => 'qa';
  @override
  Future<List<MockResultRecord>> results(MockResultQuery query) async => [
    MockResultRecord.fromJson({
      'attempt_id': 'not sent',
      'exam_id': 'same',
      'exam_title': '9월 모의평가',
      'subject_label': '수학 · 미적분',
      'exam_subject_id': 'private',
      'answer_key_version_id': 'private',
      'paper_variant': 'A',
      'year': 2026,
      'max_score': 100,
      'raw_score': 75,
      'actual_grade': 2,
      'grade_kind': 'unavailable',
      'submitted_at': '2026-09-02T04:00Z',
      'attempt_number': 1,
    }),
  ];
}

GradeCourse _grade({
  int scale = 9,
  String? achievement = 'B',
  String category = 'general',
  String name = '독서',
}) => GradeCourse(
  id: 'private',
  revision: 1,
  context: {
    'grade': 2,
    'semester': 1,
    'curriculum': scale == 9 ? '2015' : '2022',
  },
  values: {
    'category': category,
    'subject_group': '국어',
    'subject_name': name,
    'scheme': 'rank$scale',
    'rank_grade': 2,
    'credits': 3,
    'achievement': achievement,
    'raw_score': 88,
  },
);

class _Grades extends MemoryGradeRepository {
  _Grades(this.grades) : super('qa');
  final List<GradeCourse>? grades;
  @override
  Future<List<GradeCourse>> list() async => grades ?? [_grade()];
}

const _rule = <String, dynamic>{
  'id': 'test-rule',
  'revision': 'test-version',
  'university_id': 'university',
  'university': '예시대학교',
  'campus': '제1캠퍼스',
  'year': 2027,
  'track': '지역균형전형',
  'phase': '수시',
  'scope': '인문계열 학생부교과전형 모집단위 (특별전형 제외)',
  'note': '공식 모집요강에서 지원 가능 여부를 확인하세요.',
  'school': true,
  'stage': 'guide',
  'source': {
    'title': '예시 모집요강',
    'pages': [7, 15],
  },
  'fields': [
    {'key': 'g_math', 'label': '수학 등급', 'step': 1, 'min': 1, 'max': 9},
    {'key': 'test', 'label': '소수점 입력', 'min': 0, 'max': 9, 'step': 0.1},
  ],
};
const _actual = <String, dynamic>{
  'state': 'full',
  'score': 816,
  'maximum': 900,
  'parts': [
    {'label': '국어', 'value': 200, 'unit':'점'},
  ],
  'minimum': {
    'status': 'met',
    'message': '기준 충족',
    'combinations': ['수학과 국어'],
  },
  'eligibility': {'status': 'university', 'message': '추천 대상 여부를 확인하세요.'},
};
final _answer = <String, dynamic>{
  'rule': _rule,
  'actual': _actual,
  'scenario': {..._actual, 'score': 822, 'delta': 6},
  'target': {..._actual, 'score': 829, 'delta': 13},
  'effects': [
    {'label': '국어 한 등급 올리면', 'delta': 2.5},
  ],
  'comparison': {
    'available': true,
    'label': '최종 등록자 평균',
    'value': 810,
    'delta': 6,
  },
};

const _render = bool.fromEnvironment('ADMISSION_CHIPS_RENDER');
const _shots = String.fromEnvironment('SCORE_SHOTS');
const _cases = String.fromEnvironment('SCORE_CASES');

Future<void> _start(
  WidgetTester t,
  double width,
  AdmissionsRpc rpc,
  _Events events, {
  bool dashboard = false,
  Widget? child,
  List<GradeCourse>? grades,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AuthStatus('qa')),
        ),
        applicationsProvider.overrideWith((ref) async => []),
        if (child != null)
          universityNewsProvider.overrideWith(
            (ref) async => const UniversityNewsFeed([], [], []),
          ),
        admissionsRpcProvider.overrideWithValue(rpc),
        internalCapabilitiesProvider.overrideWith(
          (ref) async => {'grades': true},
        ),
        internalGradeRepositoryProvider.overrideWithValue(_Grades(grades)),
        mockResultRepositoryProvider.overrideWithValue(() => _History()),
        usageActionsProvider.overrideWithValue(UsageActions(events)),
      ],
      child: MaterialApp(
        theme: _render
            ? AppTheme.light.copyWith(
                appBarTheme: AppTheme.light.appBarTheme.copyWith(
                  titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                      ?.copyWith(fontFamily: 'Roboto'),
                ),
              )
            : AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(width == 360 ? 2 : 1)),
          child: child!,
        ),
        home: Scaffold(
          body: child != null
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: child,
                )
              : dashboard
              ? const AdmissionsPage()
              : const Center(child: AdmissionScoreButton()),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _reveal(WidgetTester t, Finder f) async {
  await Scrollable.ensureVisible(t.element(f), alignment: 0.25);
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String name) async {
  final f = find.text(name).first;
  await _reveal(t, f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, String name) async {
  expect(t.takeException(), isNull);
  if (_render && _shots.isNotEmpty) {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_shots/$name.png'),
    );
  }
}

void main() {
  setUpAll(() async {
    if (!_render) return;
    await (FontLoader(
      'Pretendard',
    )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
    for (final family in ['Roboto', 'Ahem']) {
      await (FontLoader(family)..addFont(
            File(
              '/System/Library/Fonts/AppleSDGothicNeo.ttc',
            ).readAsBytes().then(ByteData.sublistView),
          ))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets(
    'R6 typed parts, no fictitious maximum or ambiguous legacy unit',
    (t) async {
      const parts = <Json>[
        {'label': '교과 반영점수', 'value': 87.84, 'unit': '점'},
        {'label': '석차등급 가중평균', 'value': 2, 'unit': '등급', 'direction': 'lower'},
        {'label': '반영 과목 수', 'value': 15, 'unit': '과목'},
        {'label': '미인정 결석 환산 일수', 'value': 0, 'unit': '일'},
        {'label': '봉사 만점까지 남은 시간', 'value': 15, 'unit': '시간'},
        {'label': '반영 학점', 'value': 20, 'unit': '학점'},
        {'label': '이수단위 합계', 'value': 25, 'unit': '이수단위'},
        {'label': '반영 계수', 'value': 1.2, 'unit': ''},
        {'label': '배수', 'value': 3, 'unit': '배'},
        {'label': '반영 비율', 'value': 80, 'unit': '%'},
        {'label': '이전 자료', 'value': 7},
      ];
      await _start(
        t,
        390,
        (_, _) async => {},
        _Events(),
        child: AdmissionScoreResult({
          'rule': _rule,
          'actual': {
            ..._actual,
            'maximum': null,
            'score': 87.84,
            'parts': parts,
          },
        }, onView: (_) {}),
      );
      expect(find.textContaining('막대'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await _tap(t, '현재 성적 · 반영점수');
      for (final (i, value) in [
        '87.84점',
        '2.0등급',
        '15과목',
        '0일',
        '15시간',
        '20학점',
        '25이수단위',
        '1.2',
        '3배',
        '80%',
        '7',
      ].indexed) {
        expect(find.text('${parts[i]["label"]} · $value'), findsOneWidget);
      }
      expect(find.textContaining('숫자가 작을수록'), findsOneWidget);
      await _shot(t, 'app-r6-units');
    },
  );
  if (admissionsScoreEnabled) {
    testWidgets(
      'R6 goal chooses its university history without passing present-day IDs',
      (t) async {
        const goal = <String, dynamic>{
          'id': 'qa',
          'name': '부산대학교',
          'university_id': 'u',
          'year': 2028,
          'unit_id': 'now',
          'unit': '기계공학부',
          'track_ids': ['2028'],
          'campus_id': 'present',
        };
        final old = <String, dynamic>{
          ..._rule,
          'mode': 'indicator',
          'basis_kind': 'manual',
          'school': false,
          'university_id': 'u',
          'university': '부산대학교',
          'year': 2025,
          'scope': '공식 입결 비교용 합성 자료',
          'stage': 'statistics',
          'has_benchmarks': true,
          'fields': [
            {
              'label': '당시 모집단위',
              'key': 'department',
              'min': 0,
              'max': 1,
              'step': 1,
              'options': ['기계공학부', '전기공학과'],
            },
            {
              'label': '공식 환산점수',
              'key': 'mean',
              'min': 0,
              'max': 100,
              'step': 1,
            },
            {
              'label': '같은 기준인가요?',
              'key': 'same_basis',
              'min': 0,
              'max': 1,
              'step': 1,
              'options': ['확인 전', '동일 기준'],
            },
          ],
        };
        final requests = <Json>[];
        await _start(
          t,
          390,
          (name, args) async {
            expect(name, 'score');
            final r = args['p_request'] as Json;
            requests.add(r);
            if (r['rule_id'] != null) {
              return {
                'rule': old,
                'actual': _actual,
                'benchmarks': [
                  {
                    'label': '공식 평균',
                    'basis': '동일 모집단·9등급제 (합성)',
                    'value': 78,
                    'mine': 80,
                    'unit': '점',
                    'delta': 2,
                    'source': 'https://example.org',
                    'lower': false,
                  },
                ],
              };
            }
            return {
              'rules': r['year'] == 2028
                  ? <Json>[]
                  : [
                      old,
                      {...old, 'university_id': 'other', 'university': '다른 대학'},
                    ],
            };
          },
          _Events(),
          child: const AdmissionScoreButton(scope: goal),
        );
        await _tap(t, '나의 환산점수');
        await _tap(t, '이 대학 입결 비교');
        expect(requests.last, {'university_id': 'u'});
        expect(find.textContaining('다른 대학'), findsNothing);
        await _tap(t, '2025학년도');
        await _shot(t, 'app-r6-history');
        await _tap(t, '공식 입결 비교');
        await _tap(t, '기계공학부');
        await t.enterText(find.byType(TextFormField).first, '80');
        await _tap(t, '동일 기준');
        final confirm = find.widgetWithText(FilledButton, '공식 입결 비교').last;
        await _reveal(t, confirm);
        await t.tap(confirm);
        await t.pumpAndSettle();
        expect(
          requests.last.keys,
          unorderedEquals(['year', 'rule_id', 'university_id', 'values']),
        );
        expect(requests.last['year'], 2025);
        expect(requests.last['values']['department'], 0);
        expect(requests.last['values']['same_basis'], 1);
        expect(find.text('공식 입결 비교 가능'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.text('이 목표의 변화 기록'), findsNothing);
        await _shot(t, 'app-r6-comparison');
      },
    );
    testWidgets('R6 home uses server units and actionable refresh errors', (
      t,
    ) async {
      await _start(
        t,
        390,
        (_, _) async => {
          'items': [
            {
              'title': '목표 1',
              'latest': {
                'period': '누적',
                'time': '2026-12-24T10:00',
                'parts': [
                  {'label': '반영 과목 수', 'value': 15, 'unit': '과목'},
                  {'label': '봉사', 'value': 15, 'unit': '시간'},
                ],
              },
            },
            for (final code in [
              'input',
              'official',
              'grades_changed',
              'rule_changed',
              'temporary',
              'internal',
            ])
              {'title': '계산 대기', 'pending': true, 'pending_reason': code},
          ],
        },
        _Events(),
        child: const AdmissionRecent(),
      );
      expect(find.text('반영 과목 수 15과목'), findsOneWidget);
      expect(find.text('봉사 15시간'), findsOneWidget);
      for (final message in [
        '부족한 성적',
        '공식 산출 기준',
        '성적이 변경',
        '반영 기준이 변경',
        '일시적으로',
        '마치지 못했어요',
      ]) {
        expect(find.textContaining(message), findsOneWidget);
      }
    });
  }
  const delta = String.fromEnvironment('D2_REPLAY');
  if (delta.isNotEmpty) {
    final input = jsonDecode(File(delta).readAsStringSync()) as Json;
    for (final width in [360.0, 390.0]) {
      for (final key in [
        'school',
        'exam',
        'home',
        'recent',
        'x27-pnu-std-business',
        'p28-cb-0-0',
        'p28-483-5',
      ]) {
        testWidgets('Track D2 $key $width', (t) async {
          final response = input[key]?['response'] as Json?;
          await _start(
            t,
            width,
            (name, args) async {
              if (name == 'progress') return input['recent'];
              if (name == 'my_overview') {
                return {
                  'goals': [
                    {
                      'name': '경희대학교',
                      'unit': '국어국문학과',
                      'unit_id': '786fd671-737e-5fa7-b9cf-f13bd875596e',
                      'year': 2026,
                      'university_id': 'qa',
                    },
                  ],
                };
              }
              return <String, dynamic>{};
            },
            _Events(),
            child: key == 'home'
                ? const UniversityNewsCard()
                : key == 'recent'
                ? const AdmissionRecent()
                : AdmissionScoreResult(response!, onView: (_) {}),
          );
          if (key == 'home' || key == 'recent') {
            expect(find.textContaining('677.6'), findsOneWidget);
            if (key == 'recent') {
              await _tap(t, '같은 산식으로 본 변화');
              expect(find.textContaining('638.4'), findsOneWidget);
              await _reveal(t, find.text('같은 산식으로 본 변화'));
            }
          } else if (key == 'school' || key == 'exam') {
            await _reveal(t, find.text('공식 입결과 내 성적'));
            for (final b in rows(response!['benchmarks'])) {
              expect(find.textContaining('공식 입결 ${b["value"]}'), findsWidgets);
            }
          } else if (key == 'p28-483-5') {
            await _tap(t, '수능 최저 · 미충족');
          } else {
            expect(
              find.textContaining('${response!["actual"]["score"]}점'),
              findsWidgets,
            );
          }
          await _shot(t, '$key-${width.toInt()}');
          await t.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
  testWidgets('a suggested name keeps the campus without inventing IDs', (
    t,
  ) async {
    if (!admissionsScoreEnabled) return;
    Json? saved;
    Future<Object?> rpc(String name, Json args) async {
      if (name == 'my_overview') return {'goals': <Json>[]};
      if (name == 'university_detail') {
        return {
          'campuses': [
            {'campus_id': 'site', 'campus': '춘천'},
          ],
        };
      }
      if (name == 'score') {
        final req = args['p_request'] as Json;
        expect(req['action'], 'units');
        return {
          'units': req['campus_id'] == 'site' ? ['간호학과'] : <String>[],
        };
      }
      if (name == 'goal_save') {
        saved = args;
        return {'revision': 1};
      }
      throw StateError(name);
    }

    await _start(
      t,
      390,
      rpc,
      _Events(),
      child: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => editGoal(context, ref, {
            'university_id': 'uni',
            'name': '강원대학교',
          }, 2028),
          child: Text(ref.watch(ownerProvider) == null ? '대기' : '시작'),
        ),
      ),
    );
    await _tap(t, '시작');
    await _tap(t, '춘천');
    await t.enterText(find.byType(TextField).last, '간호');
    await t.pumpAndSettle();
    await _tap(t, '간호학과');
    expect(find.textContaining('분석 자료와 이름이 일치'), findsOneWidget);
    await _tap(t, '목표 저장');
    expect(saved?['p_campus_id'], 'site');
    expect(saved?['p_manual_unit'], '간호학과');
    expect(saved?['p_unit_id'], isNull);
    expect(saved?['p_track_ids'], isEmpty);
    expect(unitLabel({'manual_unit': '간호학과'}), '간호학과 · 이름으로 등록');
  });
  test('historical comparisons use the replacement and omit raw scores', () {
    final old = _grade(category: 'career');
    final current = GradeCourse(
      id: 'next',
      revision: 1,
      context: {...old.context, 'entry_year': 2022},
      values: {...old.values, 'replaces_course_key': old.id, 'mean': 74},
    );
    final course = admissionCourses(
      [old, current],
      9,
      historical: true,
    ).courses.single;
    expect(course['kind'], 'career');
    expect(course['entry_year'], 2022);
    expect(course['achievement'], 'B');
    for (final key in ['grade', 'raw', 'mean', 'replaces_course_key', 'id']) {
      expect(course.containsKey(key), isFalse);
    }
    expect(admissionCourses([current], 5, historical: true).incomplete, 1);
  });
  test('historical enrollment stays with ranked courses', () {
    for (final career in [false, true]) {
      final course = _grade(category: career ? 'career' : 'general');
      final row = GradeCourse(
        id: 'one',
        revision: 1,
        context: {...course.context, 'entry_year': 2022},
        values: {...course.values, 'enrollment_count': 8},
      );
      final c = admissionCourses(
        [row],
        9,
        historical: true,
        enrollment: true,
      ).courses.single;
      expect(c['entry_year'], 2022);
      expect(c['enrollment'], career ? null : 8);
    }
  });
  test(
    '2028 plans preserve the reported achievement band only when requested',
    () {
      final base = _grade(scale: 5, category: 'convergence', achievement: 'C');
      for (final profile in ['achievement_ac', 'achievement_ae', 'unknown']) {
        final row = GradeCourse(
          id: 'test',
          revision: 1,
          context: base.context,
          values: {
            ...base.values,
            'course_profile': profile,
            'subject_group': '사회',
            'scheme': 'achievement',
            'rank_grade': null,
          },
        );
        final c = admissionCourses(
          [row],
          5,
          distributionRule: true,
          includeBand: true,
        ).courses.single;
        expect(c['band'], {'achievement_ac': 3, 'achievement_ae': 5}[profile]);
        expect(c['achievement'], 'C');
        expect(
          admissionCourses(
            [row],
            5,
            distributionRule: true,
          ).courses.single.containsKey('band'),
          false,
        );
      }
      final dk = admissionCourses(
        [base],
        5,
        distributionRule: true,
        rankFirst: true,
      ).courses.single;
      expect(dk['grade'], 2);
      expect(dk.containsKey('achievement'), false);
    },
  );
  test('GINUE uses the recorded rank first and accepts D/E without a rank', () {
    for (final scale in [5, 9]) {
      final original = _grade(
        scale: scale,
        category: 'career',
        achievement: 'A',
      );
      GradeCourse record(String? letter, {int? grade, bool unranked = false}) =>
          GradeCourse(
            id: 'local',
            revision: 1,
            context: original.context,
            values: {
              ...original.values,
              'subject_group': '예술',
              'subject_name': '음악',
              'scheme': unranked ? 'achievement' : 'rank$scale',
              'rank_grade': grade,
              'achievement': letter,
            },
          );
      final d = record('D', unranked: true);
      final e = record('E');
      final batch = admissionCourses(
        [
          record('A', grade: 4),
          record(null, grade: 3),
          d,
          e,
          record('F'),
          record('A', grade: 10),
        ],
        scale,
        allSubjects: true,
        distributionRule: true,
        rankFirst: true,
      );
      expect(batch.incomplete, 2);
      expect(batch.courses.map((c) => c['kind']), [
        'rank',
        'rank',
        'career',
        'career',
      ]);
      expect(batch.courses.map((c) => c['grade']), [4, 3, null, null]);
      expect(batch.courses.map((c) => c['achievement']), [
        null,
        null,
        'D',
        'E',
      ]);
      expect(batch.courses.first.containsKey('achievement'), isFalse);
      expect(batch.courses.last.containsKey('grade'), isFalse);
      if (scale == 9) {
        expect(
          admissionCourses(
            [d, e],
            9,
            allSubjects: true,
            distributionRule: true,
          ).incomplete,
          2,
        );
      }
    }
  });
  test(
    'only eligible courses leave the grade repository, with no raw scores or identifiers',
    () {
      expect(admissionCourses([_grade()], 9).courses.single, {
        'name': '독서',
        'subject': '국어',
        'year': 2,
        'term': 1,
        'scale': 9,
        'kind': 'rank',
        'category': 'general',
        'credits': 3,
        'grade': 2,
      });
      final checked = admissionCourses([
        _grade(),
        _grade(scale: 5, category: 'convergence'),
        _grade(scale: 5, achievement: null),
        _grade(scale: 5, name: '과학탐구실험1'),
        _grade(scale: 5, category: 'career'),
      ], 5);
      expect(checked.incomplete, 1);
      expect(checked.courses.last['achievement'], 'B');
      expect(checked.courses.last['grade'], 2);
      final regional = admissionCourses(
        [_grade(category: 'career')],
        9,
        distributionRule: true,
      );
      expect(regional.courses.single['grade'], 2);
      expect(regional.courses.single['kind'], 'career');
      final five = _grade(scale: 5, category: 'convergence');
      final counted = GradeCourse(
        id: five.id,
        revision: 1,
        context: five.context,
        values: {...five.values, 'enrollment_count': 1},
      );
      expect(
        admissionCourses(
          [counted],
          5,
          distributionRule: true,
        ).courses.single.containsKey('enrollment'),
        isFalse,
      );
      expect(
        admissionCourses(
          [counted],
          5,
          distributionRule: true,
          enrollment: true,
        ).courses.single['enrollment'],
        1,
      );
      final noRank = GradeCourse(
        id: five.id,
        revision: 1,
        context: five.context,
        values: {...five.values}..remove('rank_grade'),
      );
      final row = admissionCourses(
        [noRank],
        5,
        distributionRule: true,
      ).courses.single;
      expect(row['grade'], isNull);
      expect(row['kind'], 'career');
    },
  );
  if (admissionsScoreEnabled) {
    testWidgets('combined LAB category must be split before import', (t) async {
      await _start(
        t,
        390,
        (_, _) async => {
          'rules': [
            {..._rule, 'formula': 'common_split'},
          ],
        },
        _Events(),
      );
      await _tap(t, '대학별 반영점수');
      await _tap(t, '학생부교과 환산');
      await _tap(t, '학기와 반영 과목을 확인했어요');
      final button = find.widgetWithText(OutlinedButton, '내신 1과목 불러오기');
      expect(t.widget<OutlinedButton>(button).onPressed, isNull);
      await _tap(t, '공통과목');
      await _tap(t, '학기와 반영 과목을 확인했어요');
      expect(t.widget<OutlinedButton>(button).onPressed, isNotNull);
      await _tap(t, '내신 1과목 불러오기');
      expect(find.text('학생부 1과목 · 성적 확인'), findsOneWidget);
    });
  }
  testWidgets('client gate and signed out prevent requests', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ownerProvider.overrideWithValue(null),
          admissionsRpcProvider.overrideWithValue(
            (_, _) async => fail('must not load'),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: AdmissionScoreButton())),
      ),
    );
    expect(find.byType(TextButton), findsNothing);
  });
  for (final width in [360.0, 390.0]) {
    testWidgets(
      'goal and school calculator at $width, separated inputs, retry and telemetry',
      (t) async {
        final sent = <Json>[];
        final events = _Events();
        await _start(
          t,
          width,
          (name, args) async {
            if (name == 'my_overview') {
              return {
                'goals': [
                  {
                    'id': 'goal',
                    'year': 2027,
                    'name': '예시대학교',
                    'unit': '글로벌도시공간인공지능융합학부',
                    'campus': '제1캠퍼스',
                    'university_id': 'university',
                    'unit_id': 'unit',
                    'tracks': ['지역균형전형'],
                    'track_ids': ['track'],
                  },
                ],
              };
            }
            if (name == 'calendar') return [];
            if (name != 'score') throw StateError(name);
            final request = args['p_request'] as Json;
            if (request['rule_id'] == null) {
              return {
                'rules': [_rule],
              };
            }
            sent.add(request);
            if (sent.length == 1) throw StateError('offline');
            return _answer;
          },
          events,
          dashboard: true,
        );
        if (!admissionsScoreEnabled) {
          expect(find.text('대학별 반영점수'), findsNothing);
          return;
        }
        await _shot(t, 'synthetic-home-$width');
        if (find.text('나의 환산점수').evaluate().isEmpty) {
          await t.scrollUntilVisible(
            find.text('나의 환산점수'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await _tap(t, '나의 환산점수');
        await _shot(t, 'synthetic-goal-$width');
        await _tap(t, '학생부교과 환산');
        await _tap(t, '학기와 반영 과목을 확인했어요');
        await _tap(t, '내신 1과목 불러오기');
        await _tap(t, '성적 선택');
        await _tap(t, '자동채점 · 9월 모의평가 · 모의 성적 기준');
        expect(find.text('2 · 수능 LAB 성적'), findsOneWidget);
        await _tap(t, '성적 선택');
        await t.enterText(find.byType(TextFormField).last, '9.5');
        await t.pumpAndSettle();
        expect(find.textContaining('입력 범위'), findsOneWidget);
        await t.enterText(find.byType(TextFormField).last, '7.5');
        await t.pumpAndSettle();
        await _tap(t, '가정 성적');
        await _tap(t, '학생부 1과목 · 성적 조정');
        await _tap(t, '1등급');
        await t.enterText(find.byType(TextFormField).first, '1');
        await t.pumpAndSettle();
        await _shot(t, 'synthetic-input-$width');
        await _tap(t, '목표 성적');
        await t.enterText(find.byType(TextFormField).last, '8.5');
        await t.pumpAndSettle();
        await _tap(t, '환산점수 확인');
        await _tap(t, '다시 시도');
        expect(sent.first, sent.last);
        expect(sent.last['unit_id'], 'unit');
        expect(sent.last['values']['g_math'], 2);
        expect(sent.last['values']['test'], 7.5);
        expect(sent.last['values']['courses'][0]['grade'], 2);
        expect(sent.last['scenario']['courses'][0]['grade'], 1);
        expect(sent.last['scenario']['g_math'], 1);
        expect(sent.last['target'], {'test': 8.5});
        expect(jsonEncode(sent.last), isNot(contains('private')));
        expect(find.textContaining('현재 대비 +6점'), findsOneWidget);
        await _tap(t, '공식 입결 · 비교 가능');
        await _tap(t, '과목별 개선 효과');
        await _reveal(t, find.text('공식 입결 · 비교 가능'));
        await _shot(t, 'synthetic-comparison-$width');
        await _tap(t, '공식 입결 · 비교 가능');
        await _tap(t, '공식 입결 · 비교 가능');
        expect(events.events.where((e) => e == 'admission_compare').length, 1);
        final practice = find.text('수학 · 미적분 · 오답과 맞춤 학습');
        expect(practice, findsOneWidget);
        await _reveal(t, practice);
        await _shot(t, 'synthetic-study-$width');
        await _tap(t, '성적 시뮬레이션으로 돌아가기');
        await _tap(t, '가정·목표 초기화 후 현재 성적으로');
        await _tap(t, '환산점수 확인');
        expect(
          sent.last.keys,
          unorderedEquals([
            'university_id',
            'rule_id',
            'year',
            'unit_id',
            'track_ids',
            'values',
          ]),
        );
        expect(sent.last['values'], sent.first['values']);
      },
      skip: admissionsScoreEnabled && !const bool.fromEnvironment('APP96_M9'),
    );
  }

  testWidgets(
    'minimum-only form loads no scores by default and rejects stale criteria',
    (t) async {
      final criterion = <String, dynamic>{
        ..._rule,
        'school': false,
        'mode': 'minimum',
      };
      Json? request;
      await _start(t, 390, (name, args) async {
        request = args['p_request'] as Json;
        if (request!['rule_id'] == null) {
          return {
            'rules': [criterion],
          };
        }
        return {
          ..._answer,
          'rule': {...criterion, 'revision': 'updated'},
        };
      }, _Events());
      await _tap(t, '대학별 반영점수');
      await _tap(t, '수능 최저 확인');
      await _tap(t, '공식 반영 방식과 출처');
      expect(find.textContaining('산출 기준 버전 test-version'), findsOneWidget);
      await _tap(t, '수능 최저 충족 여부');
      expect(request!['values'], {'exam_kind': 'manual'});
      expect(find.byType(AdmissionScoreResult), findsNothing);
      expect(find.textContaining('산출 기준이 달라졌어요'), findsOneWidget);
    },
    skip: !admissionsScoreEnabled,
  );
  if (_cases.isNotEmpty && admissionsScoreEnabled) {
    final cases = rows(
      (jsonDecode(File(_cases).readAsStringSync()) as Json)['cases'],
    );
    for (final (i, item) in cases.indexed) {
      final expected = item['request'] as Json,
          answer = item['response'] as Json;
      final rule = answer['rule'] as Json, actual = answer['actual'] as Json;
      final values = expected['values'] as Json;
      final courses = rows(values['courses']);
      testWidgets('isolated PostgreSQL replay $i ${rule['id']}', (t) async {
        Json? sent;
        final width = i == 5 ? 360.0 : 390.0;
        await _start(
          t,
          width,
          (name, args) async {
            final request = args['p_request'] as Json;
            if (request['rule_id'] == null) {
              return {
                'rules': [rule],
              };
            }
            sent = request;
            return answer;
          },
          _Events(),
          grades: [
            for (final (j, c) in courses.indexed)
              GradeCourse(
                id: 'fixture-$j',
                revision: 1,
                context: {
                  'entry_year': 2024,
                  'grade': c['year'],
                  'semester': c['term'],
                  'curriculum': c['scale'] == 5 ? '2022' : '2015',
                },
                values: {
                  'subject_group': c['subject'],
                  'subject_name': c['name'],
                  'rank_grade': c['grade'],
                  'credits': c['credits'],
                  'scheme': c['kind'] == 'career'
                      ? 'achievement'
                      : 'rank${c['scale']}',
                  'achievement': c['achievement'],
                },
              ),
          ],
        );
        await _tap(t, '대학별 반영점수');
        await _tap(t, rule['school'] == true ? '학생부교과 환산' : '수능 환산');
        final prefix = 'pg-$i-${rule['id']}';
        int version = 0;
        if (courses.isNotEmpty) {
          await _tap(t, '학기와 반영 과목을 확인했어요');
          await _tap(t, '내신 ${courses.length}과목 불러오기');
          version++;
        }
        if (values['exam_kind'] == 'csat') {
          await _tap(t, '성적 선택');
          await _tap(t, '${rule['year']}학년도 수능 성적표');
          await _tap(t, '성적 선택');
          version++;
        }
        for (final (mode, k) in ['values', 'scenario', 'target'].indexed) {
          final data = expected[k] as Json?;
          if (data == null) continue;
          if (mode != 0) await _tap(t, mode == 1 ? '가정 성적' : '목표 성적');
          if (mode != 0 && data['courses'] != null) {
            final panel = '학생부 ${courses.length}과목 · 성적 조정';
            await _tap(t, panel);
            int idx = 0;
            for (final (j, c) in rows(data['courses']).indexed) {
              if (c['grade'] == null) continue;
              if (c['grade'] != courses[j]['grade']) {
                final button = find.ancestor(
                  of: find.text('${c['grade']}등급').at(idx),
                  matching: find.byType(ChoiceChip),
                );
                t.widget<ChoiceChip>(button).onSelected!(true);
                await t.pump();
              }
              idx++;
            }
            await _tap(t, panel);
          }
          for (final field in rows(rule['fields'])) {
            final key = field['key'];
            if (data[key] == null) continue;
            final control = find.byKey(
              ValueKey<(int, int, dynamic)>((version, mode, key)),
            );
            if (field['options'] != null) {
              final chip = find
                  .descendant(of: control, matching: find.byType(ChoiceChip))
                  .at(data[key] as int);
              t.widget<ChoiceChip>(chip).onSelected!(true);
            } else {
              await t.enterText(
                find.descendant(
                  of: control,
                  matching: find.byType(TextFormField),
                ),
                '${data[key]}',
              );
            }
            await t.pump();
          }
        }
        await _tap(t, '환산점수 확인');
        // The HTTP payload omits null grade attributes and defaults to manual.
        Json normalize(Json input) => {
          for (final entry in input.entries)
            entry.key: entry.value is Json
                ? normalize(entry.value as Json)
                : entry.key == 'courses'
                ? [
                    for (final c in rows(entry.value))
                      {...c}..removeWhere((_, v) => v == null),
                  ]
                : entry.value,
        };
        expect(
          sent,
          normalize({
            ...expected,
            'values': {'exam_kind': 'manual', ...values},
          }),
        );
        final view = t.widget<AdmissionScoreResult>(
          find.byType(AdmissionScoreResult),
        );
        expect(view.result, answer);
        for (final key in ['actual', 'scenario', 'target']) {
          final row = answer[key] as Json?;
          if (row?['score'] != null) {
            expect(find.textContaining('${row!['score']}점'), findsWidgets);
          }
        }
        await _shot(t, '$prefix-summary');
        if (rows(actual['parts']).isNotEmpty) {
          await _tap(t, '현재 성적 · 반영점수');
          for (final p in rows(actual['parts'])) {
            final n=p['value'] as num;
            final value=p['unit']=='등급' && n==n.truncate()?n.toStringAsFixed(1):'$n';
            expect(find.text("${p['label']} · $value${p['unit']??''}"), findsOneWidget);
          }
          await _shot(t, '$prefix-parts');
          await _tap(t, '현재 성적 · 반영점수');
        }
        if (i == 0) {
          await _tap(t, '수능 최저 · 미충족');
          await _tap(t, '지원 자격 · 충족');
          await _tap(t, '수능 최저 · 충족');
          await _reveal(t, find.text('수능 최저 · 미충족').first);
          await _shot(t, '$prefix-checks');
        }
        await _tap(t, '공식 입결 · 비교 불가');
        if (rows(answer['effects']).isNotEmpty) {
          await _tap(t, '과목별 개선 효과');
          for (final row in rows(answer['effects'])) {
            expect(find.textContaining(row['label'] as String), findsWidgets);
          }
        }
        await _reveal(t, find.text('공식 입결 · 비교 불가'));
        if (i == 0 || i == 3 || i == 6) await _shot(t, '$prefix-effects');
      });
    }
  }
}
