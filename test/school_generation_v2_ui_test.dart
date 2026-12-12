import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/school_exams/school_generation_page.dart';
import 'package:legendstudy_app/features/school_exams/school_generation_repository.dart';

import 'school_generation_ui_test.dart' show FakeGeneration;

Map<String, dynamic> v2Fixture() => jsonDecode(
  File('test/fixtures/school_generation_v2_review.json').readAsStringSync(),
) as Map<String, dynamic>;

class MultiFake extends FakeGeneration {
  MultiFake() {
    f
      ..clear()
      ..addAll(v2Fixture());
  }
  @override
  bool get multiSubject => true;
}

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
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
    if (render) {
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
  test(
    'V2 HTTP endpoint and authored validation remain distinct from model PASS',
    () async {
      final fixture = v2Fixture();
      final calls = <String>[];
      final repo = ReviewSchoolGenerationRepository(
        'http://localhost:8765',
        multiSubject: true,
        transport: MockClient((r) async {
          calls.add(r.url.path);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode(
                r.url.path.endsWith('/catalog')
                    ? fixture['catalog']
                    : fixture['result'],
              ),
            ),
            200,
          );
        }),
      );
      expect((await repo.sources()).length, 5);
      final result = await repo.result(
        (fixture['result'] as Map)['generation_id'] as String,
      );
      expect(result.question.file.pageCount, 1);
      expect(result.items.length, 2);
      expect(
        calls.every((p) => p.startsWith('/school-generation/v2/')),
        isTrue,
      );
      final forged =
          jsonDecode(jsonEncode(fixture['result'])) as Map<String, dynamic>;
      (forged['validation'] as Map)['model_semantic'] = 'passed';
      expect(() => decodeSchoolGenerationResult(forged), throwsFormatException);
      repo.dispose();
    },
  );
  for (final scale in [1.0, 2.0]) {
    testWidgets('five subject selection and Korean math A4 at $scale', (
      t,
    ) async {
      final repo = MultiFake();
      t.view.physicalSize = const Size(360, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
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
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: SchoolGenerationPage(repository: repo),
        ),
      );
      await t.pumpAndSettle();
      Future<void> reach(Finder f) async {
        await t.scrollUntilVisible(
          f,
          250,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 80,
        );
        await t.ensureVisible(f);
        await t.pumpAndSettle();
      }

      Future<void> shot(String name) async {
        expect(t.takeException(), isNull);
        if (!render) return;
        await t.runAsync(() async {
          RenderObject? b = t.renderObject(find.byType(Scaffold).last);
          while (b is! RenderRepaintBoundary) {
            b = b?.parent;
          }
          final img = await b.toImage(pixelRatio: 2);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'wiki/assets/official-data-20261212/ai-$name-${scale == 1 ? '360' : '200'}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          img.dispose();
        });
      }

      await shot('subject-select');
      final math = find.widgetWithText(CheckboxListTile, '3번 · 수학');
      await reach(math);
      await t.tap(math);
      await t.pumpAndSettle();
      final create = find.widgetWithText(FilledButton, '합성 응용 문제 생성');
      await reach(create);
      expect(find.textContaining('실제 AI 생성·독립 모델 의미 검증'), findsOneWidget);
      await t.tap(create);
      await t.pumpAndSettle();
      expect(repo.requests.single['count'], 2);
      expect(repo.requests.single['scope'], 'authored_subject');
      expect((repo.requests.single['sources'] as List).length, 1);
      expect(find.text('검수용 PDF 준비 완료'), findsOneWidget);
      expect(find.text('정답·해설 확인 완료'), findsNothing);
      await shot('subject-result');
      if (scale == 1) {
        final preview = find.widgetWithText(OutlinedButton, '미리보기').first;
        await reach(preview);
        await t.tap(preview);
        await t.pumpAndSettle();
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
          await t.pumpAndSettle();
        }
        expect(find.byType(PdfViewer), findsOneWidget);
        await shot('korean-math-pdf');
      }
      expect(t.takeException(), isNull);
    });
  }
}
