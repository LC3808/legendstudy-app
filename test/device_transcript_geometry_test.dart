import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/features/internal_grades/device_transcript_ocr.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.legendstudy.app/answer-ocr');
  final image = Uint8List.fromList(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAIAAAA2iEnWAAAADklEQVR4nGP4DwYMKBQAvFgR71PJ/rgAAAAASUVORK5CYII=',
    ),
  );
  Map<String, dynamic> reply({int width = 2, int height = 3}) => {
    'engine': 'synthetic-mock-elements',
    'coordinateSpace': 'upright-png-top-left',
    'width': width,
    'height': height,
    'cells': [
      {
        'text': '70.2',
        'left': 0.1,
        'top': 0.2,
        'right': 0.5,
        'bottom': 0.4,
        'confidence': 0.8,
        'confidenceScope': 'line',
      },
    ],
  };
  test('local synthetic PDF rasterizes into bounded upright PNG', () async {
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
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
      reason: 'Use already-built local PDFium host asset',
    );
    Pdfrx.pdfiumModulePath = native.last.absolute.path;
    await pdfrxFlutterInitialize();
    final pages = await renderTranscriptPdf(
      await File('test/fixtures/transcript_ocr/synthetic-table.pdf')
          .readAsBytes(),
    );
    expect(pages, hasLength(1));
    final codec = await ui.instantiateImageCodec(pages.single);
    final frame = await codec.getNextFrame();
    expect(frame.image.width, 2500);
    expect(frame.image.height, inInclusiveRange(1562, 1563));
    expect(
      pages.single.length,
      lessThanOrEqualTo(DeviceTranscriptGeometryReader.maxPageBytes),
    );
    frame.image.dispose();
    codec.dispose();
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  test(
    'new bridge method returns observed box with page and confidence',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'recognizeTable');
            expect((call.arguments as Map)['bytes'], isA<Uint8List>());
            return reply();
          });
      final page = await DeviceTranscriptGeometryReader().readPage(
        image,
        page: 2,
      );
      expect(page.cells.single.text, '70.2');
      expect(page.cells.single.region.page, 2);
      expect(page.cells.single.region.top, .2);
      expect(page.confidenceScopes, {'line'});
      expect(page.uprightBytes.take(4), [137, 80, 78, 71]);
    },
  );
  test('explicit quarter turn rotates actual pixel dimensions', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => reply(width: 3, height: 2),
        );
    final page = await DeviceTranscriptGeometryReader().readPage(
      image,
      page: 0,
      quarterTurns: 1,
    );
    expect(page.width, 3);
    expect(page.height, 2);
  });
  test('invalid normalized region fails closed', () async {
    final r = reply();
    (r['cells'] as List).single['right'] = 1.1;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => r);
    await expectLater(
      DeviceTranscriptGeometryReader().readPage(image, page: 0),
      throwsFormatException,
    );
  });
  test('unknown confidence remains null', () async {
    final r = reply();
    (r['cells'] as List).single.remove('confidence');
    (r['cells'] as List).single.remove('confidenceScope');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => r);
    expect(
      (await DeviceTranscriptGeometryReader().readPage(
        image,
        page: 0,
      )).cells.single.confidence,
      isNull,
    );
  });
  test('dimension mismatch rejects geometry on wrong image', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => reply(width: 30));
    await expectLater(
      DeviceTranscriptGeometryReader().readPage(image, page: 0),
      throwsFormatException,
    );
  });
  test('aggregate pages reject before any platform recognition', () async {
    var calls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async {
          calls++;
          return reply();
        });
    await expectLater(
      DeviceTranscriptGeometryReader().readPages(List.filled(21, image)),
      throwsFormatException,
    );
    await expectLater(
      DeviceTranscriptGeometryReader().readPages([Uint8List(83886081)]),
      throwsFormatException,
    );
    expect(calls, 0);
  });
  test('bad PDF magic rejected without renderer', () async {
    await expectLater(renderTranscriptPdf(image), throwsFormatException);
  });
}
