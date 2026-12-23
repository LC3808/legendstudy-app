import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/badges/badge_theme.dart';
import 'package:legendstudy_app/features/badges/university_badge_view.dart';
import 'package:legendstudy_app/features/badges/university_identity_geometry.dart';

import 'badge_native_test.dart' as fixture;
import 'university_badge_test.dart' as universities;

const ids = ['yonsei', 'korea', 'skku', 'kyunghee'];
Widget symbol(String id, int level, {double size = 160, bool mono = false}) =>
    mono
    ? SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: UniversityIdentityPainter(
            id: id,
            stage: UniversityVisualStage.values[level],
            monochrome: true,
          ),
        ),
      )
    : UniversityBadgeView(
        sourceId: id,
        name: universityIdentityStudies[id]!.$1,
        size: size,
        reviewStage: UniversityVisualStage.values[level],
      );
Widget label(String text, {double size = 14, Color color = Colors.white}) =>
    Text(
      text,
      style: TextStyle(fontSize: size, color: color, fontFamily: 'Pretendard'),
      textAlign: TextAlign.center,
    );
Widget cell(Widget child, String title) => Expanded(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [child, const SizedBox(height: 8), label(title)],
  ),
);
Widget board(String title, String subtitle, List<Widget> children) => Scaffold(
  backgroundColor: const Color(0xff090d13),
  body: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(title, size: 28),
        const SizedBox(height: 10),
        label(subtitle, size: 14, color: const Color(0xffa7b3bf)),
        const SizedBox(height: 24),
        ...children,
      ],
    ),
  ),
);

