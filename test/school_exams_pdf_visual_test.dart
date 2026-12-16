import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exams_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    final host =
        '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
    final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
    Pdfrx.pdfiumModulePath =
        Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
            .listSync(recursive: true)
            .whereType<File>()
            .lastWhere((f) => f.path.endsWith('/$host/$suffix'))
            .absolute
            .path;
    await pdfrxFlutterInitialize();
    if (const bool.fromEnvironment('UI_RENDER')) {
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
    }
  });
  testWidgets('real synthetic PDFs preview in existing native viewer', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final repo = SyntheticSchoolExamRepository();
    final record = (await repo.search({})).single;
    final files = await repo.read(record);
    final thumb = await t.runAsync(
      () => firstPagePreview(files.firstWhere((f) => f.isPdf)),
    );
    expect(thumb!.take(4), [137, 80, 78, 71]);
    final capture = GlobalKey();
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light.copyWith(
            textTheme: AppTheme.light.textTheme.apply(
              fontFamily: 'PreviewKorean',
            ),
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                  ?.copyWith(fontFamily: 'PreviewKorean'),
            ),
          ),
          home: RepaintBoundary(
            key: capture,
            child: SchoolExamReadPage(
              record: record,
              files: files,
              repository: repo,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> shot(String name) async {
      expect(t.takeException(), isNull);
      if (!const bool.fromEnvironment('UI_RENDER')) return;
      await t.runAsync(() async {
        RenderObject? boundary = t.renderObject(find.byType(Scaffold).last);
        while (boundary is! RenderRepaintBoundary) {
          boundary = boundary?.parent;
        }
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'wiki/assets/internal-lab-ui-quality/after/school-trackb-$name.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await shot('pdf-files');
    Future<void> waitForPdf() async {
      for (var i = 0; i < 20; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pumpAndSettle();
        final viewer = t.widget<PdfViewer>(find.byType(PdfViewer));
        if (viewer.controller!.isReady) break;
      }
      expect(
        t.widget<PdfViewer>(find.byType(PdfViewer)).controller!.isReady,
        isTrue,
      );
      // Raster jobs follow document attachment, so give them actual CPU time.
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await t.pumpAndSettle();
      }
    }

    await t.tap(find.text('미리보기').first);
    await t.pumpAndSettle();
    await waitForPdf();
    await shot('pdf-preview');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('미리보기').last);
    await t.pumpAndSettle();
    await waitForPdf();
    await shot('answers-preview');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
}
