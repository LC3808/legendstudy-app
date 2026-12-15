import 'package:legendstudy_app/features/wrong_notes/wrong_note_host.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_notes.dart';

import 'dart:io';
import 'dart:ffi' show Abi;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/resources/data/ephemeral_pdf_loader.dart';
import 'package:legendstudy_app/features/resources/domain/content_resource.dart';
import 'package:legendstudy_app/features/resources/presentation/pdf_viewer_page.dart';

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
  setUpAll(() async {
    if (render) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      await (FontLoader('PreviewKorean')..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
    }
  });
  // Use one PDFium worker per public document in flutter_tester.
  final root = Platform.environment['APP92_PAPER_DIR'];
  final paper = Platform.environment['APP92_PAPER'] ?? 'fixture';
  for (final (file, key, resource, variant, title, number, page) in [
    ('fixture', '', '', '', '합성 검수 · 영어 문제', 0, 1),
    if (root != null) ...[
      (
        'eco',
        '009bc384-e241-57be-a64f-f9d23fb72ae3',
        '0b6233c5-2ec9-5fc4-b2cf-2f2c2dda1268',
        '공통',
        '경제',
        1,
        1,
      ),
      (
        'eco',
        '009bc384-e241-57be-a64f-f9d23fb72ae3',
        '0b6233c5-2ec9-5fc4-b2cf-2f2c2dda1268',
        '공통',
        '경제',
        2,
        1,
      ),
      (
        'eco',
        '009bc384-e241-57be-a64f-f9d23fb72ae3',
        '0b6233c5-2ec9-5fc4-b2cf-2f2c2dda1268',
        '공통',
        '경제',
        12,
        3,
      ),
      (
        'kor',
        'c71f4d87-36a9-5928-828d-8e658109daa6',
        '24637b2e-4768-5b45-91cf-6b9d0ae4360a',
        '언어와 매체 · 공통',
        '국어(언매)',
        35,
        13,
      ),
      (
        'soc',
        '6749fcb9-6fa3-5a3b-9741-b1c8e4b3b679',
        'b69613e5-d099-5c23-8722-2e828ce8d405',
        '공통',
        '통합사회',
        22,
        6,
      ),
      (
        'kor',
        'c71f4d87-36a9-5928-828d-8e658109daa6',
        '24637b2e-4768-5b45-91cf-6b9d0ae4360a',
        '언어와 매체 · 공통',
        '국어(언매)',
        40,
        15,
      ),
      (
        'soc',
        '6749fcb9-6fa3-5a3b-9741-b1c8e4b3b679',
        'b69613e5-d099-5c23-8722-2e828ce8d405',
        '공통',
        '통합사회',
        4,
        1,
      ),
      (
        'math',
        '1f46111f-cec4-5ec3-9463-16aedefc06c3',
        'eba1473e-1a13-5f7b-b3e1-6a56a853363e',
        '미적분 · 홀수형',
        '미적분',
        23,
        9,
      ),
      (
        'history',
        '033cd045-f812-5337-a409-12f51c19912e',
        'f8d7e7d3-6c0e-5f35-978f-4bad5db4cdcd',
        '공통',
        '한국사',
        12,
        3,
      ),
    ],
  ]) {
    if (file != paper) {
      continue;
    }
    testWidgets('real PDF page renders inside the existing viewer $file $number', (
      t,
    ) async {
      final note = WrongNote.fromJson({
        'key_id': key,
        'number': number,
        'variant': variant,
        'exam_subject_id': 'fixture',
        'answered_wrong_count': 1,
        'unanswered_count': 0,
        'review_revision': 0,
      });
      final hint = paperPage(note, resource);
      if (number != 0) {
        expect(hint?.$2, page);
      }

      final width = double.parse(Platform.environment['APP92_WIDTH'] ?? '390');
      t.view.physicalSize = Size(width, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
      // flutter_tester does not expose native asset lookup to PDFium's worker.
      // Reuse the dependency's already-built host library; no download or fake PDF engine.
      final host =
          '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
      final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
      final native =
          Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('/$host/$suffix'))
              .toList();
      expect(
        native,
        isNotEmpty,
        reason: 'PDFium host asset must be built before the viewer smoke test',
      );
      Pdfrx.pdfiumModulePath = native.last.absolute.path;
      await t.runAsync(() async {
        await pdfrxFlutterInitialize().timeout(const Duration(seconds: 15));
      });
      final frame = GlobalKey();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            ephemeralPdfLoaderProvider.overrideWithValue(
              (_) async => File(
                number == 0
                    ? 'test/fixtures/app90_visual.pdf'
                    : '$root/$file.pdf',
              ).readAsBytesSync(),
            ),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light.copyWith(
              appBarTheme: AppTheme.light.appBarTheme.copyWith(
                titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                    ?.copyWith(fontFamily: render ? 'PreviewKorean' : null),
              ),
            ),
            home: RepaintBoundary(
              key: frame,
              child: PdfViewerPage(
                args: PdfViewerRouteArgs(
                  title: number == 0 ? title : '$title · $number번',
                  pageHint: hint,
                  ephemeral: true,
                  delivery: ResourceDelivery(
                    kind: ResourceDeliveryKind.externalFile,
                    uri: Uri.parse('https://files.example.test/fixture.pdf'),
                    sourceFallback: null,
                    label: '문제 보기',
                    description: '합성 PDF',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 600; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump(const Duration(milliseconds: 100));
        if (i >= 29 &&
            find.byType(PdfViewer).evaluate().isNotEmpty &&
            t
                    .widget<PdfViewer>(find.byType(PdfViewer))
                    .documentRef
                    .resolveListenable()
                    .document !=
                null) {
          break;
        }
      }
      expect(find.byType(PdfViewer), findsOneWidget);
      expect(find.text('자료를 바로 열 수 없어요.'), findsNothing);
      final viewer = t.widget<PdfViewer>(find.byType(PdfViewer));
      final document = viewer.documentRef.resolveListenable().document;
      expect(viewer.initialPageNumber, page);
      expect(
        document?.pages.length,
        number == 0 ? equals(1) : greaterThanOrEqualTo(page),
      );
      expect(t.takeException(), isNull);
      if (render) {
        // The document can be ready while the first visible tiles are blank.
        var painted = false;
        for (var i = 0; i < 750 && !painted; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await t.pump(const Duration(milliseconds: 100));
          if (i % 5 != 4 || number == 0 && i < 19) {
            continue;
          }
          await t.runAsync(() async {
            final img =
                await (frame.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage();
            final pixels = await img.toByteData();
            var ink = 0;
            for (var y = file == 'soc' && page == 6 ? 410 : 260; y < 620; y++) {
              for (var x = 32; x < img.width - 32; x++) {
                if (pixels!.getUint8(4 * (y * img.width + x)) < 180) {
                  ink++;
                }
              }
            }
            painted = number == 0 || ink > 1500;
            img.dispose();
          });
        }
        expect(painted, isTrue);
        await t.runAsync(() async {
          final img =
              await (frame.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory('/private/tmp/app90-phase4-renders')
              .createSync(recursive: true);
          File(
            number == 0
                ? '/private/tmp/app90-phase4-renders/pdf-390-1x.png'
                : '$root/viewer-$file-$number-${width.toInt()}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          img.dispose();
        });
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}
