import 'package:legendstudy_app/features/analytics/admin_analytics_providers.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/meal_community/meal_repository.dart';
import 'package:legendstudy_app/features/meal_community/meal_pages.dart';
import 'package:legendstudy_app/features/meal_community/meal_notification_settings.dart';
import 'package:legendstudy_app/features/personal/personal_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';
import 'package:legendstudy_app/features/personal/domain/personal_repositories.dart';
import 'package:legendstudy_app/features/school/school_providers.dart';
import 'package:legendstudy_app/features/school/domain/school.dart';
import 'package:legendstudy_app/features/school/presentation/home_meal_card.dart';

const user = '00000000-0000-4000-8000-000000000001';
final picture = File('test/fixtures/meal_community/lunch-cutlet-synthetic.png')
    .readAsBytesSync();
MealJson post({bool mine = false}) => {
  'id': 'p1',
  'author_id': mine ? user : 'other',
  'nickname': mine ? '급식탐험가' : '점심이좋아',
  'school_name': '검수고등학교',
  'body': '오늘은 달걀말이가 제일 맛있었어요!',
  'created_at': '2026-12-12T03:20:00Z',
  'state': 'published',
  'mine': mine,
  'images': [
    {'id': 'i1'},
  ],
  'liked': false,
  'likes': 12,
  'comments': 1,
};

class FakeMeals implements MealCommunityApi {
  bool accepted = true;
  bool fail = false;
  final calls = <String>[];
  final requests = <MealJson>[];
  final settings = <String, dynamic>{
    'enabled': true,
    'comments': true,
    'likes': true,
    'school': false,
  };
  @override
  Future<dynamic> call(String a, [MealJson d = const {}]) async {
    if (a == 'notification_settings') {
      if (fail && d.isNotEmpty) throw Exception('offline');
      settings.addAll(d);
      return {...settings};
    }
    if (a == 'accept') accepted = true;
    calls.add(a);
    requests.add(d);
    if (fail && ['like', 'create', 'edit'].contains(a)) {
      throw Exception('offline');
    }
    return switch (a) {
      'policy' => {'max_images': 3, 'max_bytes': 5242880, 'accepted': accepted},
      'feed' => [post(mine: d['scope'] == 'mine')],
      'detail' => post(),
      'comments' => [
        {
          'id': 'c1',
          'author_id': user,
          'nickname': '급식탐험가',
          'school_name': '검수고등학교',
          'body': '우리 학교도 오늘 달걀말이 나왔어요.',
          'created_at': '2026-12-12T04:00:00Z',
          'mine': true,
          'is_author': false,
          'liked': false,
          'likes': 2,
        },
      ],
      'admin_queue' => {
        'posts': [
          {...post(), 'state': 'hidden'},
        ],
        'reports': [
          {
            'post_id': 'p1',
            'comment_id': null,
            'author_id': 'other',
            'body': '오늘 점심 사진',
            'reason': 'privacy',
            'created_at': '2026-12-12T04:00:00Z',
          },
        ],
      },
      'blocks' => [
        {'id': 'other', 'nickname': '차단한 사용자'},
      ],
      _ => {},
    };
  }

  @override
  Future<void> prepare() async {}
  @override
  Future<String> upload(String id, Uint8List bytes) async => id;
  @override
  Future<Uint8List> image(
    String id, {
    bool feed = true,
    bool moderation = false,
  }) async => picture;
}

