import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/auth/auth_email.dart';
import 'package:legendstudy_app/features/content/presentation/content_detail_page.dart';
import 'package:legendstudy_app/features/content/domain/content_item.dart';
import 'package:legendstudy_app/features/exams/exam_providers.dart';
import 'package:legendstudy_app/features/exams/domain/exam_metadata.dart';
import 'package:legendstudy_app/features/resources/resource_providers.dart';
import 'package:legendstudy_app/features/resources/domain/content_resource.dart';
import 'package:legendstudy_app/features/resources/presentation/pdf_viewer_page.dart';
import 'package:legendstudy_app/features/profile/presentation/settings_page.dart';
import 'package:legendstudy_app/features/lab/lab_coming_soon_page.dart';
import 'package:legendstudy_app/features/notifications/presentation/notifications_page.dart';
import 'package:legendstudy_app/features/notifications/data/notification_repository.dart';
import 'package:legendstudy_app/features/notices/notices.dart';
import 'package:legendstudy_app/features/essay/source_catalog.dart';
import 'package:legendstudy_app/features/essay/source_catalog_page.dart';
import 'package:legendstudy_app/features/essay/math_gateway.dart';
import 'package:legendstudy_app/features/credits/credit_balance.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'integrated_notification_center_test.dart' as inbox;
import 'badge_native_test.dart' as badges;

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
  setUpAll(() async {
    if (!render) return;

    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('Pretendard')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader('PreviewKorean')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
  });
  for (final size in [(390.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    for (final name in [
      'detail',
      'pdf-error',
      'notifications',
      'essay',
      'school',
      'settings',
      'badges',
      'modal',
    ]) {
      testWidgets('PHASE4 $name ${size.$1} ${size.$2}', (t) async {
        if (render) {
          debugDisableShadows = false;
          addTearDown(() => debugDisableShadows = true);
        }
        t.view.physicalSize = Size(size.$1, 844);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = size.$2;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final study = StudyController(
          TestClock(),
          TestStore(),
          () => TestRepo('fixture'),
          ticking: false,
        );
        study.identity('fixture', resolved: true);
        await study.settled;
        final badge = BadgeController(
          'fixture',
          badges.FakeBadgeApi(),
          released: true,
        )..feed = badges.fixture();
        final frame = GlobalKey();
        Widget shell(String title, Widget child) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: child,
        );
        final page = switch (name) {
          'detail' => const ContentDetailPage(slug: 'fixture'),
          'pdf-error' => const PdfViewerPage(args: null),
          'notifications' => shell('알림센터', const NotificationsPage()),
          'essay' => SourceCatalogPage(
            catalog: Future.value(
              SourceCatalog([
                {
                  'sourceUniversityId': 'fixture',
                  'universityId': 'fixture',
                  'name': '검수 대학교',
                },
                {
                  'sourceUniversityId': 'fixture2',
                  'universityId': 'fixture2',
                  'name': '예시 대학교',
                },
              ], []),
            ),
          ),
          'school' => shell(
            '내신 LAB',
            const LabComingSoonPage(
              title: '내신 LAB',
              lead: '관심 대학을 기준으로 내신 성적의 강점과 보완점을 분석해요.',
              note: '내신 준비를 위한 나만의 학습 저장소',
            ),
          ),
          'settings' => shell('설정', const SettingsPage()),
          'badges' => const BadgeExperiencePage(),
          _ => shell(
            '공통 모달',
            Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('기록을 유지할까요?'),
                      content: const Text('작성한 내용은 유지됩니다. 원하는 작업을 선택해 주세요.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('취소'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('확인'),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('검수 모달 열기'),
                ),
              ),
            ),
          ),
        };
        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith(
              (ref) =>
                  Stream.value(AuthStatus(name == 'detail' ? null : 'fixture')),
            ),
            currentAccountEmailProvider.overrideWithValue(
              'student@example.test',
            ),
            studyControllerProvider.overrideWith((ref) => study),
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith((ref) => badge),
            contentDetailProvider('fixture').overrideWith(
              (ref) async => const ContentItem(
                id: 'fixture',
                slug: 'fixture',
                contentType: 'exam',
                title: '2026년 6월 고1 모의고사',
                sourceUrl: 'https://legendstudy.com/fixture',
                isActive: true,
                summary: '문제를 풀고 정답과 해설을 확인해 보세요.',
              ),
            ),
            examMetadataProvider('fixture').overrideWith(
              (ref) async => {
                'fixture': ExamMetadata(
                  contentItemId: 'fixture',
                  year: 2026,
                  gradeLevel: 1,
                  examDate: DateTime(2026, 6, 4),
                ),
              },
            ),
            contentResourcesProvider('fixture').overrideWith(
              (ref) async => [
                const ContentResource(
                  id: 'file',
                  contentItemId: 'fixture',
                  resourceType: 'question',
                  title: '국어 문제',
                  sourceUrl: 'https://legendstudy.com/fixture',
                  linkKind: 'landing_page',
                  groupLabel: '국어',
                ),
              ],
            ),
            noticeApiProvider.overrideWithValue(
              inbox.Services([
                inbox.notice('업데이트 안내', pinned: true),
                inbox.notice('새로운 학습자료', read: true),
              ]),
            ),
            notificationRepositoryProvider.overrideWithValue(
              inbox.Private([inbox.personal('배지 획득')]),
            ),
            publicServiceUniversitiesProvider.overrideWith(
              (ref, owner) async => {'fixture'},
            ),
            creditBalanceProvider.overrideWith(
              (ref) async => CreditBalance.fromJson({
                'dto_version': 'credit-v1',
                'spendable': 2,
                'paid': 0,
                'free': 2,
                'other': 0,
              }),
            ),
          ],
        );
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light.copyWith(
                appBarTheme: AppTheme.light.appBarTheme.copyWith(
                  titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                      ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
                ),
                dialogTheme: AppTheme.light.dialogTheme.copyWith(
                  titleTextStyle: AppTheme.light.dialogTheme.titleTextStyle
                      ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
                  contentTextStyle: AppTheme.light.dialogTheme.contentTextStyle
                      ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
                ),
                textTheme: AppTheme.light.textTheme.apply(
                  fontFamily: render ? 'PreviewKorean' : null,
                ),
              ),
              builder: (context, child) =>
                  RepaintBoundary(key: frame, child: child!),
              home: page,
            ),
          ),
        );
        await t.pumpAndSettle();
        if (name == 'modal') {
          await t.tap(find.text('검수 모달 열기'));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
        if (render) {
          await t.runAsync(() async {
            final img =
                await (frame.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            final dir = Directory('/private/tmp/app90-phase4-renders')
              ..createSync(recursive: true);
            File('${dir.path}/$name-${size.$1.toInt()}-${size.$2.toInt()}x.png')
                .writeAsBytesSync(bytes!.buffer.asUint8List());
            img.dispose();
          });
        }
        if (name == 'notifications') {
          await t.tap(find.byKey(const ValueKey('filter-personal')));
          await t.pumpAndSettle();
          expect(find.text('나의 소식 배지 획득'), findsOneWidget);
          await t.tap(find.text('나의 알림 모두 읽음'));
          await t.pumpAndSettle();
          expect(find.text('나의 알림 모두 읽음'), findsNothing);
        }
        if (name == 'settings') {
          await t.ensureVisible(find.text('회원 탈퇴'));
          expect(find.text('회원 탈퇴').hitTestable(), findsOneWidget);
        }
        if (name == 'school') {
          await t.scrollUntilVisible(
            find.widgetWithText(FilledButton, '준비 중'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(
            t
                .widget<FilledButton>(find.widgetWithText(FilledButton, '준비 중'))
                .onPressed,
            isNull,
          );
        }
        if (name == 'pdf-error') {
          await t.tap(find.text('다시 시도'));
          await t.pumpAndSettle();
          expect(find.text('자료를 바로 열 수 없어요.'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        container.dispose();
        debugDisableShadows = true;
      });
    }
  }
}
