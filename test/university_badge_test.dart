import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/badges/badge_catalog.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/badges/badge_theme.dart';
import 'package:legendstudy_app/features/badges/badge_view.dart';
import 'package:legendstudy_app/features/badges/semantic_geometry.dart';
import 'package:legendstudy_app/features/badges/university_badge_data.dart';
import 'package:legendstudy_app/features/badges/university_badge_view.dart';
import 'package:legendstudy_app/features/essay/university_catalog.dart';

import 'badge_native_test.dart' as fixtures;

import 'package:legendstudy_app/features/badges/university_badge_page.dart';
import 'package:legendstudy_app/features/essay/math_gateway.dart';

String uuid(String key) =>
    essayUniversityCatalog.singleWhere(
          (r) => r['sourceUniversityId'] == key,
        )['universityId']
        as String;
Map<String, dynamic> uni(String key, {bool earned = false}) => {
  'university_id': uuid(key),
  'state': earned ? 'earned' : 'locked',
  'award_id': earned ? 'award-$key' : null,
  'achieved_at': earned ? '2026-11-30T15:30:00Z' : null,
  'completed_count': earned ? 1 : 0,
};
Map<String, dynamic> payload() => {
  'version': 'badge-v1',
  'enabled': true,
  'policy_status': 'APPROVED',
  'items': [for (final b in badgeReviewCatalog) fixtures.normalRow(b)],
  'pending_celebrations': [
    {
      'id': 'mixed-1',
      'badge_keys': ['total_100', 'university:${uuid('korea')}'],
      'source': 'live',
    },
  ],
  'university_collection': {
    'version': 'university-badge-v1',
    'enabled': true,
    'policy_status': 'APPROVED',
    'items': [
      for (final id in [
        'korea',
        'konkuk',
        'kyunghee',
        'dongguk',
        'skku',
        'cau',
        'hanyang',
      ])
        uni(id, earned: id == 'korea'),
    ],
  },
};
void main() {
  test('revoked university award is preserved but not counted', () {
    final b = UniversityBadge.fromJson({
      ...uni('korea', earned: true),
      'state': 'revoked',
    });
    expect(b.earned, false);
    expect(b.awardId, isNotNull);
  });
  testWidgets('previous owner detail blocks university lookup', (t) async {
    var calls = 0;
    final c = BadgeController(
      'new-owner',
      fixtures.FakeBadgeApi(),
      released: true,
    )..feed = BadgeFeed.fromJson(payload());
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          badgeControllerProvider.overrideWith((_) => c),
          publicServiceUniversitiesProvider.overrideWith((ref, owner) async {
            calls++;
            return {};
          }),
        ],
        child: MaterialApp(
          home: UniversityBadgeDetail(
            badge: c.feed!.universities.items.first,
            owner: 'old-owner',
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('계정이 변경됐어요. 나의 배지에서 다시 열어 주세요.'), findsOneWidget);
    expect(calls, 0);
  });
  testWidgets('service lookup failure offers retry without erasing award', (
    t,
  ) async {
    final c = BadgeController('a', fixtures.FakeBadgeApi(), released: true)
      ..feed = BadgeFeed.fromJson(payload());
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          badgeControllerProvider.overrideWith((_) => c),
          publicServiceUniversitiesProvider.overrideWith(
            (ref, owner) async => throw StateError('offline'),
          ),
        ],
        child: MaterialApp(
          home: UniversityBadgeDetail(
            badge: c.feed!.universities.items.first,
            owner: 'a',
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('획득 완료'), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -400));
    await t.pumpAndSettle();
    expect(find.text('논술 서비스 상태 다시 확인'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('additive contract keeps study 14/24 separate from university 1/7', () {
    final f = BadgeFeed.fromJson(payload());
    expect(f.earned.length, 14);
    expect(f.eligible.length, 24);
    expect(f.universities.earned.length, 1);
    expect(f.universities.items.length, 7);
    expect(f.celebrations.single.badgeKeys.length, 2);
    expect(
      f.universities.earned.single.achievedAt!
          .toUtc()
          .add(const Duration(hours: 9))
          .day,
      1,
    );
  });
  test('old response is compatible and absent university contract is not zero awards', () {
    expect(fixtures.fixture().universities.enabled, false);
    final j = payload();
    (j['university_collection'] as Map)['policy_status'] = 'PENDING';
    expect(BadgeFeed.fromJson(j).universities.enabled, false);
  });
  test('unknown identity, duplicate rows and fabricated dates fail closed', () {
    final j = payload();
    final u = j['university_collection'] as Map;
    u['items'] = [uni('korea'), uni('korea')];
    expect(() => BadgeFeed.fromJson(j), throwsFormatException);
    expect(
      () => UniversityBadge.fromJson({
        ...uni('korea'),
        'university_id': 'name-guess',
      }),
      throwsFormatException,
    );
    expect(
      () => UniversityBadge.fromJson({
        ...uni('korea'),
        'achieved_at': '2026-11-30',
      }),
      throwsFormatException,
    );
  });
  test(
    'historical award can retain unknown date and lowered current count',
    () {
      final b = UniversityBadge.fromJson({
        ...uni('korea', earned: true),
        'achieved_at': null,
        'completed_count': 0,
      });
      expect(b.earned, true);
      expect(b.achievedAt, isNull);
    },
  );
  test(
    'refresh and shared celebration ACK preserve university history',
    () async {
      final api = fixtures.FakeBadgeApi()
        ..result = BadgeFeed.fromJson(payload());
      final c = BadgeController('a', api, released: true);
      await c.refresh();
      expect(c.feed!.universities.earned.length, 1);
      await c.acknowledge('mixed-1');
      expect(c.feed!.universities.earned.length, 1);
      expect(c.feed!.celebrations, isEmpty);
      c.dispose();
    },
  );
  testWidgets(
    'student release excludes university collection without deleting candidates',
    (t) async {
      final c = BadgeController('a', fixtures.FakeBadgeApi(), released: true)
        ..feed = BadgeFeed.fromJson(payload());
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith((_) => c),
          ],
          child: MaterialApp(
            theme: BadgeExperienceTheme.dark,
            home: const BadgeExperiencePage(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('대학 컬렉션'), findsNothing);
      expect(find.byType(TabBar), findsNothing);
      expect(find.text('획득 14 / 24 · 58%'), findsOneWidget);
      expect(find.byType(UniversityBadgeView), findsNothing);
      expect(c.feed!.universities.items.length, 7);
      expect(c.feed!.celebrations.single.badgeKeys.length, 2);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'mixed HOLD celebration is retained without invisible acknowledgement',
    (t) async {
      var calls = 0;
      final f = BadgeFeed.fromJson(payload());
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BadgeCelebrationBanner(
              celebration: f.celebrations.single,
              feed: f,
              onAcknowledge: () async {
                calls++;
                return true;
              },
            ),
          ),
        ),
      );
      expect(find.byType(UniversityBadgeView), findsNothing);
      expect(find.text('확인'), findsNothing);
      expect(f.studentCelebrations, isEmpty);
      expect(f.celebrations.single.badgeKeys.length, 2);
      expect(calls, 0);
    },
  );
  testWidgets('HOLD awards do not light the student new-award indicator', (
    t,
  ) async {
    final c = BadgeController('a', fixtures.FakeBadgeApi(), released: true)
      ..feed = BadgeFeed.fromJson(payload());
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          badgesReleaseProvider.overrideWithValue(true),
          badgeControllerProvider.overrideWith((_) => c),
        ],
        child: const MaterialApp(home: Scaffold(body: BadgeHeaderIcon())),
      ),
    );
    expect(find.byKey(const ValueKey('badge-new-dot')), findsNothing);
    expect(c.feed!.celebrations.single.badgeKeys.length, 2);
  });
  testWidgets(
    'learning-only celebration remains visible and acknowledges once',
    (t) async {
      var calls = 0;
      final j = payload();
      (j['pending_celebrations'] as List).single['badge_keys'] = ['total_100'];
      final f = BadgeFeed.fromJson(j);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BadgeCelebrationBanner(
              celebration: f.celebrations.single,
              feed: f,
              onAcknowledge: () async {
                calls++;
                return true;
              },
            ),
          ),
        ),
      );
      expect(find.text('새 배지 1개를 획득했어요!'), findsOneWidget);
      await t.tap(find.text('확인'));
      await t.pumpAndSettle();
      expect(calls, 1);
    },
  );
  testWidgets(
    'all semantic representatives render earned and locked at small and large sizes',
    (t) async {
      for (final id in semanticBadgeIds) {
        final b = badgeReviewCatalog.singleWhere((b) => b.id == id);
        for (final size in [56.0, 240.0]) {
          await t.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Row(
                  children: [
                    BadgeView(
                      badge: b,
                      semanticGeometry: true,
                      size: size,
                      state: BadgeVisualState.earned,
                    ),
                    BadgeView(badge: b, semanticGeometry: true, size: size),
                  ],
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      }
    },
  );
  if (const bool.fromEnvironment('V3_RENDER')) {
    testWidgets('actual Flutter V3 and University review boards', (t) async {
      for (final name in ['Pretendard', 'Roboto']) {
        await (FontLoader(
          name,
        )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      }
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final dir = Directory('/private/tmp/badge-v3-final-renders')
        ..createSync(recursive: true);
      Future<void> save(
        String name,
        Size size,
        Widget child, {
        BadgeController? controller,
      }) async {
        t.view.physicalSize = size;
        final key = GlobalKey();
        final c =
            controller ??
            (BadgeController('a', fixtures.FakeBadgeApi(), released: true)
              ..feed = BadgeFeed.fromJson(payload()));
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              badgesReleaseProvider.overrideWithValue(true),
              badgeControllerProvider.overrideWith((_) => c),
            ],
            child: MaterialApp(
              theme: BadgeExperienceTheme.dark,
              home: RepaintBoundary(key: key, child: child),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.runAsync(() async {
          final im =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
          await File('${dir.path}/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          im.dispose();
        });
      }

      await save(
        'v2-v3-comparison',
        const Size(1040, 1800),
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text(
                  'PRECISION NEON × SEMANTIC GEOMETRY',
                  style: TextStyle(fontSize: 24),
                ),
                const Text('실제 Flutter · V2 / V3 / 미획득 / 작은 크기 · 디자인 검수 후보'),
                for (final id in semanticBadgeIds)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final b = badgeReviewCatalog.singleWhere(
                          (b) => b.id == id,
                        );
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            SizedBox(
                              width: 140,
                              child: Text('${b.name}\n${b.value} ${b.unit}'),
                            ),
                            BadgeView(
                              badge: b,
                              size: 200,
                              state: BadgeVisualState.earned,
                            ),
                            BadgeView(
                              badge: b,
                              size: 200,
                              state: BadgeVisualState.earned,
                              semanticGeometry: true,
                            ),
                            BadgeView(
                              badge: b,
                              size: 200,
                              semanticGeometry: true,
                            ),
                            BadgeView(
                              badge: b,
                              size: 56,
                              state: BadgeVisualState.earned,
                              semanticGeometry: true,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await save(
        'university-design-candidates',
        const Size(1040, 900),
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text(
                  'UNIVERSITY COLLECTION',
                  style: TextStyle(fontSize: 26),
                ),
                const Text('독립 기하학 디자인 후보 · 동일 프레임 · 등급 차등 없음 · 권리/디자인 승인 전'),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 24,
                  children: [
                    for (final id in universitySymbolCandidates.keys)
                      SizedBox(
                        width: 230,
                        child: Column(
                          children: [
                            UniversityBadgeView(
                              sourceId: id,
                              name:
                                  essayUniversityCatalog.singleWhere(
                                        (u) => u['sourceUniversityId'] == id,
                                      )['name']
                                      as String,
                              earned: true,
                              size: 220,
                            ),
                            Text(
                              '${essayUniversityCatalog.singleWhere((u) => u['sourceUniversityId'] == id)['name']} · ${universitySymbolCandidates[id]}',
                            ),
                            if (id == 'yonsei')
                              const Text(
                                '서비스 준비 중 · 디자인 후보만',
                                style: TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await save(
        'learning-collection',
        const Size(390, 844),
        const SemanticGeometryPreview(child: BadgeExperiencePage()),
      );
      final key = GlobalKey();
      final c = BadgeController('a', fixtures.FakeBadgeApi(), released: true)
        ..feed = BadgeFeed.fromJson(payload());
      t.view.physicalSize = const Size(390, 844);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith((_) => c),
          ],
          child: MaterialApp(
            theme: BadgeExperienceTheme.dark,
            home: RepaintBoundary(key: key, child: const BadgeExperiencePage()),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('대학 컬렉션'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final im =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        await File('${dir.path}/university-collection.png').writeAsBytes(
          (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer
              .asUint8List(),
        );
        im.dispose();
      });
    });
  }
}