class ReviewMeals extends FakeMeals {
  ReviewMeals({this.empty = false});
  final bool empty;
  List<MealJson> get rows => [
    {
      ...post(),
      'nickname': '급식탐험가',
      'school_name': '한빛고등학교',
      'body': '바삭한 돈가스에 달걀말이까지! 오늘 급식 최고 😋',
      'images': [
        {'id': 'cutlet'},
        {'id': 'chicken'},
      ],
      'likes': 24,
      'comments': 3,
      'created_at': DateTime.now()
          .subtract(const Duration(minutes: 12))
          .toIso8601String(),
    },
    {
      ...post(),
      'id': 'p2',
      'nickname': '점심이좋아',
      'school_name': '푸른고등학교',
      'body': '우리 학교 닭갈비도 자랑해요 🍊',
      'images': [
        {'id': 'chicken'},
      ],
      'likes': 18,
      'created_at': DateTime.now()
          .subtract(const Duration(minutes: 28))
          .toIso8601String(),
    },
    {
      ...post(),
      'id': 'p3',
      'nickname': '한입더',
      'school_name': '새봄고등학교',
      'body': '친구들이랑 맛있게 먹었어요!',
      'images': [
        {'id': 'cutlet'},
      ],
    },
  ];
  @override
  Future<dynamic> call(String a, [MealJson d = const {}]) async {
    final result = await super.call(a, d);
    if (a == 'feed') {
      return empty
          ? []
          : d['scope'] == 'school'
          ? rows.take(1).toList()
          : rows;
    }
    if (a == 'detail') {
      return rows.firstWhere(
        (r) => r['id'] == d['id'],
        orElse: () => rows.first,
      );
    }
    if (a == 'comments') {
      return [
        for (var i = 0; i < 3; i++)
          {
            ...(result as List).first as Map<String, dynamic>,
            'id': 'c$i',
            'nickname': ['점심이좋아', '한입더', '급식탐험가'][i],
            'school_name': ['푸른고등학교', '새봄고등학교', '한빛고등학교'][i],
            'body': [
              '돈가스 진짜 맛있어 보여요! 😋',
              '달걀말이까지… 오늘 메뉴 부러워요',
              '우리 학교도 내일 나왔으면!',
            ][i],
            'created_at': DateTime.now()
                .subtract(Duration(minutes: 5 + i))
                .toIso8601String(),
          },
      ];
    }
    return result;
  }

  @override
  Future<Uint8List> image(
    String id, {
    bool feed = true,
    bool moderation = false,
  }) async => File(
    'test/fixtures/meal_community/lunch-${id == 'chicken' ? 'chicken' : 'cutlet'}-synthetic.png',
  ).readAsBytesSync();
}

class BlockMeals extends FakeMeals {
  bool blocked = true;
  @override
  Future<dynamic> call(String a, [MealJson d = const {}]) async {
    if (a == 'feed') return blocked ? [] : [post()];
    if (a == 'block') {
      blocked = d['value'] == true;
      return {};
    }
    if (a == 'blocks') {
      return blocked
          ? [
              {'id': 'other', 'nickname': '차단한 사용자'},
            ]
          : [];
    }
    return super.call(a, d);
  }
}

class PickPhoto implements MealPhotoPicker {
  int count = 0;
  @override
  Future<Uint8List?> pick(ImageSource source) async => count++ == 0
      ? picture
      : File('test/fixtures/meal_community/lunch-chicken-synthetic.png')
            .readAsBytesSync();
}

class SelectedSchool extends SchoolSelection {
  @override
  Future<School?> build() async => const School(
    officeCode: 'T10',
    schoolCode: '100001',
    name: '검수고등학교',
    schoolType: '고등학교',
    address: '',
  );
}