void main() {
  for (final id in ids) {
    test(
      '$id geometry remains within the frame and retains its core at each level',
      () {
        final base = UniversityIdentityGeometry.forStage(
          id,
          UniversityVisualStage.challenge,
        );
        expect(
          identical(
            base,
            UniversityIdentityGeometry.forStage(
              id,
              UniversityVisualStage.unearned,
            ),
          ),
          true,
        );
        for (final stage in UniversityVisualStage.values) {
          final g = UniversityIdentityGeometry.forStage(id, stage);
          expect(g.plates.length, greaterThanOrEqualTo(base.plates.length));
          for (var i = 0; i < base.plates.length; i++) {
            expect(g.plates[i].getBounds(), base.plates[i].getBounds());
          }
          for (final p in [...g.plates, ...g.lines]) {
            final bounds = p.getBounds();
            expect(bounds.isEmpty, false);
            for (final metric in p.computeMetrics()) {
              for (
                var distance = 0.0;
                distance <= metric.length;
                distance += 1
              ) {
                final point = metric.getTangentForOffset(distance)!.position;
                expect((point - const Offset(100, 100)).distance, lessThan(77));
              }
            }
          }
        }
      },
    );
  }
  test('unknown university cannot silently receive another identity', () {
    expect(
      () => UniversityIdentityGeometry.forStage(
        'unknown',
        UniversityVisualStage.challenge,
      ),
      throwsArgumentError,
    );
  });
  test('visual stage changes repaint without inferring an earned award', () {
    expect(
      UniversityMedalPainter(
        'korea',
        false,
        reviewStage: UniversityVisualStage.achievement,
      ).shouldRepaint(
        UniversityMedalPainter(
          'korea',
          false,
          reviewStage: UniversityVisualStage.challenge,
        ),
      ),
      true,
    );
    expect(
      UniversityIdentityPainter(
        id: 'korea',
        stage: UniversityVisualStage.achievement,
        monochrome: true,
      ).shouldRepaint(
        UniversityIdentityPainter(
          id: 'korea',
          stage: UniversityVisualStage.achievement,
        ),
      ),
      true,
    );
  });
  testWidgets(
    'preview preserves earned semantics and does not restyle other universities',
    (t) async {
      final semantics = t.ensureSemantics();

      await t.pumpWidget(
        const MaterialApp(
          home: UniversityIdentityPreview(
            child: Row(
              children: [
                UniversityBadgeView(sourceId: 'korea', name: '고려대학교'),
                UniversityBadgeView(sourceId: 'hanyang', name: '한양대학교'),
              ],
            ),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('고려대학교, 호랑이 배지, 미획득, 디자인 검수 Lv.0'),
        findsOneWidget,
      );
      final painters = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<UniversityMedalPainter>()
          .toList();
      expect(
        painters.singleWhere((p) => p.id == 'hanyang').reviewStage,
        isNull,
      );
      expect(t.takeException(), isNull);
      semantics.dispose();
    },
  );
  testWidgets('all stages render at 48, 56, 112 and 240 logical pixels', (
    t,
  ) async {
    for (final size in [48.0, 56.0, 112.0, 240.0]) {
      for (final stage in UniversityVisualStage.values) {
        for (final id in ids) {
          await t.pumpWidget(
            MaterialApp(
              home: Center(child: symbol(id, stage.index, size: size)),
            ),
          );
          expect(t.takeException(), isNull);
        }
      }
    }
  });
  if (const bool.fromEnvironment('IDENTITY_BW') ||
      const bool.fromEnvironment('IDENTITY_RENDER')) {
    testWidgets('actual Flutter identity design review renders', (t) async {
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
      final dir = Directory('/private/tmp/university-evolution-renders')
        ..createSync(recursive: true);
      Future<void> save(String name, Size size, Widget child) async {
        t.view.physicalSize = size;
        final key = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: BadgeExperienceTheme.dark,
            home: RepaintBoundary(key: key, child: child),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${dir.path}/$name.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      await save(
        '01-monochrome',
        const Size(960, 1210),
        board(
          'UNIVERSITY EVOLUTION  /  FORM FIRST',
          '흑백 조형 검수 · 색상 / 금속 / 네온 / 외곽 프레임 제외',
          [
            for (final id in ids) ...[
              label(
                '${universityIdentityStudies[id]!.$1}  ·  ${universityIdentityStudies[id]!.$2}',
                size: 18,
              ),
              Row(
                children: [
                  for (var l = 1; l <= 3; l++)
                    cell(
                      symbol(id, l, mono: true, size: 176),
                      'Lv.$l  ${['', '핵심 골격', '구조의 확장', '완성된 문장'][l]}',
                    ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      );
      if (!const bool.fromEnvironment('IDENTITY_RENDER')) return;
      await save(
        '02-neon-evolution',
        const Size(1040, 1240),
        board(
          'PRECISION NEON  /  GEOMETRIC IDENTITY',
          '대표 4개 대학 · Lv.0–3 디자인 후보 · 실제 지급 조건을 의미하지 않음',
          [
            for (final id in ids) ...[
              label(
                '${universityIdentityStudies[id]!.$1}  ·  ${universityIdentityStudies[id]!.$2}',
                size: 18,
              ),
              Row(
                children: [
                  for (var l = 0; l <= 3; l++)
                    cell(
                      symbol(id, l, size: 182),
                      'Lv.$l  ${['미점등', '도전', '탐구', '성취'][l]}',
                    ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      );
      await save(
        '03-before-after',
        const Size(960, 1210),
        board(
          'EVOLUTION  /  BEFORE → AFTER',
          '동일 프레임 재사용 · 내부 조형 개선 · 오른쪽은 모바일 112dp / 56dp',
          [
            for (final id in ids) ...[
              label(universityIdentityStudies[id]!.$1, size: 18),
              Row(
                children: [
                  cell(
                    UniversityBadgeView(
                      sourceId: id,
                      name: id,
                      earned: true,
                      size: 176,
                    ),
                    '기존 Codex',
                  ),
                  cell(symbol(id, 3, size: 176), '개선 후보'),
                  cell(
                    SizedBox(
                      height: 176,
                      child: Center(child: symbol(id, 3, size: 112)),
                    ),
                    '112dp',
                  ),
                  cell(
                    SizedBox(
                      height: 176,
                      child: Center(child: symbol(id, 3, size: 56)),
                    ),
                    '56dp',
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      );
      await save(
        '04-mobile-stages',
        const Size(390, 1000),
        Scaffold(
          backgroundColor: const Color(0xff090d13),
          appBar: AppBar(title: const Text('대학 컬렉션 · 조형 검수')),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                label('디자인 후보 · 지급 단계 미확정', size: 12, color: Colors.white60),
                const SizedBox(height: 20),
                for (final id in ids) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: label(universityIdentityStudies[id]!.$1, size: 18),
                  ),
                  Row(
                    children: [
                      for (var l = 1; l <= 3; l++)
                        cell(symbol(id, l, size: 108), 'Lv.$l'),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],
                label(
                  '연세대는 서비스 준비 중 · 디자인 검수에만 포함',
                  size: 11,
                  color: Colors.white60,
                ),
              ],
            ),
          ),
        ),
      );
      final controller = BadgeController(
        'fixture',
        fixture.FakeBadgeApi(),
        released: true,
      )..feed = BadgeFeed.fromJson(universities.payload());
      await save(
        '05-native-collection',
        const Size(390, 844),
        ProviderScope(
          overrides: [
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith((_) => controller),
          ],
          child: const UniversityIdentityPreview(child: BadgeExperiencePage()),
        ),
      );
      // Select the real existing second tab, retaining its data/state contract.
      await t.tap(find.text('대학 컬렉션'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final boundary = t.firstRenderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary),
        );
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${dir.path}/05-native-collection.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
