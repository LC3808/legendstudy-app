import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/lab_presentation.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exams_page.dart';

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
  setUpAll(() async {
    if (!render) return;
    for (final family in ['Roboto', 'PreviewKorean']) {
      await (FontLoader(family)..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final variant in [
    (name: '360', width: 360.0, scale: 1.0, inset: 0.0),
    (name: '390', width: 390.0, scale: 1.0, inset: 0.0),
    (name: '360-200', width: 360.0, scale: 2.0, inset: 0.0),
    (name: '360-keyboard', width: 360.0, scale: 1.0, inset: 280.0),
  ]) {
    testWidgets(
      'school consumer layout ${variant.name} preserves filters documents and consent',
      (t) async {
        t.view.physicalSize = Size(variant.width, 900);
        t.view.devicePixelRatio = 1;
        t.view.viewInsets = FakeViewPadding(bottom: variant.inset);
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetViewInsets);
        final repo = SyntheticSchoolExamRepository();
        final record = (await repo.search({})).single;
        final files = await repo.read(record);
        await repo.submit(
          SchoolExamDraft(
            metadata: {
              'office_code': 'SYNTH',
              'school_code': '001',
              'school_name': '합성 검수학교',
              'academic_year': 2026,
              'grade': 1,
              'semester': 1,
              'exam_type': 'midterm',
              'exam_name': '합성 업로드 · 검수 대기',
              'subject': '수학',
              'curriculum': '2022',
            },
            files: [files.first],
          ),
        );
        final boundary = GlobalKey();
        Future<void> mount(Widget page) async {
          await t.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                key: UniqueKey(),
                theme: AppTheme.light.copyWith(
                  textTheme: AppTheme.light.textTheme.apply(
                    fontFamily: render ? 'PreviewKorean' : null,
                  ),
                  appBarTheme: AppTheme.light.appBarTheme.copyWith(
                    titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                        ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
                  ),
                ),
                builder: (c, w) => MediaQuery(
                  data: MediaQuery.of(c)
                      .copyWith(textScaler: TextScaler.linear(variant.scale)),
                  child: w!,
                ),
                home: RepaintBoundary(key: boundary, child: page),
              ),
            ),
          );
          await t.pumpAndSettle();
        }

        Future<void> reach(Finder f, {double delta = 250}) async {
          await t.scrollUntilVisible(
            f,
            delta,
            scrollable: find.byType(Scrollable).first,
            maxScrolls: 80,
          );
          await t.ensureVisible(f);
          await t.pumpAndSettle();
        }

        Future<void> shot(String screen) async {
          expect(t.takeException(), isNull);
          if (!render) return;
          await t.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final directory = Directory(
              '/private/tmp/legendstudy-app94-render',
            );
            await directory.create(recursive: true);
            await File('${directory.path}/school-$screen-${variant.name}.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await mount(SchoolExamsPage(repository: repo));
        if (variant.inset > 0) {
          await t.enterText(find.byType(TextField).first, '합성 검수학교');
          await t.pumpAndSettle();
          expect(
            t.getRect(find.byType(TextField).first).bottom,
            lessThan(900 - variant.inset),
          );
        }
        await shot('search');
        if (variant.inset == 0) {
          await reach(find.textContaining('합성 중간고사'));
          expect(t.takeException(), isNull);
          await mount(
            SchoolExamReadPage(record: record, files: files, repository: repo),
          );
          await shot('detail');
          expect(find.text('무료'), findsOneWidget);
          expect(find.text('검수 완료'), findsOneWidget);
          final preview = find.widgetWithText(OutlinedButton, '미리보기').first;
          final download = find.widgetWithText(FilledButton, '다운로드').first;
          await reach(download);
          final a = t.getRect(preview), b = t.getRect(download);
          expect(a.height, greaterThanOrEqualTo(LabSpace.minimumButton));
          expect(b.height, greaterThanOrEqualTo(LabSpace.primaryButton));
          expect(
            variant.scale > 1.4 ? b.top - a.bottom : b.left - a.right,
            greaterThanOrEqualTo(LabSpace.button),
          );
        }
        await mount(
          ExamSetup(
            SchoolExamRecord({'exam_name': '중간고사', 'subject': '수학'}),
            repo,
          ),
        );
        expect(find.text('수업 자료 추가 (선택)'), findsOneWidget);
        await shot('lesson-combined');
        await reach(find.text('10문항'));
        expect(
          t
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '10문항'))
              .selected,
          isTrue,
        );
        expect(find.text('실전'), findsOneWidget);
        expect(find.text('원본 시험 전체'), findsOneWidget);
        await shot('generation');
        await mount(ExamSetup(null, repo));
        expect(find.text('수업 자료 추가'), findsOneWidget);
        expect(find.text('사진 촬영'), findsOneWidget);
        await shot('lesson-only');
        SchoolExamDraft(
          metadata: {
            'subject': '수학',
            'kinds': ['print'],
          },
          role: 'lesson',
          files: [files.first],
        ).validate();
        await mount(SchoolExamUploadPage(repository: repo));
        final examName = find.ancestor(
          of: find.byWidgetPredicate(
            (w) => w is TextField && w.decoration?.labelText == '시험명',
          ),
          matching: find.byType(TextFormField),
        );
        if (variant.inset > 0) {
          await reach(examName);
          await t.enterText(examName, '합성 2학기 중간고사');
          await t.pumpAndSettle();
          expect(
            t.getRect(examName).bottom,
            lessThanOrEqualTo(900 - variant.inset),
          );
        }
        await shot('upload');
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        await reach(find.byType(CheckboxListTile));
        expect(
          t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
          isFalse,
        );
        expect(find.textContaining('공개 전 별도 검수'), findsOneWidget);
        await reach(find.widgetWithText(FilledButton, '비공개 업로드'));
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, '비공개 업로드'),
              )
              .onPressed,
          isNull,
        );
        if (variant.inset == 0) {
          await mount(SchoolExamsPage(repository: repo, uploadsOnly: true));
          expect(find.text('파일·개인정보 확인 대기'), findsOneWidget);
          await shot('status');
        }
        expect(t.takeException(), isNull);
      },
    );
  }
}
