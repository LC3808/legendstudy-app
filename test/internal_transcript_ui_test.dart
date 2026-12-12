import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/device_transcript_ocr.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_capture_page.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';

final cells =
    ((jsonDecode(
              File('test/fixtures/transcript_ocr/vision-observed.json')
                  .readAsStringSync(),
            ) as Map)['cells']
            as List)
        .map(
          (e) => TranscriptCell(
            text: e['text'] as String,
            region: TranscriptRegion(
              page: 0,
              left: (e['left'] as num).toDouble(),
              top: (e['top'] as num).toDouble(),
              right: (e['right'] as num).toDouble(),
              bottom: (e['bottom'] as num).toDouble(),
            ),
            confidence: (e['confidence'] as num?)?.toDouble(),
          ),
        )
        .toList();

class FixtureReader extends DeviceTranscriptGeometryReader {
  @override
  Future<List<TranscriptGeometryPage>> readPages(List<Uint8List> pages) async =>
      [
        TranscriptGeometryPage(
          uprightBytes: pages.single,
          cells: cells,
          width: 1600,
          height: 1000,
          engineVersion: 'synthetic-geometry-test',
          confidenceScopes: const {},
        ),
      ];
}

void main() {
  final image = File('test/fixtures/transcript_ocr/synthetic-table.png')
      .readAsBytesSync();
  final row = const TranscriptTableParser()
      .parse(cells, scheme: 'rank9')
      .rows
      .first;
  final boundary = GlobalKey();
  setUpAll(() async {
    if (const bool.fromEnvironment('UI_RENDER')) {
      await (FontLoader('PreviewKorean')..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });
  Future<void> mount(WidgetTester t, Widget child, {double scale = 1}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light.copyWith(
            textTheme: AppTheme.light.textTheme.apply(
              fontFamily: 'PreviewKorean',
            ),
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle!
                  .copyWith(fontFamily: 'PreviewKorean'),
            ),
          ),
          builder: (context, w) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: RepaintBoundary(
            key: boundary,
            child: Scaffold(
              appBar: AppBar(
                toolbarHeight: 32,
                title: const Text('합성 검수 · 실제 학생 아님', style: AppTokens.caption),
              ),
              body: child,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await precacheImage(MemoryImage(image), boundary.currentContext!);
      await precacheImage(
        ResizeImage(MemoryImage(image), width: 500),
        boundary.currentContext!,
      );
    });
    await t.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester t, Finder finder) async {
    final scroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last;
    t.state<ScrollableState>(scroll).position.jumpTo(0);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(finder, 280, scrollable: scroll, maxScrolls: 60);
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
  }

  Future<void> capture(WidgetTester t, String name) async {
    if (!const bool.fromEnvironment('UI_RENDER')) return;
    await t.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await render.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      await File('wiki/assets/internal-lab-ui-quality/after/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      img.dispose();
    });
  }

  testWidgets(
    'batch recognition result has compact original and guarded apply',
    (t) async {
      var applies = 0;
      await mount(
        t,
        TranscriptCapturePage(
          owner: 'synthetic',
          enforceAuth: false,
          initialPages: [image],
          reader: FixtureReader(),
          onApplyBatch: (_, values) async {
            applies++;
            return true;
          },
        ),
      );
      await reveal(t, find.text('표 인식하기'));
      await t.tap(find.text('표 인식하기'));
      await t.pumpAndSettle();
      t
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await t.pumpAndSettle();
      expect(applies, 0);
      expect(find.text('3과목을 인식했어요'), findsOneWidget);
      await capture(t, 'transcript-result-batch');
      t.view.physicalSize = const Size(390, 900);
      await t.pumpAndSettle();
      await capture(t, 'transcript-result-390');
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('capture no automatic apply, same-term and original gates', (
    t,
  ) async {
    var applies = 0;
    await mount(
      t,
      TranscriptCapturePage(
        owner: 'synthetic',
        enforceAuth: false,
        initialPages: [image],
        reader: FixtureReader(),
        onApply: (_, values) async {
          applies++;
          return true;
        },
      ),
    );
    await capture(t, 'transcript-capture');
    await reveal(t, find.text('표 인식하기'));
    await t.tap(find.text('표 인식하기'));
    await t.pumpAndSettle();
    expect(applies, 0);
    t.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await t.pumpAndSettle();
    await capture(t, 'transcript-recognized');
    await reveal(t, find.text('1. 국어'));
    await t.tap(find.text('1. 국어'));
    await t.pumpAndSettle();
    await reveal(t, find.text('대조 완료'));
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, '대조 완료'))
          .onPressed,
      isNull,
    );
    await reveal(t, find.text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'));
    await t.tap(find.text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'));
    await t.pumpAndSettle();
    await reveal(t, find.text('대조 완료'));
    await t.tap(find.text('대조 완료'));
    await t.pumpAndSettle();
    expect(applies, 0);
    await reveal(t, find.text('확인한 과목 입력 · 학기 선택'));
    expect(
      t
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, '확인한 과목 입력 · 학기 선택'),
          )
          .onPressed,
      isNull,
    );
    await reveal(t, find.text('모든 페이지가 같은 학생·학기이며, 빠지거나 중복된 행이 없는지 확인했어요.'));
    await t.tap(find.text('모든 페이지가 같은 학생·학기이며, 빠지거나 중복된 행이 없는지 확인했어요.'));
    await t.pumpAndSettle();
    await reveal(t, find.text('확인한 과목 입력 · 학기 선택'));
    await t.tap(find.text('확인한 과목 입력 · 학기 선택'));
    await t.pumpAndSettle();
    expect(applies, 1);
    expect(find.text('성적 저장 완료'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'row original overlay and editing reset explicit confirmation at 200 percent',
    (t) async {
      await mount(
        t,
        TranscriptRowReviewPage(
          owner: 'synthetic',
          enforceAuth: false,
          row: row,
          pages: [image],
          pageRatios: const [1.6],
        ),
        scale: 2,
      );
      await capture(t, 'transcript-row-200');
      expect(find.byType(CustomPaint), findsWidgets);
      await reveal(t, find.text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'));
      await t.tap(find.text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'));
      await t.pumpAndSettle();
      await reveal(t, find.byKey(const ValueKey('transcript-rank_grade')));
      await t.enterText(
        find.byKey(const ValueKey('transcript-rank_grade')),
        'O',
      );
      await t.pumpAndSettle();
      await reveal(t, find.text('대조 완료'));
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '대조 완료'))
            .onPressed,
        isNull,
      );
      await reveal(t, find.text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'));
      await t.tap(find.text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'));
      await t.pumpAndSettle();
      await reveal(t, find.text('대조 완료'));
      await t.tap(find.text('대조 완료'));
      await t.pumpAndSettle();
      expect(find.textContaining('AMBIGUOUS:rank_grade'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
