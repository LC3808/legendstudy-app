import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:legendstudy_app/core/config/app_config.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/home/day_event_providers.dart';
import 'package:legendstudy_app/features/home/day_target_providers.dart';
import 'package:legendstudy_app/features/home/domain/day_event_repository.dart';
import 'package:legendstudy_app/features/home/presentation/day_target_card.dart';
import 'package:legendstudy_app/features/personal/personal_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';
import 'package:legendstudy_app/features/school/data/neis_school_repository.dart';
import 'package:legendstudy_app/features/school/domain/school.dart';
import 'package:legendstudy_app/features/school/domain/school_schedule.dart';
import 'package:legendstudy_app/features/school/school_providers.dart';
import 'package:legendstudy_app/features/school/school_schedule_providers.dart';

import 'package:legendstudy_app/features/home/calendar_preferences.dart';
import 'package:legendstudy_app/features/home/official_calendar_events.dart';
import 'package:legendstudy_app/features/school/presentation/school_schedule_section.dart';

import 'admission_day_event_test.dart' show AdmissionFixture;
import 'day_event_test.dart' show FakeDayEventRepository;
import 'meal_profile_sheet_test.dart' as profile;
import 'meal_community_test.dart' as review;

final live =
    (jsonDecode(
          File('test/fixtures/school_schedule/neis_garak_202612.json')
              .readAsStringSync(),
        ) as Map)['rows']
        as List;
const garak = School(
  officeCode: 'B10',
  schoolCode: '7010057',
  name: '가락고등학교',
  schoolType: '고등학교',
  address: '서울 송파구',
);
final now = DateTime.utc(2026, 12, 12, 3);

class Profiles extends profile.Profiles {
  Profiles({super.school = true, this.grade, this.status});
  String? status;
  int? grade;
  @override
  Future<UserProfile?> fetchCurrentProfile() async => UserProfile(
    id: review.user,
    displayName: '급식친구',
    gradeLevel: grade,
    academicStatus: status,
    neisOfficeCode: school ? garak.officeCode : null,
    neisSchoolCode: school ? garak.schoolCode : null,
  );
}

