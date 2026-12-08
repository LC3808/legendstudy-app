// Synthetic native acceptance/performance test. No backend initialization,
// authentication, device preferences or production ACK writes.
import 'dart:io';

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
      await binding.watchPerformance(() async {
        for (var i = 0; i < 8; i++) {
          await t.fling(
            find.byType(GridView),
            Offset(0, i.isEven ? -500 : 500),
            900,
          );
          await t.pumpAndSettle();
        }
      }, reportKey: 'scroll_${intensity.name}');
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
