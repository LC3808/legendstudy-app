import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'support/precision_neon_v1.dart' as baseline;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/badges/badge_catalog.dart';
import 'package:legendstudy_app/features/badges/badge_view.dart';

void main() {
  final byId = {for (final b in badgeReviewCatalog) b.id: b};
  test('Catalog 25 is identical to canonical Wiki and review metadata', () {
    final rows = File('wiki/study-badge-system-v1-design.md')
        .readAsLinesSync()
        .where((l) => l.startsWith('| `'))
        .map((l) => l.split('|').map((v) => v.trim()).toList())
        .where((r) => byId.containsKey(r[1].replaceAll('`', '')))
        .toList();
    final meta = jsonDecode(
      File('assets/badges/metadata/catalog-review-v1.json').readAsStringSync(),
    ) as Map;
    expect(meta['productionEnabled'], false);
    expect(byId.length, 25);
    expect(rows.length, 25);
    for (var i = 0; i < 25; i++) {
      final b = badgeReviewCatalog[i];
      final m = (meta['badges'] as List)[i] as Map;
      expect(b.id, rows[i][1].replaceAll('`', ''));
      expect(b.name, rows[i][2]);
      expect(b.grade.name, rows[i][3].split('/').last.trim().toLowerCase());
      expect(b.condition, rows[i][4]);
      expect(m['id'], b.id);
      expect(m['value'], b.value);
      expect(m['unit'], b.unit);
      expect(m['designStatus'], 'OWNER_REVIEW_PENDING');
    }
    expect(byId['total_30']!.value, '30');
    expect(byId.containsKey('total_750'), false);
    expect(byId['month_30']!.unit, 'H / MONTH');
    expect(byId['day_8']!.value, '8');
    expect(byId['essay_revision']!.value, isEmpty);
    expect(byId['essay_growth']!.isHold, true);
  });
  test('HOLD overrides every input state and sanitizes progress', () {
    for (final s in BadgeVisualState.values) {
      final w = BadgeView(badge: byId['essay_growth']!, state: s, progress: 1);
      expect(w.effectiveState, BadgeVisualState.hold);
    }
    for (final v in [double.nan, double.infinity, double.negativeInfinity]) {
      expect(BadgeView(badge: byId['streak_30']!, progress: v).safeProgress, 0);
    }
    expect(BadgeView(badge: byId['streak_30']!, progress: 3).safeProgress, 1);
    expect(BadgeView(badge: byId['streak_30']!, progress: -1).safeProgress, 0);
  });
  testWidgets(
    '100% progress never promotes an earned badge; screen-reader contract',
    (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(
        MaterialApp(
          home: BadgeView(
            badge: byId['streak_30']!,
            state: BadgeVisualState.progress,
            progress: 1,
          ),
        ),
      );
      expect(find.bySemanticsLabel(RegExp('.*진행 중 100%.*')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('.*획득 완료.*')), findsNothing);
      expect(t.takeException(), isNull);
      handle.dispose();
    },
  );
  testWidgets(
    'Newly earned animation is one-shot, same grade, reduced motion immediate',
    (t) async {
      Widget host(bool reduce) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: BadgeView(
            badge: byId['total_100']!,
            state: BadgeVisualState.newlyEarned,
          ),
        ),
      );
      PrecisionMedalPainter painter() => t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<PrecisionMedalPainter>()
          .single;
      await t.pumpWidget(host(false));
      expect(painter().illumination, 0);
      await t.pump(const Duration(milliseconds: 1000));
      expect(painter().illumination, 1);
      expect(painter().badge.grade, BadgeGrade.gold);
      expect(t.hasRunningAnimations, false);
      await t.pump(const Duration(seconds: 3));
      expect(painter().illumination, 1);
      await t.pumpWidget(host(true));
      expect(painter().illumination, 1);
      expect(t.hasRunningAnimations, false);
    },
  );
  testWidgets(
    'static raster is reused, invalidated at DPR change, and disposed',
    (t) async {
      Widget host(double ratio, BadgeVisualState state) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(devicePixelRatio: ratio),
          child: BadgeView(badge: byId['total_100']!, state: state),
        ),
      );
      PrecisionMedalPainter painter() => t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<PrecisionMedalPainter>()
          .single;
      await t.pumpWidget(host(2, BadgeVisualState.earned));
      final first = painter().cachedRaster!;
      expect(first.width, 240);
      await t.pumpWidget(host(2, BadgeVisualState.earned));
      expect(identical(painter().cachedRaster, first), isTrue);
      await t.pumpWidget(host(3, BadgeVisualState.earned));
      expect(first.debugDisposed, isTrue);
      final second = painter().cachedRaster!;
      expect(second.width, 360);
      await t.pumpWidget(host(3, BadgeVisualState.locked));
      expect(second.debugDisposed, isTrue);
      expect(painter().cachedRaster, isNull);
      await t.pumpWidget(host(3, BadgeVisualState.earned));
      final last = painter().cachedRaster!;
      await t.pumpWidget(const SizedBox());
      expect(last.debugDisposed, isTrue);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'All Catalog states, small size, themes and 2x text scale render offline',
    (t) async {
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Wrap(
                children: [
                  for (final b in badgeReviewCatalog)
                    for (final s in BadgeVisualState.values)
                      BadgeView(badge: b, state: s, size: 28, progress: .62),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    },
  );
  const renderDir = String.fromEnvironment('BADGE_RENDER_DIR');
  if (renderDir.isNotEmpty) {
    testWidgets(
      'Export actual Flutter offline art and representative review sheets',
      (t) async {
        await (FontLoader(
          'Pretendard',
        )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
        t.view.physicalSize = const Size(1100, 1000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        Future<void> capture(String path, Widget child) async {
          final key = GlobalKey();
          await t.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: 'Pretendard'),
              home: Align(
                alignment: Alignment.topLeft,
                child: RepaintBoundary(
                  key: key,
                  child: Material(
                    type: MaterialType.transparency,
                    child: child,
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          await t.runAsync(() async {
            final img = await boundary.toImage(pixelRatio: 2);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            final f = File('$renderDir/$path');
            await f.parent.create(recursive: true);
            await f.writeAsBytes(bytes!.buffer.asUint8List());
            img.dispose();
          });
        }

        t.view.physicalSize = const Size(500, 1000);
        await capture(
          'neon-comparison.png',
          ColoredBox(
            color: const Color(0xff141619),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Precision Neon · 104dp / 합성 검수',
                    style: TextStyle(color: Colors.white, fontSize: 20),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: Text(
                            'A 기존 C안',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'B 다층 네온',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                  for (final grade in BadgeGrade.values.where(
                    (g) => g != BadgeGrade.hold,
                  )) ...[
                    const SizedBox(height: 16),
                    Text(
                      grade.name.toUpperCase(),
                      style: const TextStyle(color: Colors.white70),
                    ),
                    Row(
                      children: [
                        for (final intensity in [
                          BadgeNeonIntensity.vivid,
                          BadgeNeonIntensity.tube,
                        ])
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (final state in [
                                  BadgeVisualState.earned,
                                  BadgeVisualState.locked,
                                ])
                                  BadgeView(
                                    badge: badgeReviewCatalog.firstWhere(
                                      (b) => b.grade == grade,
                                    ),
                                    state: state,
                                    neonIntensity: intensity,
                                    size: 104,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                  const Text(
                    '각 쌍: 획득 / 미획득 · 미획득 효과 동일',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        );
        t.view.physicalSize = const Size(1100, 1000);

        for (final b in badgeReviewCatalog.where(
          (b) => PrecisionMedalPainter.revisedIds.contains(b.id),
        )) {
          for (final state in [
            BadgeVisualState.earned,
            BadgeVisualState.locked,
          ]) {
            await capture(
              '${state.name}/${b.id}.png',
              BadgeView(badge: b, state: state, size: 256),
            );
          }
        }
        final ids = [
          'start_first',
          'streak_3',
          'streak_7',
          'streak_30',
          'total_100',
          'total_1000',
          'essay_first',
        ];
        for (final id in ids) {
          final b = byId[id]!;
          await capture(
            'compare-$id.png',
            Container(
              width: 960,
              padding: const EdgeInsets.all(20),
              color: const Color(0xff101721),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${b.number}. ${b.name} · ${b.grade.name.toUpperCase()}',
                    style: const TextStyle(color: Colors.white, fontSize: 22),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final state in [
                        BadgeVisualState.earned,
                        BadgeVisualState.locked,
                      ])
                        for (final before in [true, false])
                          Column(
                            children: [
                              before
                                  ? baseline.BadgeView(
                                      badge: b,
                                      state: baseline.BadgeVisualState.values
                                          .byName(state.name),
                                      size: 210,
                                    )
                                  : BadgeView(
                                      badge: b,
                                      state: state,
                                      size: 210,
                                    ),
                              Text(
                                '${before ? '이전' : '수정'} · ${state == BadgeVisualState.earned ? '획득' : '미획득'}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
        await capture(
          'representatives.png',
          Container(
            width: 1040,
            padding: const EdgeInsets.all(24),
            color: const Color(0xff0b111b),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LegendStudy · Precision Neon',
                  style: TextStyle(color: Colors.white, fontSize: 20),
                ),
                const Text(
                  '실제 Flutter 렌더 · 개별 디자인 검수 후보 · 정책 값은 공식 Catalog 기준',
                  style: TextStyle(color: Color(0xffb2bdcd), fontSize: 14),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 16,
                  runSpacing: 20,
                  children: ids.map((id) {
                    final b = byId[id]!;
                    return SizedBox(
                      width: 230,
                      child: Column(
                        children: [
                          BadgeView(
                            badge: b,
                            state: BadgeVisualState.earned,
                            size: 200,
                          ),
                          Text(
                            '${b.number}. ${b.name}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            '${b.id} · ${b.grade.name.toUpperCase()}',
                            style: const TextStyle(
                              color: Color(0xffb2bdcd),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
        await capture(
          'states-and-sizes.png',
          Container(
            width: 1040,
            padding: const EdgeInsets.all(24),
            color: const Color(0xff101721),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '30 DAYS · GOLD — 상태가 달라도 등급은 동일',
                  style: TextStyle(color: Colors.white, fontSize: 24),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final s in [
                      BadgeVisualState.locked,
                      BadgeVisualState.progress,
                      BadgeVisualState.earned,
                      BadgeVisualState.newlyEarned,
                    ])
                      Column(
                        children: [
                          BadgeView(
                            badge: byId['streak_30']!,
                            state: s,
                            progress: .62,
                            size: 190,
                          ),
                          Text(
                            s.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final size in [96.0, 64.0, 44.0, 32.0])
                      Column(
                        children: [
                          BadgeView(
                            badge: byId['total_1000']!,
                            state: BadgeVisualState.earned,
                            size: size,
                          ),
                          Text(
                            '${size.toInt()}px',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  color: const Color(0xfff4f6f8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final id in [
                        'start_first',
                        'streak_7',
                        'total_100',
                        'total_1000',
                      ])
                        BadgeView(
                          badge: byId[id]!,
                          state: BadgeVisualState.earned,
                          size: 160,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
