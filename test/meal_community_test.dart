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
import 'package:legendstudy_app/features/school/school_providers.dart';
import 'package:legendstudy_app/features/school/domain/school.dart';
import 'package:legendstudy_app/features/school/presentation/home_meal_card.dart';

const user = '00000000-0000-4000-8000-000000000001';
final picture = File('test/fixtures/meal_community/tray.png').readAsBytesSync();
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
    calls.add(a);
    requests.add(d);
    if (fail && ['like', 'create'].contains(a)) throw Exception('offline');
    return switch (a) {
      'policy' => {'max_images': 3, 'max_bytes': 5242880, 'accepted': true},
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
  @override
  Future<Uint8List?> pick(ImageSource source) async => picture;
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
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        mealCommunityApiProvider.overrideWithValue(api),
        mealPhotoPickerProvider.overrideWithValue(PickPhoto()),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AuthStatus(user)),
        ),
        currentProfileProvider.overrideWith(
          (ref) async => const UserProfile(
            id: user,
            displayName: '급식탐험가',
            neisOfficeCode: 'T10',
            neisSchoolCode: '100001',
          ),
        ),
        schoolSelectionProvider.overrideWith(SelectedSchool.new),
      ],
      child: MaterialApp(
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(fontFamily: 'MealReview'),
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
      await precacheImage(MemoryImage(picture), boundary.currentContext!);
    });
    await t.pumpAndSettle();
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
  testWidgets('compose selection and failed submit preserve draft', (t) async {
    final api = FakeMeals()..fail = true;
    await mount(t, const MealComposePage(), api);
    await t.tap(find.text('사진 선택 (0/3)'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '오늘 급식 최고!');
    await capture(t, '04-compose');
    await t.ensureVisible(find.text('등록하기'));
    await t.tap(find.text('등록하기'));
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
  testWidgets('own posts, editing and blocks', (t) async {
    final api = FakeMeals();
    await mount(t, const MealFeedPage(initialScope: 'mine'), api);
    await capture(t, '09-my-posts');
    await mount(t, MealComposePage(post: post(mine: true)), api);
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
  testWidgets('ported unblock invalidation restores mounted feed', (t) async {
    final api = BlockMeals();
    await mount(t, const MealFeedPage(), api);
    expect(find.text('점심이좋아'), findsNothing);
    await t.tap(find.byTooltip('차단 관리'));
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
}
