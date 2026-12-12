import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/features/internal_grades/device_transcript_ocr.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';

class ScanReader extends DeviceTranscriptGeometryReader {
  int calls = 0;
  @override
  Future<TranscriptGeometryPage> readPage(
    Uint8List bytes, {
    required int page,
    int quarterTurns = 0,
  }) async {
    calls++;
    return TranscriptGeometryPage(
      uprightBytes: bytes,
      cells: const [],
      width: 2500,
      height: 1563,
      engineVersion: 'synthetic-scan',
      confidenceScopes: const {},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    final host =
        '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
    final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
    final native = Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('/$host/$suffix'))
        .toList();
    Pdfrx.pdfiumModulePath = native.last.absolute.path;
    await pdfrxFlutterInitialize();
  });
  test(
    'distribution is typed, bounded, immutable and never fills absent bins',
    () {
      TranscriptTableRow draft(String raw, {String scheme = 'rank5'}) =>
          TranscriptTableRow(
            scheme: scheme,
            fields: const {},
            source: const [],
          ).withEdits({
            'subject_name': '합성국어',
            'achievement_distribution': raw,
          });
      final row = draft('A(40.1%) B:59.9');
      expect(row.unresolved, isEmpty);
      final distribution =
          row.toGradeValues(confirmed: true)['achievement_distribution'] as Map;
      expect(distribution, {'A': 40.1, 'B': 59.9});
      expect(() => distribution['C'] = 0, throwsUnsupportedError);
      expect(draft('A:40 A:60').unresolved, isNotEmpty);
      expect(draft('A:40.12 B:59.88').unresolved, isNotEmpty);
      expect(draft('A:40 B:50', scheme: 'rank9').unresolved, isNotEmpty);
      expect(draft('A:40 B:60 이상').unresolved, isNotEmpty);
    },
  );
  test(
    'glyph rectangles preserve punctuation and convert bottom-left coordinates',
    () {
      const text = '95/78.1(12.4)';
      final raw = PdfPageRawText(
        text,
        List.generate(
          text.length,
          (i) => PdfRect(10 + i * 5, 90, 15 + i * 5, 80),
        ),
      );
      final cells = transcriptPdfTextCells(
        raw,
        page: 1,
        width: 200,
        height: 100,
      );
      expect(cells.single.text, text);
      expect(cells.single.region.top, .1);
      expect(cells.single.region.bottom, .2);
      expect(cells.single.region.page, 1);
    },
  );
  test(
    'malformed glyph lengths and bounds use fallback, never invented boxes',
    () {
      expect(
        transcriptPdfTextCells(
          PdfPageRawText('a', []),
          page: 0,
          width: 100,
          height: 100,
        ),
        isEmpty,
      );
      expect(
        transcriptPdfTextCells(
          PdfPageRawText('a', [const PdfRect(-5, 20, 10, 10)]),
          page: 0,
          width: 100,
          height: 100,
        ),
        isEmpty,
      );
    },
  );
  test('digital multipage table extracts without any OCR call', () async {
    final reader = ScanReader();
    final pages = await readTranscriptPdf(
      await File('test/fixtures/transcript_ocr/digital-synthetic-table.pdf')
          .readAsBytes(),
      reader: reader,
    );
    expect(pages, hasLength(2));
    expect(reader.calls, 0);
    expect(pages.every((p) => p.engineVersion == 'pdfrx-glyph-table-v1'), true);
    final table = const TranscriptTableParser().parse(
      pages.expand((p) => p.cells).toList(),
      scheme: 'rank5',
    );
    expect(table.rows, hasLength(2));
    expect(table.rows.every((r) => r.unresolved.isEmpty), true);
    expect(table.rows.first.toGradeValues(confirmed: true)['rank_grade'], 2);
  });
  test('scanned PDF uses local OCR fallback', () async {
    final reader = ScanReader();
    final pages = await readTranscriptPdf(
      await File('test/fixtures/transcript_ocr/synthetic-table.pdf')
          .readAsBytes(),
      reader: reader,
    );
    expect(reader.calls, 1);
    expect(pages.single.engineVersion, 'synthetic-scan');
  });
}
