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
  testWidgets('real PDF page renders inside the existing viewer', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    // flutter_tester does not expose native asset lookup to PDFium's worker.
    // Reuse the dependency's already-built host library; no download or fake PDF engine.
    final host =
        '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
    final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
    final native = Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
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
            (_) async =>
                File('test/fixtures/app90_visual.pdf').readAsBytesSync(),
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
                title: '합성 검수 · 영어 문제',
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
    for (var i = 0; i < 30; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PdfViewer), findsOneWidget);
    expect(find.text('자료를 바로 열 수 없어요.'), findsNothing);
    final viewer = t.widget<PdfViewer>(find.byType(PdfViewer));
    final document = viewer.documentRef.resolveListenable().document;
    expect(document?.pages.length, 1);
    expect(t.takeException(), isNull);
    if (render) {
      await t.runAsync(() async {
        final img =
            await (frame.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory('/private/tmp/app90-phase4-renders')
            .createSync(recursive: true);
        File('/private/tmp/app90-phase4-renders/pdf-390-1x.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        img.dispose();
      });
    }
    await t.pumpWidget(const SizedBox());
  });
}
