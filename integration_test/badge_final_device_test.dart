// Synthetic native acceptance/performance test. No backend initialization,
// authentication, device preferences or production ACK writes.
// DEVICE SAFETY: prebuild and verify the QA bundle ID, then run flutter drive
// with --use-application-binary=<verified QA artifact> --keep-app-running.
// Default drive cleanup can uninstall an existing app via a stale package ID.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/badges/badge_theme.dart';
import 'package:legendstudy_app/features/badges/badge_view.dart';

import '../test/badge_native_test.dart' show FakeBadgeApi, fixture;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('final badge native UI and measured scroll comparison', (
    t,
  ) async {
    final api = FakeBadgeApi()..result = fixture(celebration: true);
    final controller = BadgeController('synthetic', api, released: true);
    await controller.refresh();
    final container = ProviderContainer(
      overrides: [
        badgesReleaseProvider.overrideWithValue(true),
        badgeControllerProvider.overrideWith((ref) => controller),
      ],
    );
    addTearDown(container.dispose);
    Future<void> mount(Widget page) async {
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: SafeArea(child: page)),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    // Measure before surface conversion for screenshots, which changes Android
    // composition. Both variants use identical data, geometry and gestures.
    for (final intensity in [
      BadgeNeonIntensity.vivid,
      BadgeNeonIntensity.tube,
    ]) {
      await mount(
        Theme(
          data: BadgeExperienceTheme.dark,
          child: ColoredBox(
            color: BadgeExperienceTheme.background,
            child: GridView.count(
              crossAxisCount: 3,
              childAspectRatio: .8,
              children: [
                for (final b in controller.feed!.eligible)
                  Column(
                    children: [
                      Expanded(
                        child: FittedBox(
                          child: BadgeView(
                            badge: b.definition,
                            state: BadgeVisualState.earned,
                            neonIntensity: intensity,
                            size: 120,
                          ),
                        ),
                      ),
                      Text(b.definition.name),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
      Future<void> scroll() async {
        for (var i = 0; i < 8; i++) {
          await t.fling(
            find.byType(GridView),
            Offset(0, i.isEven ? -500 : 500),
            900,
          );
          await t.pumpAndSettle();
        }
      }

      if (Platform.isIOS) {
        // iOS VM timeline self-connection can stall; collect the same engine
        // FrameTiming events directly, with a bounded flush and explicit count.
        final frames = <ui.FrameTiming>[];
        await Future<void>.delayed(const Duration(milliseconds: 500));
        binding.addTimingsCallback(frames.addAll);
        try {
          await scroll();
          await Future<void>.delayed(const Duration(seconds: 2));
        } finally {
          binding.removeTimingsCallback(frames.addAll);
        }
        expect(frames, isNotEmpty, reason: 'No native engine frame timings');
        Map<String, dynamic> summarize(List<double> values, String kind) {
          values.sort();
          return {
            'average_frame_${kind}_time_millis':
                values.reduce((a, b) => a + b) / values.length,
            '90th_percentile_frame_${kind}_time_millis':
                values[(values.length * .9).ceil() - 1],
            'worst_frame_${kind}_time_millis': values.last,
            'missed_frame_${kind}_budget_count': values
                .where((v) => v > 1000 / 60)
                .length,
          };
        }

        binding.reportData ??= {};
        binding.reportData!['scroll_${intensity.name}'] = {
          'measurement': 'engine FrameTiming; 60Hz budget; no GC timeline',
          'frame_count': frames.length,
          ...summarize(
            frames.map((f) => f.buildDuration.inMicroseconds / 1000).toList(),
            'build',
          ),
          ...summarize(
            frames.map((f) => f.rasterDuration.inMicroseconds / 1000).toList(),
            'rasterizer',
          ),
        };
      } else {
        await binding.watchPerformance(
          scroll,
          reportKey: 'scroll_${intensity.name}',
        );
      }
      expect(t.takeException(), isNull);
    }
    var converted = false;
    Future<void> capture(String name) async {
      if (Platform.isAndroid && !converted) {
        await binding.convertFlutterSurfaceToImage();
        converted = true;
      }
      await t.pumpAndSettle();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await binding.takeScreenshot(name);
    }

    await mount(const BadgeExperiencePage());
    await capture('celebration');
    expect(find.text('이전 학습 기록으로 배지 2개를 인정받았어요.'), findsOneWidget);
    expect(
      t.getSize(find.widgetWithText(FilledButton, '확인')).height,
      greaterThanOrEqualTo(48),
    );
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect(api.acks, 1);
    expect(controller.feed!.studentCelebrations, isEmpty);
    await capture('collection');
    await t.fling(find.byType(ListView).first, const Offset(0, -600), 900);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await capture('collection-scrolled');
    await mount(
      BadgeDetail(
        badge: controller.feed!.items.firstWhere(
          (b) => b.definition.id == 'total_100',
        ),
        peers: controller.feed!.items,
      ),
    );
    await capture('detail');
    await mount(
      const SingleChildScrollView(
        child: Padding(padding: EdgeInsets.all(16), child: MyBadgeEntry()),
      ),
    );
    expect(
      Theme.of(t.element(find.byType(MyBadgeEntry))).brightness,
      Brightness.light,
    );
    await capture('my-light-restored');
    expect(t.takeException(), isNull);
  });
}
