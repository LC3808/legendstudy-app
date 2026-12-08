import 'package:legendstudy_app/features/badges/badge_data.dart';

import 'badge_native_test.dart' as badges;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/home/presentation/home_page.dart';
import 'package:legendstudy_app/features/home/customization/home_configuration.dart';
import 'package:legendstudy_app/features/materials/presentation/materials_page.dart';
import 'package:legendstudy_app/features/materials/application/search_controller.dart';
import 'package:legendstudy_app/features/profile/presentation/profile_page.dart';
import 'package:legendstudy_app/features/personal/personal_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';
import 'package:legendstudy_app/features/credits/credit_balance.dart';
import 'package:legendstudy_app/features/study/presentation/study_page.dart';
import 'package:legendstudy_app/features/study/trends/study_trend_page.dart';
import 'package:legendstudy_app/features/study/trends/study_trends.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/focus/focus_service.dart';

import 'support/search_fake.dart';
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'study_trends_test.dart' show sample;
import 'study_focus_test.dart' show TestFocusService;
import 'mock_exam_test.dart' show TestAlerts;

Future<void> Function(String, WidgetTester)? nativeCapture;

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
  const stage = String.fromEnvironment('UI_STAGE', defaultValue: 'after');
  setUpAll(() async {
    if (!render) return;
    for (final family in ['Roboto', 'Pretendard']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('PreviewKorean')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
  });
  for (final size in [(390.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    if (nativeCapture != null && size.$1 != 390) continue;
    for (final name in ['home', 'materials', 'timer', 'trends', 'my']) {
      testWidgets('PHASE3 $name ${size.$1} ${size.$2}', (t) async {
        if (nativeCapture == null) {
          t.view.physicalSize = Size(size.$1, 844);
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = size.$2;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        }
        final clock = TestClock();
        final repo = TestRepo('fixture');
        repo.rows.add(
          sample('study-fixture', DateTime.utc(2026, 9, 14), minutes: 80),
        );
        final c = StudyController(
          clock,
          TestStore(),
          () => repo,
          ticking: false,
        );
        c.identity('fixture', resolved: true);
        await c.settled;
        if (name == 'timer') {
          await c.start();
          clock.advance(4796000);
          await c.tick();
        }
        final frame = GlobalKey();
        final container = ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith(
              (ref) => BadgeController(
                name == 'my' ? 'fixture' : null,
                badges.FakeBadgeApi(),
                released: true,
              )..feed = badges.fixture(),
            ),
            authStateProvider.overrideWith(
              (ref) =>
                  Stream.value(AuthStatus(name == 'my' ? 'fixture' : null)),
            ),
            studyControllerProvider.overrideWith((ref) => c),
            focusServiceProvider.overrideWithValue(
              TestFocusService()..capability = FocusCapability.unsupported,
            ),
            mockNotificationProvider.overrideWithValue(TestAlerts()),
            trendRemoteProvider.overrideWith((ref, range) async => repo.rows),
            homeConfigurationProvider.overrideWith(
              (ref) => Stream.value(
                HomeConfigurationState(
                  HomeConfiguration(const [
                    HomeCardChoice('study_summary', true),
                    HomeCardChoice('materials_search', true),
                    HomeCardChoice('essay_lab', true),
                  ]),
                  confirmed: true,
                  exists: true,
                ),
              ),
            ),
            currentProfileProvider.overrideWith(
              (ref) async => const UserProfile(
                id: 'fixture',
                displayName: '검수 학생',
                gradeLevel: 2,
              ),
            ),
            searchRepositoryProvider.overrideWithValue(FakeSearchRepository()),
            creditBalanceProvider.overrideWith(
              (ref) async => CreditBalance.fromJson({
                'dto_version': 'credit-v1',
                'spendable': 2,
                'paid': 0,
                'free': 2,
                'other': 0,
                'next_expiry': null,
              }),
            ),
          ],
        );
        final page = switch (name) {
          'home' => const HomePage(),
          'materials' => const MaterialsPage(),
          'timer' => const StudyPage(),
          'trends' => const StudyTrendPage(),
          _ => const ProfilePage(),
        };
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light.copyWith(
                chipTheme: AppTheme.light.chipTheme.copyWith(
                  labelStyle: AppTheme.light.chipTheme.labelStyle?.copyWith(
                    fontFamily: render ? 'PreviewKorean' : null,
                  ),
                ),
                textTheme: AppTheme.light.textTheme.apply(
                  fontFamily: render ? 'PreviewKorean' : null,
                ),
              ),
              home: RepaintBoundary(
                key: frame,
                child: Scaffold(body: SafeArea(child: page)),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (nativeCapture != null) await nativeCapture!(name, t);
        if (render) {
          await t.runAsync(() async {
            final image =
                await (frame.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final dir = Directory('/private/tmp/app90-phase3-$stage')
              ..createSync(recursive: true);
            File('${dir.path}/$name-${size.$1.toInt()}-${size.$2.toInt()}x.png')
                .writeAsBytesSync(data!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (name == 'home') {
          expect(find.byTooltip('알림'), findsOneWidget);
          expect(find.byTooltip('홈 편집'), findsOneWidget);
        }
        if (name == 'timer') {
          expect(find.byKey(const Key('study-clock')), findsOneWidget);
        }
        if (name == 'materials') {
          expect(find.byType(TextField), findsOneWidget);
        }
        if (name == 'my') {
          await t.ensureVisible(find.text('다운로드한 자료'));
          expect(find.text('다운로드한 자료').hitTestable(), findsOneWidget);
          await t.pumpAndSettle();
          if (render) {
            await t.runAsync(() async {
              final image =
                  await (frame.currentContext!.findRenderObject()
                          as RenderRepaintBoundary)
                      .toImage(pixelRatio: 2);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final dir = Directory('/private/tmp/app90-phase3-$stage')
                ..createSync(recursive: true);
              File(
                '${dir.path}/my-groups-${size.$1.toInt()}-${size.$2.toInt()}x.png',
              ).writeAsBytesSync(data!.buffer.asUint8List());
              image.dispose();
            });
          }
        }
        if (name == 'trends') {
          await t.tap(find.text('월별'));
          await t.pumpAndSettle();
          expect(find.textContaining('이번 달'), findsWidgets);
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        container.dispose();
      });
    }
  }
}