class Schedules implements SchoolRepository, SchoolScheduleRepository {
  List<dynamic>? overrideRows;
  final calls = <(String, String, String)>[];
  bool fail = false;
  @override
  Future<List<SchoolScheduleEvent>> schedule(
    String office,
    String school,
    String month,
  ) async {
    calls.add((office, school, month));
    if (fail) throw Exception('offline');
    return (overrideRows ?? live)
        .where((r) => (r['AA_YMD'] as String).startsWith(month))
        .map((r) => SchoolScheduleEvent(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<List<School>> search(String query) async => [garak];
  @override
  Future<School?> find(String office, String school) async => garak;
  @override
  Future<List<Meal>> meals(School school, String date) async => [];
}

class MemoryCalendarStore extends CalendarPreferenceStore {
  final values = <String, String>{};
  bool failWrite = false;
  @override
  Future<String?> read(String owner) async => values[owner];
  @override
  Future<void> write(String owner, String value) async {
    if (failWrite) throw StateError('offline');
    values[owner] = value;
  }
}

Future<void> mount(
  WidgetTester t,
  Schedules schools,
  Profiles profiles,
  DayEventRepository days, {
  double width = 390,
  Set<int> years = const {},
  DateTime? clock,
  CalendarPreferenceStore? store,
  String reviewLabel = '공식 공개 일정 · 계정 연결은 검수용',
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        calendarPreferenceStoreProvider.overrideWithValue(
          store ?? MemoryCalendarStore(),
        ),
        calendarExplicitYearsProvider.overrideWith((ref) async => years),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AuthStatus(review.user)),
        ),
        profileRepositoryProvider.overrideWithValue(profiles),
        schoolRepositoryProvider.overrideWithValue(schools),
        dayEventRepositoryProvider.overrideWithValue(days),
        dayTargetClockProvider.overrideWith(
          (ref) => Stream.value(clock ?? now),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light.copyWith(
          dialogTheme: AppTheme.light.dialogTheme.copyWith(
            titleTextStyle: const TextStyle(
              fontFamily: 'MealReview',
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          textTheme: AppTheme.light.textTheme.apply(fontFamily: 'MealReview'),
        ),
        builder: (context, child) => RepaintBoundary(
          key: review.boundary,
          child: Column(
            children: [
              Material(
                color: Color(0xFFEFF6FF),
                child: SafeArea(
                  bottom: false,
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(reviewLabel, textAlign: TextAlign.center),
                  ),
                ),
              ),
              Expanded(child: child!),
            ],
          ),
        ),
        home: const Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: DayTargetCard(),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader('MealReview')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  test(
    'Monday first calendar covers leap years and correct December alignment',
    () {
      final december = calendarMonthCells(DateTime.utc(2026, 12));
      expect(december.length, 35);
      expect(december.first, isNull);
      expect(december[1], DateTime.utc(2026, 12, 1));
      expect(december[13], DateTime.utc(2026, 12, 13));
      expect(
        calendarMonthCells(DateTime.utc(2028, 2)).whereType<DateTime>().length,
        29,
      );
    },
  );
  test(
    'official exams use explicit year and student category without guessing',
    () {
      UserProfile person(String? status, int? grade) => UserProfile(
        id: review.user,
        academicStatus: status,
        gradeLevel: grade,
      );
      expect(selectOfficialExams(person(null, null), {}, now), isEmpty);
      expect(
        selectOfficialExams(
          person('student', 1),
          {},
          now,
        ).where((e) => e.kind == 'csat'),
        isEmpty,
      );
      expect(selectOfficialExams(person('student', 1), {}, now).length, 4);
      expect(selectOfficialExams(person('student', 2), {}, now).length, 4);
      expect(selectOfficialExams(person('student', 3), {}, now).length, 6);
      expect(selectOfficialExams(person('retaker', null), {}, now).length, 2);
      expect(
        selectOfficialExams(person('student', 2), {
          2027,
          2028,
        }, now).where((e) => e.automatic),
        isEmpty,
      );
      expect(
        selectOfficialExams(person('student', 2), {
          2028,
        }, now).singleWhere((e) => e.automatic).date,
        DateTime.utc(2027, 11, 18),
      );
      expect(
        selectOfficialExams(person('student', 2), {}, DateTime.utc(2027, 1, 1)),
        isEmpty,
      );
    },
  );
  test(
    'display choices serialize and never leak across an account switch',
    () async {
      final auth = StreamController<AuthStatus>();
      final store = MemoryCalendarStore();
      final c = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => auth.stream),
          calendarPreferenceStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(c.dispose);
      addTearDown(auth.close);
      c.listen(calendarPreferencesProvider, (_, _) {});
      auth.add(const AuthStatus('a'));
      await Future<void>.delayed(Duration.zero);
      await c.read(calendarPreferencesProvider.future);
      await Future.wait([
        c.read(calendarPreferencesProvider.notifier).hide('one', true),
        c.read(calendarPreferencesProvider.notifier).pinExam('two', true),
      ]);
      expect(c.read(calendarPreferencesProvider).value!.hidden, {'one'});
      expect(c.read(calendarPreferencesProvider).value!.examPins, {'two'});
      auth.add(const AuthStatus('b'));
      await Future<void>.delayed(Duration.zero);
      expect(
        (await c.read(calendarPreferencesProvider.future)).hidden,
        isEmpty,
      );
      expect(store.values.containsKey('b'), isFalse);
      auth.add(const AuthStatus('a'));
      await Future<void>.delayed(Duration.zero);
      expect((await c.read(calendarPreferencesProvider.future)).hidden, {
        'one',
      });
    },
  );
  test(
    'live NEIS month preserves all 19 source rows and explicit grade flags',
    () {
      final rows = live
          .map((r) => SchoolScheduleEvent(Map<String, dynamic>.from(r as Map)))
          .toList();
      expect(rows.length, 19);
      final exam = rows.firstWhere((e) => e.name == '기말고사(1,2)');
      expect(exam.date, DateTime.utc(2026, 12, 11));
      expect(exam.appliesTo(1), isTrue);
      expect(exam.appliesTo(3), isFalse);
      expect(exam.appliesTo(null), isTrue);
      expect(
        rows.firstWhere((e) => e.date == DateTime.utc(2026, 12, 12)).closure,
        '휴업일',
      );
      expect(rows.first.raw, live.first);
      expect(
        () => SchoolScheduleEvent({
          ...Map<String, dynamic>.from(live.first as Map),
          'AA_YMD': '20260230',
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'NEIS shared transport passes school month and rejects foreign source',
    () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters, {
          'action': 'schedule',
          'office': 'B10',
          'school': '7010057',
          'month': '202612',
        });
        return http.Response(
          jsonEncode({'rows': live}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      const config = AppConfig(
        supabaseUrl: 'https://stlhijzpjfgwwdgunlsd.supabase.co',
        supabasePublishableKey: 'sb_publishable_test',
      );
      final repository = NeisSchoolRepository(client, config);
      expect(
        (await repository.schedule('B10', '7010057', '202612')).length,
        19,
      );
    },
  );
  test('same school month shares in-flight/cache and another school uses another key', () async {
    final schools = Schedules();
    final c = ProviderContainer(
      overrides: [schoolRepositoryProvider.overrideWithValue(schools)],
    );
    addTearDown(c.dispose);
    const a = ('B10', '7010057', '202612');
    await Future.wait([
      c.read(schoolScheduleProvider(a).future),
      c.read(schoolScheduleProvider(a).future),
    ]);
    await c.read(schoolScheduleProvider(a).future);
    expect(schools.calls.length, 1);
    await c.read(schoolScheduleProvider(('J10', 'other', '202612')).future);
    expect(schools.calls.length, 2);
  });
  for (final width in [360.0, 390.0]) {
    testWidgets(
      'no personal D-Day still expands, months and school setup $width',
      (t) async {
        final profiles = Profiles(school: false);
        final schools = Schedules();
        final days = FakeDayEventRepository(() => review.user);
        await mount(t, schools, profiles, days, width: width);
        await t.tap(find.byKey(const Key('day-school-expand')));
        await t.pumpAndSettle();
        expect(find.text('우리 학교 학사일정을 확인해 보세요.'), findsOneWidget);
        await review.capture(t, 'schedule-${width.toInt()}-no-school');
        await t.tap(find.text('학교 설정하기'));
        await t.pumpAndSettle();
        await t.enterText(find.widgetWithText(TextField, '학교 검색'), '가락');
        await t.pump();
        await t.tap(find.text('검색'));
        await t.pumpAndSettle();
        await t.tap(find.text('설정 완료'));
        await t.pumpAndSettle();
        expect(find.text('가락고등학교'), findsOneWidget);
        expect(find.text('2026년 12월'), findsOneWidget);
        expect(await days.fetchEvents(), isEmpty);
        await review.capture(t, 'schedule-${width.toInt()}-no-dday-expanded');
        await t.ensureVisible(find.byTooltip('다음 월'));
        await t.tap(find.byTooltip('다음 월'));
        await t.pumpAndSettle();
        expect(find.text('2027년 1월'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('calendar-day-2027-01-04')));
        await t.pumpAndSettle();
        expect(find.text('등록된 일정이 없어요.'), findsOneWidget);
        await review.capture(t, 'schedule-${width.toInt()}-next-month');
        await t.tap(find.byTooltip('이전 월'));
        await t.pumpAndSettle();
        expect(schools.calls.where((e) => e.$3 == '202612').length, 1);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets(
    'school event detail pins without replacing or duplicating primary',
    (t) async {
      final days = FakeDayEventRepository(() => review.user);
      await days.addEvent(DateTime.utc(2027, 11, 18), '나의 목표', primary: true);
      await mount(t, Schedules(), Profiles(grade: 1), days);
      await review.capture(t, 'schedule-dday-collapsed');
      await t.tap(find.byKey(const Key('day-school-expand')));
      await t.pumpAndSettle();
      await review.capture(t, 'schedule-dday-expanded');
      expect(find.text('기말고사(1,2)'), findsNothing);
      await t.tap(find.byKey(const ValueKey('calendar-day-2026-12-14')));
      await t.pumpAndSettle();
      expect(find.text('기말고사(1,2)'), findsOneWidget);
      await review.capture(t, 'calendar-selected-day');
      await t.ensureVisible(find.text('기말고사(1,2)'));
      await t.tap(find.text('기말고사(1,2)'));
      await t.pumpAndSettle();
      expect(find.text('2026.12.14.(월)'), findsOneWidget);
      await review.capture(t, 'schedule-event-detail');
      await t.tap(find.widgetWithText(FilledButton, '고정'));
      await t.pumpAndSettle();
      expect(find.byType(TextFormField), findsNothing);
      final saved = await days.fetchEvents();
      expect(saved.length, 1);
      expect(saved.single.isPrimary, isTrue);
      expect(saved.single.label, '나의 목표');
      expect(find.text('고정됨'), findsOneWidget);
      await t.ensureVisible(find.text('나의 주요 일정'));
      await review.capture(t, 'calendar-school-pinned');
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('calendar icon, title and arrow share the same toggle', (
    t,
  ) async {
    await mount(
      t,
      Schedules(),
      Profiles(),
      FakeDayEventRepository(() => review.user),
      width: 360,
    );
    final calendar = find.byKey(const ValueKey('calendar-dot-2026-12-14'));
    final icon = find.byIcon(Icons.event_outlined);
    final title = find.text('D-Day · 학교 일정');
    final arrow = find.byKey(const Key('day-school-expand'));
    for (final target in [icon, title, arrow]) {
      expect(calendar, findsNothing);
      await t.tap(target);
      await t.pumpAndSettle();
      expect(calendar, findsOneWidget);
      await t.tap(target);
      await t.pumpAndSettle();
    }
    await t.tap(find.widgetWithText(TextButton, '일정 추가'));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    expect(calendar, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('API failure differs from empty and retry works', (t) async {
    final schools = Schedules()..fail = true;
    await mount(
      t,
      schools,
      Profiles(),
      FakeDayEventRepository(() => review.user),
    );
    await t.tap(find.byKey(const Key('day-school-expand')));
    await t.pumpAndSettle();
    expect(find.text('학교 일정을 불러오지 못했어요. 다시 시도'), findsOneWidget);
    expect(find.text('이번 달에 등록된 학사일정이 없어요.'), findsNothing);
    await review.capture(t, 'schedule-api-error');
    schools.fail = false;
    await t.tap(find.text('학교 일정을 불러오지 못했어요. 다시 시도'));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-dot-2026-12-14')),
      findsOneWidget,
    );
    expect(find.text('기말고사(1,2)'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('school one-tap pin unpin and dot above date', (t) async {
    final days = FakeDayEventRepository(() => review.user);
    await days.addEvent(DateTime.utc(2026, 11, 19), '수능', primary: true);
    await mount(t, Schedules(), Profiles(), days, width: 360);
    await t.tap(find.byKey(const Key('day-school-expand')));
    await t.pumpAndSettle();
    final day = find.byKey(const ValueKey('calendar-day-2026-12-14'));
    final dot = find.byKey(const ValueKey('calendar-dot-2026-12-14'));
    final number = find.descendant(of: day, matching: find.text('14'));
    expect(t.getBottomLeft(dot).dy, lessThan(t.getTopLeft(number).dy));
    await t.tap(day);
    await t.pumpAndSettle();
    await t.tap(find.text('고정'));
    await t.pumpAndSettle();
    expect((await days.fetchEvents()).single.isPrimary, isTrue);
    expect(find.text('고정됨'), findsOneWidget);
    await review.capture(t, 'calendar-360-one-tap-pinned');
    final expand = find.byKey(const Key('day-school-expand'));
    await t.ensureVisible(expand);
    await t.tap(expand);
    await t.pumpAndSettle();
    final pinned = find.textContaining('기말고사(1,2) ·');
    expect(pinned, findsOneWidget);
    final spans = (t.widget<Text>(pinned).textSpan! as TextSpan).children!;
    expect(
      spans.first.style!.fontSize,
      greaterThan(AppTokens.cardTitle.fontSize!),
    );
    expect(spans.first.style!.color, AppTokens.primary);
    expect(spans.last.style!.color, AppTokens.textSecondary);
    await review.capture(t, 'calendar-personal-compact');
    expect(find.text('D-2'), findsOneWidget);
    expect(find.text('지난 일정'), findsNothing);
    await t.tap(expand);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byTooltip('일정 표시').first);
    await t.tap(find.byTooltip('일정 표시').first);
    await t.pumpAndSettle();
    await t.tap(find.text('고정 해제'));
    await t.pumpAndSettle();
    expect((await days.fetchEvents()).single.isPrimary, isTrue);
    expect(
      find.byKey(const ValueKey('calendar-dot-2026-12-14')),
      findsOneWidget,
    );
    await t.ensureVisible(expand);
    await t.tap(expand);
    await t.pumpAndSettle();
    expect(find.textContaining('기말고사(1,2) ·'), findsNothing);
    expect(find.text('지난 일정'), findsOneWidget);
  });
  testWidgets('CSAT automatic, mock dots only then pin, hide and restore', (
    t,
  ) async {
    await mount(
      t,
      Schedules(),
      Profiles(school: false, grade: 3, status: 'student'),
      FakeDayEventRepository(() => review.user),
      years: {2027},
      clock: DateTime.utc(2026, 6, 1),
    );
    await t.tap(find.byKey(const Key('day-school-expand')));
    await t.pumpAndSettle();
    expect(find.text('2027학년도 수능'), findsOneWidget);
    expect(find.text('6월 모의평가'), findsNothing);
    expect(
      find.byKey(const ValueKey('calendar-dot-2026-06-04')),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('calendar-day-2026-06-04')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('고정'));
    await t.tap(find.text('고정'));
    await t.pumpAndSettle();
    expect(find.text('6월 모의평가'), findsNWidgets(2));
    await t.ensureVisible(find.text('나의 주요 일정'));
    await review.capture(t, 'calendar-exams-pinned');
    await t.ensureVisible(find.byTooltip('일정 표시').last);
    await t.tap(find.byTooltip('일정 표시').last);
    await t.pumpAndSettle();
    await t.tap(find.text('숨김'));
    await t.pumpAndSettle();
    expect(find.text('2027학년도 수능'), findsNothing);
    await t.ensureVisible(find.text('숨긴 일정 표시'));
    await t.tap(find.text('숨긴 일정 표시'));
    await t.pumpAndSettle();
    expect(find.text('2027학년도 수능'), findsOneWidget);
  });
  for (final association in ['interest', 'both']) {
    testWidgets(
      'verified college $association automatic and server hide restore',
      (t) async {
        final records =
            (jsonDecode(
                  File(
                    'supabase/candidates/internal_admissions_calendar_20261212/reviewed-events.json',
                  ).readAsStringSync(),
                ) as Map)['records']
                as List;
        final record = records.first as Map;
        final repo = AdmissionFixture()..manual = [];
        repo.official = {
          ...repo.official,
          'title': record['title'],
          'university_name': '연세대학교',
          'event_type': record['event_type'],
          'event_date': record['event_date'],
          'source_url': (record['source'] as Map)['url'],
          'association_kind': association,
          'academic_year': 2027,
          'campus': record['campus'],
          'admission_names': record['admission_names'],
          'division_names': record['division_names'],
        };
        await mount(t, Schedules(), Profiles(), repo, width: 360);
        await t.tap(find.byKey(const Key('day-school-expand')));
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('calendar-dot-2026-12-18')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            association == 'interest' ? '관심 대학 일정' : '관심·지원 대학 일정',
          ),
          findsOneWidget,
        );
        await review.capture(t, 'calendar-college-$association');
        await t.ensureVisible(find.byTooltip('일정 표시'));
        await t.tap(find.byTooltip('일정 표시'));
        await t.pumpAndSettle();
        await t.tap(find.text('숨김'));
        await t.pumpAndSettle();
        expect(repo.official['status'], 'DISMISSED');
        await t.ensureVisible(find.text('숨긴 일정 표시'));
        await t.tap(find.text('숨긴 일정 표시'));
        await t.pumpAndSettle();
        expect(repo.official['status'], 'ACTIVE');
        expect(repo.actions, 2);
      },
    );
  }
  testWidgets('long school title pins once without editor or personal copy', (
    t,
  ) async {
    final schools = Schedules()
      ..overrideRows = [
        {
          ...Map<String, dynamic>.from(live.first as Map),
          'AA_YMD': '20261214',
          'EVENT_NM': '긴 학교 행사 이름도 편집하지 않고 한 번에 고정해요',
        },
      ];
    final days = FakeDayEventRepository(() => review.user);
    await days.addEvent(DateTime.utc(2027, 11, 18), '나의 목표', primary: true);
    await mount(
      t,
      schools,
      Profiles(),
      days,
      width: 360,
      reviewLabel: '합성 일정·계정 검수 화면',
    );
    await t.tap(find.byKey(const Key('day-school-expand')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('calendar-day-2026-12-14')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('고정'));
    await t.tap(find.text('고정'));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    expect((await days.fetchEvents()).length, 1);
    expect((await days.fetchEvents()).single.isPrimary, isTrue);
    final c = ProviderScope.containerOf(t.element(find.byType(DayTargetCard)));
    expect(c.read(calendarPreferencesProvider).value!.schoolPins.length, 1);
    await t.ensureVisible(find.text('나의 주요 일정'));
    await review.capture(t, 'calendar-final-long-pin');
    await t.ensureVisible(find.byTooltip('일정 표시').first);
    await t.tap(find.byTooltip('일정 표시').first);
    await t.pumpAndSettle();
    await t.tap(find.text('고정 해제'));
    await t.pumpAndSettle();
    expect((await days.fetchEvents()).length, 1);
    expect(c.read(calendarPreferencesProvider).value!.schoolPins, isEmpty);
    expect(
      find.byKey(const ValueKey('calendar-dot-2026-12-14')),
      findsOneWidget,
    );
  });
  testWidgets(
    'major agenda is chronological and shows only four until expanded',
    (t) async {
      final days = FakeDayEventRepository(() => review.user);
      for (final date in [19, 18, 17, 16, 15, 14]) {
        await days.addEvent(DateTime.utc(2026, 12, date), '일정 $date');
      }
      await mount(
        t,
        Schedules(),
        Profiles(),
        days,
        width: 360,
        reviewLabel: '합성 일정·계정 검수 화면',
      );
      await t.tap(find.byKey(const Key('day-school-expand')));
      await t.pumpAndSettle();
      expect(find.text('일정 14'), findsOneWidget);
      expect(find.text('일정 18'), findsNothing);
      expect(
        t.getTopLeft(find.text('일정 14')).dy,
        lessThan(t.getTopLeft(find.text('일정 15')).dy),
      );
      await t.ensureVisible(find.text('일정 2개 더보기'));
      await review.capture(t, 'calendar-final-many-collapsed');
      await t.tap(find.text('일정 2개 더보기'));
      await t.pumpAndSettle();
      expect(find.text('일정 19'), findsOneWidget);
      await t.ensureVisible(find.text('접기'));
      await t.tap(find.text('접기'));
      await t.pumpAndSettle();
      expect(find.text('일정 19'), findsNothing);
    },
  );
  testWidgets(
    'pin failure preserves calendar and retries without a personal copy',
    (t) async {
      final store = MemoryCalendarStore();
      final days = FakeDayEventRepository(() => review.user);
      await mount(t, Schedules(), Profiles(), days, store: store);
      await t.tap(find.byKey(const Key('day-school-expand')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('calendar-day-2026-12-14')));
      await t.pumpAndSettle();
      store.failWrite = true;
      await t.tap(find.text('고정'));
      await t.pumpAndSettle();
      expect(find.text('저장하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
      expect(find.text('고정됨'), findsNothing);
      expect(await days.fetchEvents(), isEmpty);
      store.failWrite = false;
      await t.tap(find.text('고정'));
      await t.pumpAndSettle();
      expect(find.text('고정됨'), findsOneWidget);
      expect(await days.fetchEvents(), isEmpty);
      final c = ProviderScope.containerOf(
        t.element(find.byType(DayTargetCard)),
      );
      expect(c.read(calendarPreferencesProvider).value!.schoolPins.length, 1);
    },
  );
}
