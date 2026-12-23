import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/meal_community/meal_pages.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';
import 'package:legendstudy_app/features/personal/domain/personal_repositories.dart';
import 'package:legendstudy_app/features/school/domain/school.dart';

import 'package:legendstudy_app/features/meal_community/meal_repository.dart'
    show mealCommunityEnabled;

import 'meal_community_test.dart' as review;

import 'package:legendstudy_app/features/school/presentation/home_meal_card.dart';

class Profiles implements ProfileRepository {
  Profiles({this.nickname, this.school = false});
  String? nickname;
  bool school, fail = false;
  int nameWrites = 0, schoolWrites = 0;
  @override
  Future<UserProfile?> fetchCurrentProfile() async => UserProfile(
    id: review.user,
    displayName: nickname,
    neisOfficeCode: school ? 'T10' : null,
    neisSchoolCode: school ? '100001' : null,
  );
  @override
  Future<void> upsertCurrentProfile({
    String? displayName,
    int? gradeLevel,
    bool clearGrade = false,
    String? academicStatus,
    bool clearAcademicStatus = false,
  }) async {
    if (fail) throw Exception('offline');
    nickname = displayName;
    nameWrites++;
  }

  @override
  Future<void> updateSchoolSelection({
    String? officeCode,
    String? schoolCode,
  }) async {
    if (fail) throw Exception('offline');
    school = true;
    schoolWrites++;
  }

  @override
  Future<void> markOnboardingComplete() async {}
}

class Schools implements SchoolRepository {
  static const school = School(
    officeCode: 'T10',
    schoolCode: '100001',
    name: '검수고등학교',
    schoolType: '고등학교',
    address: '서울',
  );
  @override
  Future<List<School>> search(String query) async => [school];
  @override
  Future<School?> find(String officeCode, String schoolCode) async => school;
  @override
  Future<List<Meal>> meals(School school, String date) async => [];
}

class WelcomeMeals extends review.FakeMeals {
  bool seen = false;
  @override
  Future<dynamic> call(
    String action, [
    Map<String, dynamic> data = const {},
  ]) async {
    if (action == 'notification_settings' &&
        data['claim_school_prompt'] == true) {
      final show = !seen;
      seen = true;
      return {'show_school_prompt': show};
    }
    return super.call(action, data);
  }
}

class Draft extends ConsumerStatefulWidget {
  const Draft({super.key});
  @override
  ConsumerState<Draft> createState() => _DraftState();
}

