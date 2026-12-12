import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/device_transcript_ocr.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_capture_page.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';

final boundary = GlobalKey();
Uint8List image() =>
    File('test/fixtures/transcript_ocr/synthetic-table.png').readAsBytesSync();

class BatchReader extends DeviceTranscriptGeometryReader {
  BatchReader({this.uncertain = false});
  final bool uncertain;
  bool fail = false;
  @override
  Future<List<TranscriptGeometryPage>> readPages(List<Uint8List> pages) async {
    if (fail) throw const FormatException('SYNTHETIC_FAILURE');
    return [
      for (var i = 0; i < pages.length; i++)
        TranscriptGeometryPage(
          uprightBytes: pages[i],
          width: 1,
          height: 1,
          engineVersion: 'synthetic-batch-v1',
          confidenceScopes: const {},
          cells: [
            for (final cell in <(String, double, double)>[
              ('과목', .05, .1),
              ('학점', .4, .1),
              ('등급', .7, .1),
              ('합성 과목 ${i + 1}', .05, .2),
              ('3', .4, .2),
              (uncertain ? 'O' : '2', .7, .2),
            ])
              TranscriptCell(
                text: cell.$1,
                region: TranscriptRegion(
                  page: i,
                  left: cell.$2,
                  top: cell.$3,
                  right: cell.$2 + .2,
                  bottom: cell.$3 + .04,
                ),
              ),
          ],
        ),
    ];
  }
}

Future<void> reveal(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

const confirm = '같은 학생·학기이며, 빠지거나 중복된 과목이 없어요.';
const save = '전체 성적 입력 · 학기 확인';
Future<void> recognize(WidgetTester t) async {
  if (find.text('인식 설정').evaluate().isNotEmpty) {
    t.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await t.pumpAndSettle();
    await reveal(t, find.text('인식 설정'));
    await t.tap(find.text('인식 설정'));
    await t.pumpAndSettle();
  }
  await reveal(t, find.text('표 인식하기'));
  await t.tap(find.text('표 인식하기'));
  await t.pumpAndSettle();
}

Future<void> mount(WidgetTester t, TranscriptCapturePage page) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light.copyWith(
          appBarTheme: AppTheme.light.appBarTheme.copyWith(
            titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle!.copyWith(
              fontFamily: 'PreviewKorean',
            ),
          ),
          textTheme: AppTheme.light.textTheme.apply(
            fontFamily: 'PreviewKorean',
          ),
        ),
        home: RepaintBoundary(key: boundary, child: page),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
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
  testWidgets('identical source pages are deduplicated before recognition', (
    t,
  ) async {
    List<Map<String, dynamic>>? result;
    await mount(
      t,
      TranscriptCapturePage(
        owner: 'synthetic',
        enforceAuth: false,
        initialPages: [image(), image()],
        reader: BatchReader(),
        onApplyBatch: (_, v) async {
          result = v;
          return true;
        },
      ),
    );
    await recognize(t);
    await reveal(t, find.text(confirm));
    await t.tap(find.text(confirm));
    await t.pumpAndSettle();
    await reveal(t, find.text(save));
    await t.tap(find.text(save));
    await t.pumpAndSettle();
    expect(result, hasLength(1));
  });
  testWidgets(
    'multipage typed batch needs one global confirmation and one callback, no individual row review',
    (t) async {
      final calls = <List<Map<String, dynamic>>>[];
      await mount(
        t,
        TranscriptCapturePage(
          owner: 'synthetic',
          enforceAuth: false,
          initialPages: [
            image(),
            File('test/fixtures/transcript_ocr/composite-synthetic-table.png')
                .readAsBytesSync(),
          ],
          reader: BatchReader(),
          onApplyBatch: (_, v) async {
            calls.add(v);
            return true;
          },
        ),
      );
      await recognize(t);
      expect(calls, isEmpty);
      if (const bool.fromEnvironment('UI_RENDER')) {
        await reveal(t, find.text(confirm));
        await t.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('/private/tmp/legendstudy-ocr-batch.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
      await reveal(t, find.text(save));
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, save))
            .onPressed,
        isNull,
      );
      await reveal(t, find.text(confirm));
      await t.tap(find.text(confirm));
      await t.pumpAndSettle();
      await reveal(t, find.text(save));
      await t.tap(find.text(save));
      await t.pumpAndSettle();
      expect(calls, hasLength(1));
      expect(calls.single, hasLength(2));
      final provenance = calls.single.first['ocr_provenance'] as Map;
      expect(provenance.keys.toSet(), {
        'source_sha256',
        'source_row',
        'engine_version',
        'user_confirmed',
      });
      expect(provenance['source_sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(provenance['user_confirmed'], true);
      expect(calls.single.first.containsKey('source'), false);
      expect(find.text('전체 성적 저장 완료'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'failed atomic save keeps typed draft and retries same provenance',
    (t) async {
      final calls = <List<Map<String, dynamic>>>[];
      await mount(
        t,
        TranscriptCapturePage(
          owner: 'synthetic',
          enforceAuth: false,
          initialPages: [image()],
          reader: BatchReader(),
          onApplyBatch: (_, v) async {
            calls.add(v);
            if (calls.length == 1) throw StateError('offline');
            return true;
          },
        ),
      );
      await recognize(t);
      await reveal(t, find.text(confirm));
      await t.tap(find.text(confirm));
      await t.pumpAndSettle();
      await reveal(t, find.text(save));
      await t.tap(find.text(save));
      await t.pumpAndSettle();
      expect(calls, hasLength(1));
      await reveal(t, find.text(save));
      await t.tap(find.text(save));
      await t.pumpAndSettle();
      expect(calls, hasLength(2));
      expect(calls[0], calls[1]);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('global confirmation cannot bypass ambiguous cell', (t) async {
    var calls = 0;
    await mount(
      t,
      TranscriptCapturePage(
        owner: 'synthetic',
        enforceAuth: false,
        initialPages: [image()],
        reader: BatchReader(uncertain: true),
        onApplyBatch: (_, v) async {
          calls++;
          return true;
        },
      ),
    );
    await recognize(t);
    await reveal(t, find.text(confirm));
    await t.tap(find.text(confirm));
    await t.pumpAndSettle();
    await reveal(t, find.text(save));
    expect(
      t.widget<FilledButton>(find.widgetWithText(FilledButton, save)).onPressed,
      isNull,
    );
    expect(calls, 0);
  });
  testWidgets('recognition retry failure keeps previous table', (t) async {
    final reader = BatchReader();
    await mount(
      t,
      TranscriptCapturePage(
        owner: 'synthetic',
        enforceAuth: false,
        initialPages: [image()],
        reader: reader,
        onApplyBatch: (_, v) async => false,
      ),
    );
    await recognize(t);
    reader.fail = true;
    await recognize(t);
    await reveal(t, find.text('1. 합성 과목 1'));
    expect(find.text('1. 합성 과목 1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