final boundary = GlobalKey();
Future<void> mount(
  WidgetTester t,
  Widget page,
  FakeMeals api, {
  double scale = 1,
  double width = 390,
  ProfileRepository? profiles,
  SchoolRepository? schools,
  bool dynamicSchool = false,
  bool moderator = false,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        analyticsAdminProvider.overrideWith((ref) async => moderator),
        if (profiles != null)
          profileRepositoryProvider.overrideWithValue(profiles),
        if (schools != null)
          schoolRepositoryProvider.overrideWithValue(schools),
        mealCommunityApiProvider.overrideWithValue(api),
        mealPhotoPickerProvider.overrideWithValue(PickPhoto()),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AuthStatus(user)),
        ),
        currentProfileProvider.overrideWith(
          (ref) async => profiles != null
              ? profiles.fetchCurrentProfile()
              : const UserProfile(
                  id: user,
                  displayName: '급식탐험가',
                  neisOfficeCode: 'T10',
                  neisSchoolCode: '100001',
                ),
        ),
        schoolSelectionProvider.overrideWith(
          dynamicSchool ? SchoolSelection.new : SelectedSchool.new,
        ),
        if (dynamicSchool)
          mealBoundaryRefreshEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(
            fontFamily: 'MealReview',
            fontFamilyFallback: const ['MealEmoji'],
          ),
          appBarTheme: AppTheme.light.appBarTheme.copyWith(
            titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle?.copyWith(
              fontFamily: 'MealReview',
            ),
          ),
          chipTheme: AppTheme.light.chipTheme.copyWith(
            labelStyle: AppTheme.light.chipTheme.labelStyle?.copyWith(
              fontFamily: 'MealReview',
            ),
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: RepaintBoundary(
            key: boundary,
            child: Column(
              children: [
                if (const bool.fromEnvironment('MEAL_RENDER'))
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFEFF6FF),
                    padding: const EdgeInsets.all(4),
                    child: const Text(
                      '검수용 합성 자료 · 실제 게시글 아님',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        inherit: false,
                        fontFamily: 'MealReview',
                        fontSize: 11,
                        color: Color(0xFF17233B),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                Expanded(child: child!),
              ],
            ),
          ),
        ),
        home: page,
      ),
    ),
  );
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