class _DraftState extends ConsumerState<Draft> {
  final text = TextEditingController(text: '사진과 함께 남길 이야기');
  bool resumed = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authStateProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('게시글 작성')),
      body: Column(
        children: [
          Image.memory(review.picture, height: 160),
          TextField(controller: text),
          FilledButton(
            onPressed: () async {
              if (await mealReady(context, ref) && mounted) {
                setState(() => resumed = true);
              }
            },
            child: const Text('게시하기'),
          ),
          if (resumed) const Text('작성 계속'),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader('MealReview')..addFont(
          File(
            '/System/Library/Fonts/AppleSDGothicNeo.ttc',
          ).readAsBytes().then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final width in [360.0, 390.0]) {
    testWidgets('combined setup resumes draft at $width', (t) async {
      final profiles = Profiles();
      final api = review.FakeMeals();
      await review.mount(
        t,
        const Draft(),
        api,
        width: width,
        profiles: profiles,
        schools: Schools(),
      );
      await t.tap(find.text('게시하기'));
      await t.pumpAndSettle();
      expect(find.text('나만의 닉네임 만들기'), findsOneWidget);
      await review.capture(t, 'profile-${width.toInt()}-combined');
      await t.enterText(find.widgetWithText(TextField, '닉네임 입력'), '급식친구');
      await t.enterText(find.widgetWithText(TextField, '학교 검색'), '검수');
      await t.pump();
      await t.tap(find.text('검색'));
      await t.pumpAndSettle();
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      await review.capture(t, 'profile-${width.toInt()}-keyboard');
      await t.ensureVisible(find.text('설정 완료'));
      await t.tap(find.text('설정 완료'));
      await t.pumpAndSettle();
      expect(find.text('작성 계속'), findsOneWidget);
      expect(find.text('사진과 함께 남길 이야기'), findsOneWidget);
      expect(profiles.nameWrites, 1);
      expect(profiles.schoolWrites, 1);
      expect(api.calls, contains('policy'));
      t.view.resetViewInsets();
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('nickname validation, failed save and retry retain draft', (
    t,
  ) async {
    final profiles = Profiles(school: true)..fail = true;
    await review.mount(
      t,
      const Draft(),
      review.FakeMeals(),
      profiles: profiles,
    );
    await t.tap(find.text('게시하기'));
    await t.pumpAndSettle();
    expect(find.text('학교 검색'), findsNothing);
    await review.capture(t, 'school-nickname-only');
    for (final bad in [
      '씨발',
      'name@example.org',
      '010-1234-5678',
      'https://spam',
    ]) {
      await t.enterText(find.widgetWithText(TextField, '닉네임 입력'), bad);
      await t.pump();
      expect(find.textContaining('닉네임에 개인정보'), findsOneWidget);
    }
    await t.enterText(find.widgetWithText(TextField, '닉네임 입력'), '가' * 21);
    await t.pump();
    expect(find.text('닉네임은 공백을 제외한 1~20자로 입력해 주세요.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '닉네임 입력'), '급식친구');
    await t.tap(find.text('설정 완료'));
    await t.pumpAndSettle();
    expect(find.text('저장하지 못했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('급식친구'), findsOneWidget);
    profiles.fail = false;
    await t.tap(find.text('설정 완료'));
    await t.pumpAndSettle();
    expect(find.text('작성 계속'), findsOneWidget);
    expect(profiles.schoolWrites, 0);
  });
  testWidgets(
    'school only does not ask existing nickname; dismiss retains draft',
    (t) async {
      final profiles = Profiles(nickname: '기존닉네임');
      await review.mount(
        t,
        const Draft(),
        review.FakeMeals(),
        profiles: profiles,
        schools: Schools(),
      );
      await t.tap(find.text('게시하기'));
      await t.pumpAndSettle();
      expect(find.text('닉네임 입력'), findsNothing);
      expect(find.text('우리 학교 찾기'), findsOneWidget);
      await t.tapAt(const Offset(10, 60));
      await t.pumpAndSettle();
      expect(find.text('사진과 함께 남길 이야기'), findsOneWidget);
      expect(profiles.nameWrites, 0);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('browsing and likes do not require nickname or school', (
    t,
  ) async {
    final api = review.FakeMeals();
    await review.mount(t, const MealFeedPage(), api, profiles: Profiles());
    expect(find.text('나만의 닉네임 만들기'), findsNothing);
    expect(find.text('점심이좋아'), findsOneWidget);
    await t.tap(find.byIcon(Icons.favorite_border).first);
    await t.pumpAndSettle();
    expect(api.calls, contains('like'));
    expect(find.text('나만의 닉네임 만들기'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('comment continues immediately after nickname setup', (t) async {
    final api = review.FakeMeals();
    await review.mount(
      t,
      const MealDetailPage(id: 'p1'),
      api,
      profiles: Profiles(school: true),
    );
    await t.enterText(find.byType(TextField), '급식 정말 맛있겠어요');
    await t.tap(find.text('등록'));
    await t.pumpAndSettle();
    expect(api.calls, isNot(contains('comment')));
    await t.enterText(find.widgetWithText(TextField, '닉네임 입력'), '새급식친구');
    await t.tap(find.text('설정 완료'));
    await t.pumpAndSettle();
    final index = api.calls.indexOf('comment');
    expect(index, greaterThanOrEqualTo(0));
    expect(api.requests[index]['body'], '급식 정말 맛있겠어요');
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });
  for (final width in [360.0, 390.0]) {
    testWidgets('school welcome later and contextual setup $width', (t) async {
      final api = WelcomeMeals();
      final profiles = Profiles();
      await review.mount(
        t,
        const MealFeedPage(),
        api,
        width: width,
        profiles: profiles,
        schools: Schools(),
      );
      expect(find.text('우리 학교를 등록해 보세요!'), findsOneWidget);
      await review.capture(t, 'school-${width.toInt()}-welcome');
      await t.tap(find.text('나중에 하기'));
      await t.pumpAndSettle();
      expect(find.text('점심이좋아'), findsOneWidget);
      await t.tap(find.text('우리 학교'));
      await t.pumpAndSettle();
      expect(find.text('우리 학교 급식 사진을 모아보세요.'), findsOneWidget);
      await review.capture(t, 'school-${width.toInt()}-missing');
      await t.tap(find.text('학교 설정하기'));
      await t.pumpAndSettle();
      expect(find.text('닉네임 입력'), findsNothing);
      await t.enterText(find.widgetWithText(TextField, '학교 검색'), '검수');
      await t.pump();
      await t.tap(find.text('검색'));
      await t.pumpAndSettle();
      await review.capture(t, 'school-${width.toInt()}-search');
      await t.tap(find.text('설정 완료'));
      await t.pumpAndSettle();
      expect(profiles.school, isTrue);
      expect(profiles.nickname, isNull);
      expect(find.text('점심이좋아'), findsOneWidget);
      expect(api.requests.where((d) => d['scope'] == 'school'), isNotEmpty);
      await t.pumpWidget(const SizedBox());
      profiles.school = false;
      await review.mount(
        t,
        const MealFeedPage(),
        api,
        width: width,
        profiles: profiles,
        schools: Schools(),
      );
      expect(find.text('우리 학교를 등록해 보세요!'), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('home missing and configured school header $width', (t) async {
      final profiles = Profiles();
      await review.mount(
        t,
        const Scaffold(body: SingleChildScrollView(child: HomeMealCard())),
        review.FakeMeals(),
        width: width,
        profiles: profiles,
        schools: Schools(),
        dynamicSchool: true,
      );
      expect(find.text('학교 설정'), findsOneWidget);
      void checkEntry() {
        expect(find.textContaining('우리 학교 '), findsNothing);
        expect(
          find.text('오늘 급식').evaluate().length +
              find.text('내일 급식').evaluate().length,
          1,
        );
        final entry = find.byKey(const Key('meal-community-entry'));
        expect(
          find.text('급식 자랑'),
          mealCommunityEnabled ? findsOneWidget : findsNothing,
        );
        expect(entry, mealCommunityEnabled ? findsOneWidget : findsNothing);
        if (mealCommunityEnabled) {
          expect(
            find.descendant(of: entry, matching: find.byType(Icon)),
            findsNothing,
          );
          expect(t.widget<TextButton>(entry).onPressed, isNotNull);
          expect(t.getSize(entry).height, greaterThanOrEqualTo(44));
          final title = find.textContaining(RegExp(r'^(오늘|내일) 급식$'));
          final label = find.text('급식 자랑');
          expect(
            find.descendant(of: entry, matching: find.text('·')),
            findsOneWidget,
          );
          expect(t.getCenter(label).dy, closeTo(t.getCenter(title).dy, 1));
          expect(
            t.getTopLeft(label).dx - t.getTopRight(title).dx,
            inInclusiveRange(16, 32),
          );
          expect(t.widget<Text>(label).style?.color, const Color(0xFF176B4A));
        }
      }

      checkEntry();
      expect(find.text('학교를 설정하면 오늘 급식을 볼 수 있어요.'), findsOneWidget);
      await review.capture(t, 'school-${width.toInt()}-home-missing');
      await t.pumpWidget(const SizedBox());
      profiles.school = true;
      await review.mount(
        t,
        const Scaffold(body: SingleChildScrollView(child: HomeMealCard())),
        review.FakeMeals(),
        width: width,
        profiles: profiles,
        schools: Schools(),
        dynamicSchool: true,
      );
      expect(find.text('검수고등학교'), findsOneWidget);
      checkEntry();
      if (mealCommunityEnabled) {
        final school = find.text('검수고등학교');
        final link = find.text('급식 자랑');
        expect(t.getCenter(school).dy, closeTo(t.getCenter(link).dy, 1));
        expect(t.getTopLeft(school).dx, greaterThan(t.getTopRight(link).dx));
      }
      expect(find.byKey(const Key('meal-expand')), findsOneWidget);
      await review.capture(t, 'school-${width.toInt()}-home-set');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'welcome primary action updates the mounted home after saving school',
    (t) async {
      final profiles = Profiles();
      final api = WelcomeMeals();
      await review.mount(
        t,
        Scaffold(
          body: Column(
            children: [
              const HomeMealCard(),
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const MealFeedPage(),
                    ),
                  ),
                  child: const Text('게시판 열기'),
                ),
              ),
            ],
          ),
        ),
        api,
        profiles: profiles,
        schools: Schools(),
        dynamicSchool: true,
      );
      await t.tap(find.text('게시판 열기'));
      await t.pumpAndSettle();
      await t.tap(find.text('학교 설정하기'));
      await t.pumpAndSettle();
      expect(find.text('닉네임 입력'), findsNothing);
      await t.enterText(find.widgetWithText(TextField, '학교 검색'), '검수');
      await t.pump();
      await t.tap(find.text('검색'));
      await t.pumpAndSettle();
      await t.tap(find.text('설정 완료'));
      await t.pumpAndSettle();
      expect(find.text('점심이좋아'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('검수고등학교'), findsOneWidget);
      expect(find.text('학교 설정'), findsNothing);
      expect(profiles.nameWrites, 0);
      await t.pumpWidget(const SizedBox());
    },
  );
}
