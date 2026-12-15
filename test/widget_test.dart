import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/app/legendstudy_app.dart';
import 'package:legendstudy_app/app/router.dart';
import 'package:legendstudy_app/core/config/app_config.dart';

void main() {
  testWidgets('boots and navigates through all five destinations', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LegendStudyApp()));
    await tester.pumpAndSettle();
    expect(find.text('D-Day · 학교 일정'), findsOneWidget);
    expect(find.text('D-DAY'), findsNothing);
    expect(find.widgetWithText(TextButton, '일정 추가'), findsOneWidget);
    await tester.tap(find.byTooltip('일정 펼치기'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('일정 접기'), findsOneWidget);
    await tester.tap(find.byTooltip('일정 접기'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(5));

    await tester.ensureVisible(find.byTooltip('자료 검색'));
    await tester.tap(find.byTooltip('자료 검색'));
    await tester.pumpAndSettle();
    expect(find.text('자료 찾기'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );

    for (final entry in {
      '학습': '00:00:00',
      'LAB': '논술 LAB',
      'MY': '로그인',
      '홈': 'D-Day · 학교 일정',
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('direct routes select tabs and unknown routes recover', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    router.go('/saved');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LegendStudyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    router.go('/missing');
    await tester.pumpAndSettle();
    expect(find.text('페이지를 찾을 수 없어요'), findsOneWidget);
    await tester.tap(find.text('홈으로 가기'));
    await tester.pumpAndSettle();
    expect(find.text('D-Day · 학교 일정'), findsOneWidget);
  });

  testWidgets('small display supports large text without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const ProviderScope(child: LegendStudyApp()));
    await tester.pumpAndSettle();
    for (final label in ['자료', '학습', 'LAB', 'MY', '홈']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  test('configuration defaults to development and can be overridden', () {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(environment: 'test'),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(AppConfig.fromEnvironment().environment, 'development');
    expect(container.read(appConfigProvider).environment, 'test');
  });
}