Future<void> capture(WidgetTester t, String name) async {
  if (!const bool.fromEnvironment('MEAL_RENDER')) return;
  final previousShadows = debugDisableShadows;
  debugDisableShadows = false;
  try {
    void repaint(RenderObject object) {
      object.markNeedsPaint();
      object.visitChildren(repaint);
    }

    repaint(boundary.currentContext!.findRenderObject()!);
    await t.runAsync(() async {
      for (final widget in t.widgetList<Image>(
        find.byType(Image, skipOffstage: false),
      )) {
        await precacheImage(widget.image, boundary.currentContext!);
      }
    });
    await t.pumpAndSettle();
    for (final raw in t.widgetList<RawImage>(find.byType(RawImage))) {
      expect(
        raw.image,
        isNotNull,
        reason: '$name must render decoded photographs',
      );
    }
    await t.runAsync(() async {
      final im =
          await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      final b = await im.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/meal-review/screenshots').createSync(recursive: true);
      File('build/meal-review/screenshots/$name.png')
          .writeAsBytesSync(b!.buffer.asUint8List());
      im.dispose();
    });
  } finally {
    debugDisableShadows = previousShadows;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('MealReview')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader('MealEmoji')..addFont(
          File('/System/Library/Fonts/Apple Color Emoji.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  tearDown(() {});
  testWidgets('feed renders, filters and optimistic failure rolls back', (
    t,
  ) async {
    final api = FakeMeals();
    await mount(t, const MealFeedPage(), api);
    await capture(t, '02-feed');
    await t.tap(find.text('우리 학교'));
    await t.pumpAndSettle();
    expect(api.requests.any((r) => r['scope'] == 'school'), true);
    await capture(t, '03-school-feed');
    api.fail = true;
    await t.tap(find.text('12'));
    await t.pumpAndSettle();
    expect(find.text('12'), findsOneWidget);
    expect(find.textContaining('완료하지 못했어요'), findsOneWidget);
  });
  testWidgets('compose keyboard dismisses and button stays reachable', (
    t,
  ) async {
    final api = FakeMeals()..fail = true;
    await mount(t, const MealComposePage(), api);
    await t.tap(find.text('촬영'));
    await t.pumpAndSettle();
    final field = find.byType(TextField);
    await t.enterText(field, '맛있다~');
    expect(t.widget<TextField>(field).keyboardType, TextInputType.multiline);
    expect(t.widget<TextField>(field).textInputAction, TextInputAction.newline);
    expect(find.byTooltip('키보드 내리기'), findsNothing);
    t.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(t.view.resetViewInsets);
    await t.pumpAndSettle();
    await t.testTextInput.receiveAction(TextInputAction.newline);
    await t.pumpAndSettle();
    expect(t.testTextInput.isVisible, isTrue);
    await t.enterText(field, '맛있다~\n스파게티!');
    await t.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, '게시하기');
    expect(t.getBottomLeft(submit).dy, lessThanOrEqualTo(844 - 320));
    await capture(t, 'compose-newline');
    await t.tap(find.byTooltip('키보드 내리기'));
    await t.pumpAndSettle();
    expect(t.testTextInput.isVisible, isFalse);
    await t.tap(field);
    await t.pumpAndSettle();
    expect(t.testTextInput.isVisible, isTrue);
    await t.tapAt(const Offset(6, 160));
    await t.pumpAndSettle();
    expect(t.testTextInput.isVisible, isFalse);
    await t.tap(field);
    await t.pumpAndSettle();
    final post = find.text('게시하기');
    expect(t.getSize(find.widgetWithText(FilledButton, '게시하기')).height, 48);
    await t.pumpAndSettle();
    expect(t.getTopLeft(post).dy, greaterThan(t.getBottomLeft(field).dy));
    expect(t.getBottomLeft(post).dy, lessThan(524));
    await t.tap(post);
    await t.pumpAndSettle();
    expect(api.calls.where((a) => a == 'create').length, 1);
    expect(t.testTextInput.isVisible, isFalse);
    expect(find.text('맛있다~\n스파게티!'), findsOneWidget);
  });
  testWidgets('meal counter explains newlines only near the limit', (t) async {
    await mount(t, const MealComposePage(), FakeMeals());
    final field = find.byType(TextField);
    for (final length in [179, 180, 200, 201]) {
      await t.enterText(field, '한\n${"가" * (length - 2)}');
      await t.pumpAndSettle();
      final n = length.clamp(0, 200);
      expect(
        find.text('${length >= 180 ? "줄바꿈 포함 · " : ""}$n/200'),
        findsOneWidget,
      );
    }
    await t.enterText(field, '가' * 200);
    await t.pumpAndSettle();
    expect(find.text('200/200'), findsOneWidget);
    expect(find.textContaining('줄바꿈 포함'), findsNothing);
  });

  testWidgets('posting closes the keyboard and preserves line breaks', (
    t,
  ) async {
    final api = FakeMeals();
    await mount(
      t,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(builder: (_) => const MealComposePage()),
            ),
            child: const Text('글쓰기'),
          ),
        ),
      ),
      api,
    );
    await t.tap(find.text('글쓰기'));
    await t.pumpAndSettle();
    await t.tap(find.text('촬영'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '오늘 급식\r\n스파게티!');
    t.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(t.view.resetViewInsets);
    await t.pumpAndSettle();
    expect(t.testTextInput.isVisible, isTrue);
    expect(
      t.getBottomLeft(find.widgetWithText(FilledButton, '게시하기')).dy,
      lessThanOrEqualTo(844 - 320),
    );
    await t.tap(find.text('게시하기'));
    await t.pumpAndSettle();
    expect(api.requests[api.calls.indexOf('create')]['body'], '오늘 급식\n스파게티!');
    expect(find.text('글쓰기'), findsOneWidget);
    expect(t.testTextInput.isVisible, isFalse);
  });
  testWidgets('compose selection and failed submit preserve draft', (t) async {
    final api = FakeMeals()..fail = true;
    await mount(t, const MealComposePage(), api);
    await t.tap(find.text('사진 선택 (0/3)'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '오늘 급식 최고!');
    await capture(t, '04-compose');
    await t.ensureVisible(find.text('게시하기'));
    await t.tap(find.text('게시하기'));
    await t.pumpAndSettle();
    expect(find.text('오늘 급식 최고!'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(api.calls.where((a) => a == 'create').length, 1);
  });
  testWidgets('detail comments and report sheet', (t) async {
    final api = FakeMeals();
    await mount(t, const MealDetailPage(id: 'p1'), api);
    await capture(t, '05-detail');
    await t.drag(find.byType(ListView), const Offset(0, -400));
    await t.pumpAndSettle();
    await capture(t, '06-comments');
    await t.tap(find.byKey(const Key('meal-post-menu')));
    await t.pumpAndSettle();
    await capture(t, '14-report-block-menu');
    await t.tap(find.text('신고'));
    await t.pumpAndSettle();
    await capture(t, '07-report');
    await t.tap(find.text('얼굴·개인정보 노출'));
    await t.pumpAndSettle();
    expect(api.calls, contains('report'));
    expect(find.text('신고가 접수됐어요. 관리자가 확인할게요.'), findsOneWidget);
    expect(find.byType(MealDetailPage), findsOneWidget);
  });
  testWidgets('admin post management and restore', (t) async {
    final api = FakeMeals();
    await mount(t, const MealAdminPage(), api);
    await t.enterText(find.byType(TextField).first, '점심');
    await t.enterText(find.byType(TextField).last, '검수');
    await t.tap(find.text('검색'));
    await t.pumpAndSettle();
    expect(api.requests.last['query'], '점심');
    expect(api.requests.last['school'], '검수');
    await t.tap(find.widgetWithText(ChoiceChip, '숨김'));
    await t.pumpAndSettle();
    expect(api.requests.last['state'], 'hidden');
    await capture(t, '08-admin');
    await t.scrollUntilVisible(
      find.text('신고 종결'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await capture(t, '15-admin-reports');
    await t.scrollUntilVisible(
      find.text('숨김 해제'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text('숨김 해제'));
    await t.pumpAndSettle();
    expect(api.calls, contains('moderate'));
    expect(api.requests[api.calls.indexOf('moderate')]['decision'], 'restore');
  });
  testWidgets(
    'edit retry preserves lines and photo at 360dp and enlarged text',
    (t) async {
      final api = FakeMeals()..fail = true;
      await mount(
        t,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<bool>(
                  builder: (_) => MealComposePage(post: post(mine: true)),
                ),
              ),
              child: const Text('수정하기'),
            ),
          ),
        ),
        api,
        width: 360,
        scale: 2,
      );
      Future<void> open() async {
        t.view.resetViewInsets();
        await t.pumpAndSettle();
        await t.tap(find.text('수정하기'));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), '급식\n사진\n편집');
        t.view.viewInsets = const FakeViewPadding(bottom: 340);
        await t.pumpAndSettle();
        await t.testTextInput.receiveAction(TextInputAction.newline);
        await t.pumpAndSettle();
      }

      addTearDown(t.view.resetViewInsets);
      await open();
      final submit = find.widgetWithText(FilledButton, '수정 저장');
      expect(api.calls, isNot(contains('edit')));
      expect(t.getBottomLeft(submit).dy, lessThanOrEqualTo(504));
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isFalse);
      expect(find.text('급식\n사진\n편집'), findsOneWidget);
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(find.byTooltip('사진 관리'), findsOneWidget);
      api.fail = false;
      await t.ensureVisible(submit);
      await t.pumpAndSettle();
      await t.tap(submit);
      await t.pumpAndSettle();
      final edits = [
        for (var i = 0; i < api.calls.length; i++)
          if (api.calls[i] == 'edit') api.requests[i],
      ];
      expect(edits, hasLength(2));
      expect(edits.first, edits.last);
      expect(edits.first['images'], ['i1']);
      expect(edits.first['body'], '급식\n사진\n편집');
      expect(find.text('수정하기'), findsOneWidget);
      await open();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isFalse);
      expect(api.calls.where((a) => a == 'edit'), hasLength(2));
    },
  );
  testWidgets('own posts, editing and blocks', (t) async {
    final api = FakeMeals();
    await mount(t, const MealFeedPage(initialScope: 'mine'), api);
    await capture(t, '09-my-posts');
    await mount(t, MealComposePage(post: post(mine: true)), api);
    expect(
      t.widget<TextField>(find.byType(TextField)).textInputAction,
      TextInputAction.newline,
    );
    await capture(t, '10-edit');
    await t.tap(find.byTooltip('사진 관리').first);
    await t.pumpAndSettle();
    expect(find.text('사진 삭제'), findsOneWidget);
    await t.tapAt(const Offset(10, 150));
    await t.pumpAndSettle();
    await mount(t, const MealBlocksPage(), api);
    await capture(t, '11-blocks');
    await t.tap(find.text('차단 해제'));
    await t.pumpAndSettle();
    expect(api.calls, contains('block'));
  });
  testWidgets('meal entry and small large text layouts', (t) async {
    final api = FakeMeals();
    await mount(
      t,
      Scaffold(
        appBar: AppBar(title: const Text('우리 학교 급식')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: MealSummary(
            meals: const [
              Meal(
                date: '20261212',
                mealType: '중식',
                menuItems: ['찰현미밥', '미역국', '닭갈비', '달걀말이', '배추김치'],
              ),
            ],
            schoolName: '검수고등학교',
            now: DateTime.utc(2026, 12, 12, 3),
          ),
        ),
      ),
      api,
    );
    await t.tap(find.byKey(const Key('meal-expand')));
    await t.pumpAndSettle();
    await capture(t, '01-meal-entry');
    for (final page in [
      const MealFeedPage(),
      const MealComposePage(),
      const MealDetailPage(id: 'p1'),
      const MealAdminPage(),
    ]) {
      await mount(t, page, api, scale: 2, width: 320);
      expect(t.takeException(), isNull);
    }
    await capture(t, '12-small-large-text');
  });
  testWidgets('existing moderation route is offered to operators only', (
    t,
  ) async {
    for (final operator in [false, true]) {
      await mount(t, const MealFeedPage(), FakeMeals(), moderator: operator);
      await t.tap(find.byTooltip('급식 자랑 메뉴'));
      await t.pumpAndSettle();
      expect(find.text('급식 자랑 관리'), operator ? findsOneWidget : findsNothing);
      expect(find.text('운영자에게 문의'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    }
  });
  testWidgets('ported unblock invalidation restores mounted feed', (t) async {
    final api = BlockMeals();
    await mount(t, const MealFeedPage(), api);
    expect(find.text('점심이좋아'), findsNothing);
    await t.tap(find.byTooltip('급식 자랑 메뉴'));
    await t.pumpAndSettle();
    await t.tap(find.text('차단 관리'));
    await t.pumpAndSettle();
    await t.tap(find.text('차단 해제'));
    await t.pumpAndSettle();
    expect(find.text('차단한 사용자가 없어요.'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('점심이좋아'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'reused like controller reconciles server count in actual button',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MealLike(
              userId: user,
              liked: false,
              count: 2,
              change: (_) async => {'liked': true, 'likes': 9},
            ),
          ),
        ),
      );
      await t.tap(find.byType(TextButton));
      await t.pumpAndSettle();
      expect(find.text('9'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    },
  );
  testWidgets('meal preferences opt-in and failed save retain server state', (
    t,
  ) async {
    final api = FakeMeals();
    await mount(t, const MealNotificationSettingsPage(), api);
    await capture(t, '13-notification-settings');
    expect(api.settings['school'], false);
    await t.tap(find.text('우리 학교 새 글'));
    await t.pumpAndSettle();
    expect(api.settings['school'], true);
    api.fail = true;
    await t.tap(find.text('우리 학교 새 글'));
    await t.pumpAndSettle();
    expect(api.settings['school'], true);
    expect(find.textContaining('완료하지 못했어요'), findsOneWidget);
  });
  test('relative time uses stable boundaries and dated fallback', () {
    final now = DateTime.utc(2026, 12, 12, 3);
    expect(
      mealTime(
        now.subtract(const Duration(seconds: 30)).toIso8601String(),
        now: now,
      ),
      '방금 전',
    );
    expect(
      mealTime(
        now.subtract(const Duration(minutes: 59)).toIso8601String(),
        now: now,
      ),
      '59분 전',
    );
    expect(
      mealTime(
        now.subtract(const Duration(hours: 1)).toIso8601String(),
        now: now,
      ),
      '1시간 전',
    );
    expect(
      mealTime(
        now.subtract(const Duration(days: 1)).toIso8601String(),
        now: now,
      ),
      '1일 전',
    );
    expect(mealTime('2026-12-01T00:00:00Z', now: now), '2026.12.1');
    expect(mealTime('invalid', now: now), '');
  });
  testWidgets('multiple photos swipe and liked state stays red', (t) async {
    final p = post()
      ..['images'] = [
        {'id': 'i1'},
        {'id': 'i2'},
        {'id': 'i3'},
      ]
      ..['liked'] = true;
    await mount(
      t,
      Scaffold(body: SingleChildScrollView(child: MealPostCard(p))),
      FakeMeals(),
    );
    expect(find.text('1 / 3'), findsOneWidget);
    await t.drag(find.byType(PageView), const Offset(-350, 0));
    await t.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(t.widget<Icon>(find.byIcon(Icons.favorite)).color, Colors.redAccent);
    await capture(t, '16-photo-swipe-liked');
  });
  testWidgets(
    'comment composer stays above keyboard and reveals count near limit',
    (t) async {
      final api = FakeMeals();
      await mount(t, const MealDetailPage(id: 'p1'), api);
      final input = find.byType(TextField);
      expect(find.text('0/300'), findsNothing);
      expect(
        (t.getCenter(input).dy - t.getCenter(find.text('등록')).dy).abs(),
        lessThan(24),
      );
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(t.view.resetViewInsets);
      await t.enterText(input, '가' * 270);
      await t.pumpAndSettle();
      expect(find.text('270/300'), findsOneWidget);
      expect(t.getBottomRight(input).dy, lessThanOrEqualTo(544));
      await capture(t, '17-comment-keyboard');
      await t.enterText(input, '맛있겠어요');
      await t.tap(find.text('등록'));
      await t.pumpAndSettle();
      expect(api.calls, contains('comment'));
      expect(t.widget<TextField>(input).controller!.text, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'consumer photo UI at 360 and 390 with empty feed zoom and keyboard',
    (t) async {
      for (final width in [360.0, 390.0]) {
        final suffix = width.toInt();
        await mount(
          t,
          Scaffold(
            appBar: AppBar(title: const Text('우리 학교 급식')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: MealSummary(
                key: UniqueKey(),
                meals: const [
                  Meal(
                    date: '20261212',
                    mealType: '중식',
                    menuItems: ['찰현미밥', '미역국', '닭갈비', '달걀말이', '배추김치'],
                  ),
                ],
                schoolName: '한빛고등학교',
                now: DateTime.utc(2026, 12, 12, 3),
              ),
            ),
          ),
          ReviewMeals(),
          width: width,
        );
        await t.tap(find.byKey(const Key('meal-expand')));
        await t.pumpAndSettle();
        await capture(t, 'ui-$suffix-entry');
        await mount(
          t,
          MealFeedPage(key: UniqueKey()),
          ReviewMeals(),
          width: width,
        );
        await capture(t, 'ui-$suffix-national');
        expect(find.text('전국'), findsOneWidget);
        await t.drag(find.byType(PageView).first, const Offset(-320, 0));
        await t.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);
        await capture(t, 'ui-$suffix-swipe');
        await t.tap(find.byType(PageView).first);
        await t.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsWidgets);
        await capture(t, 'ui-$suffix-zoom');
        await t.pageBack();
        await t.pumpAndSettle();
        await t.tap(find.text('우리 학교'));
        await t.pumpAndSettle();
        await capture(t, 'ui-$suffix-school');
        await mount(
          t,
          MealComposePage(key: UniqueKey()),
          ReviewMeals(),
          width: width,
        );
        await t.tap(find.text('사진 선택 (0/3)'));
        await t.pumpAndSettle();
        await t.tap(find.text('사진 선택 (1/3)'));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), '오늘 급식 최고! 😋');
        await capture(t, 'ui-$suffix-compose');
        await mount(
          t,
          MealDetailPage(key: UniqueKey(), id: 'p1'),
          ReviewMeals(),
          width: width,
        );
        await capture(t, 'ui-$suffix-detail');
        await t.drag(find.byType(ListView), const Offset(0, -480));
        await t.pumpAndSettle();
        await capture(t, 'ui-$suffix-comments');
        t.view.viewInsets = const FakeViewPadding(bottom: 300);
        await t.enterText(find.byType(TextField), '나도 먹고 싶다!');
        await t.pumpAndSettle();
        expect(
          t.getBottomRight(find.byType(TextField)).dy,
          lessThanOrEqualTo(544),
        );
        await capture(t, 'ui-$suffix-keyboard');
        t.view.resetViewInsets();
        await mount(
          t,
          MealFeedPage(key: UniqueKey()),
          ReviewMeals(empty: true),
          width: width,
        );
        await capture(t, 'ui-$suffix-empty');
        expect(find.text('첫 사진 올리기'), findsOneWidget);
        expect(t.takeException(), isNull);
      }
    },
  );
  testWidgets(
    'return from detail keeps feed scroll position and refreshes only the post',
    (t) async {
      final api = ReviewMeals();
      await mount(t, const MealFeedPage(), api, width: 360);
      await t.drag(find.byType(ListView), const Offset(0, -420));
      await t.pumpAndSettle();
      final before = t
          .widget<ListView>(find.byType(ListView))
          .controller!
          .offset;
      final feedsBefore = api.calls.where((a) => a == 'feed').length;
      await t.ensureVisible(find.text('점심이좋아').first);
      final expectedOffset = t
          .widget<ListView>(find.byType(ListView))
          .controller!
          .offset;
      await t.tap(find.text('점심이좋아').first);
      await t.pumpAndSettle();
      expect(find.byType(MealDetailPage), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(before, greaterThan(0));
      expect(
        t.widget<ListView>(find.byType(ListView)).controller!.offset,
        closeTo(expectedOffset, 1),
      );
      expect(api.calls.where((a) => a == 'feed').length, feedsBefore);
    },
  );
  testWidgets('first meal draft opens directly and accepts only on publish', (
    t,
  ) async {
    final api = FakeMeals()..accepted = false;
    await mount(t, const MealFeedPage(), api, width: 360);
    await t.tap(find.text('급식 자랑하기'));
    await t.pumpAndSettle();
    expect(find.byType(MealComposePage), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(api.calls, isNot(contains('accept')));
    await t.tap(find.text('사진 선택 (0/3)'));
    await t.pumpAndSettle();
    await capture(t, 'inline-post');
    await t.tap(find.text('동의하고 게시하기'));
    await t.pumpAndSettle();
    expect(api.calls, containsAllInOrder(['accept', 'create']));
    expect(api.calls.where((a) => a == 'accept'), hasLength(1));
  });
  testWidgets('first comment keeps draft until explicit inline acceptance', (
    t,
  ) async {
    final api = FakeMeals()..accepted = false;
    await mount(t, const MealDetailPage(id: 'p1'), api, width: 360);
    final field = find.byType(TextField).last;
    await t.tap(field);
    await t.enterText(field, '점심');
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(t.widget<TextField>(field).controller!.text, '점심');
    expect(api.calls, isNot(contains('accept')));
    expect(api.calls, isNot(contains('comment')));
    await capture(t, 'inline-comment');
    await t.tap(find.text('동의 후 등록'));
    await t.pumpAndSettle();
    expect(api.calls, containsAllInOrder(['accept', 'comment']));
  });
  testWidgets(
    'successful photo publication returns to refreshed feed without confirmation',
    (t) async {
      final api = FakeMeals();
      await mount(t, const MealFeedPage(), api);
      final initialFeedRequests = api.calls.where((a) => a == 'feed').length;
      await t.tap(find.text('급식 자랑하기'));
      await t.pumpAndSettle();
      expect(find.byType(MealComposePage), findsOneWidget);
      await t.tap(find.text('사진 선택 (0/3)'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '맛있는 점심');
      await t.tap(find.text('게시하기'));
      await t.pumpAndSettle();
      expect(find.byType(MealFeedPage), findsOneWidget);
      expect(find.byType(MealComposePage), findsNothing);
      expect(api.calls.where((a) => a == 'create').length, 1);
      expect(
        api.calls.where((a) => a == 'feed').length,
        initialFeedRequests + 1,
      );
    },
  );
}
