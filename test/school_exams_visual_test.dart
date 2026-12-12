import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exams_page.dart';

void main() {
  setUpAll(() async {
    if (const bool.fromEnvironment('UI_RENDER')) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      for (final family in ['Roboto', 'PreviewKorean']) {
        await (FontLoader(family)..addFont(
              File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                  .readAsBytes()
                  .then(ByteData.sublistView),
            ))
            .load();
      }
    }
  });
  Future<void> capture(WidgetTester t, Finder finder, String name) async {
    if (!const bool.fromEnvironment('UI_RENDER')) {
      await expectLater(
        finder,
        matchesGoldenFile('goldens/internal_lab/$name.png'),
      );
      return;
    }
    await t.runAsync(() async {
      RenderObject? object = t.renderObject(finder);
      while (object is! RenderRepaintBoundary) {
        object = object?.parent;
      }
      final image = await object.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('wiki/assets/internal-lab-ui-quality/after');
      await dir.create(recursive: true);
      await File('${dir.path}/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets('actual synthetic search read upload status review screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = SyntheticSchoolExamRepository();
    // Real decoded image bytes, explicitly synthetic and private fixture domain.
    final png = Uint8List.fromList(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAIAAAAlC+aJAAAAeklEQVR4nO3PUQkAIBTAwFfGZMa3hCH8OITBAtxm7fN1wwUNaEEDWtCAFjSgBQ1oQQNa0IAWNKAFDWhBA1rQgBY0oAUNaEEDWtCAFjSgBQ1oQQNa0IAWNKAFDWhBA1rQgBY0oAUNaEEDWtCAFjSgBQ1oQQNa0IAWPHYBmGYxWlLxJbIAAAAASUVORK5CYII=',
      ),
    );
    repo.files['fixture-public'] = [
      SchoolExamFile('합성 검수 이미지.png', png, 'image/png', 1),
    ];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light.copyWith(
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                  ?.copyWith(
                    fontFamily: const bool.fromEnvironment('UI_RENDER')
                        ? 'PreviewKorean'
                        : null,
                  ),
            ),
            textTheme: AppTheme.light.textTheme.apply(
              fontFamily: const bool.fromEnvironment('UI_RENDER')
                  ? 'PreviewKorean'
                  : null,
            ),
          ),
          home: RepaintBoundary(
            key: const Key('capture'),
            child: SchoolExamsPage(repository: repo),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture(
      tester,
      find.byKey(const Key('capture')),
      'school-trackb-search',
    );
    await tester.ensureVisible(find.textContaining('합성 중간고사'));
    await tester.tap(find.textContaining('합성 중간고사'));
    await tester.pumpAndSettle();
    expect(find.textContaining('합성 검수 이미지.png'), findsOneWidget);
    await tester.tap(find.text('미리보기'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('시험지 업로드'));
    await tester.tap(find.text('시험지 업로드'));
    await tester.pumpAndSettle();
    await capture(tester, find.byType(Scaffold).last, 'school-trackb-upload');
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light.copyWith(
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle
                  ?.copyWith(
                    fontFamily: const bool.fromEnvironment('UI_RENDER')
                        ? 'PreviewKorean'
                        : null,
                  ),
            ),
            textTheme: AppTheme.light.textTheme.apply(
              fontFamily: const bool.fromEnvironment('UI_RENDER')
                  ? 'PreviewKorean'
                  : null,
            ),
          ),
          key: const Key('statusApp'),
          home: RepaintBoundary(
            key: const Key('status'),
            child: SchoolExamsPage(repository: repo, uploadsOnly: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture(
      tester,
      find.byKey(const Key('status')),
      'school-trackb-status',
    );
  });
}
