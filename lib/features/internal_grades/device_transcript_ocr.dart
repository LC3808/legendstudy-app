import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';

import '../essay/answer_ocr.dart';
import 'transcript_draft.dart';
import 'transcript_table.dart';

/// Kept for older transcript callers; no semantic change to essay text OCR.
TranscriptRecognitionAdapter deviceTranscriptOcr() =>
    DeviceTranscriptRecognitionAdapter(
      readPage: (bytes) =>
          AnswerOcrEngine().recognize(Uint8List.fromList(bytes)),
    );

class TranscriptGeometryPage {
  const TranscriptGeometryPage({
    required this.uprightBytes,
    required this.cells,
    required this.width,
    required this.height,
    required this.engineVersion,
    required this.confidenceScopes,
  });

  /// Render THIS image behind coordinate overlays, never the original EXIF file.
  final Uint8List uprightBytes;
  final List<TranscriptCell> cells;
  final int width, height;
  final String engineVersion;

  /// iOS Vision supplies line confidence, ML Kit element confidence. Not comparable.
  final Set<String> confidenceScopes;
}

class DeviceTranscriptGeometryReader {
  DeviceTranscriptGeometryReader({MethodChannel? channel})
    : channel = channel ?? AnswerOcrEngine.channel;
  final MethodChannel channel;
  static const maxPageBytes = 20971520, maxTotalBytes = 83886080, maxPages = 20;

  Future<List<TranscriptGeometryPage>> readPages(List<Uint8List> pages) async {
    if (pages.isEmpty ||
        pages.length > maxPages ||
        pages.fold<int>(0, (sum, p) => sum + p.length) > maxTotalBytes) {
      throw const FormatException('TRANSCRIPT_BATCH_LIMIT');
    }
    final output = <TranscriptGeometryPage>[];
    var normalizedTotal = 0;
    for (var i = 0; i < pages.length; i++) {
      final page = await readPage(pages[i], page: i);
      normalizedTotal += page.uprightBytes.length;
      if (normalizedTotal > maxTotalBytes) {
        throw const FormatException('TRANSCRIPT_BATCH_LIMIT');
      }
      output.add(page);
    }
    return output;
  }

  Future<TranscriptGeometryPage> readPage(
    Uint8List bytes, {
    required int page,
    int quarterTurns = 0,
  }) async {
    if (page < 0 ||
        page >= maxPages ||
        bytes.isEmpty ||
        bytes.length > maxPageBytes) {
      throw const FormatException('TRANSCRIPT_IMAGE_LIMIT');
    }
    final normalized = await normalizeTranscriptImage(
      bytes,
      quarterTurns: quarterTurns,
    );
    final response = await channel.invokeMapMethod<String, dynamic>(
      'recognizeTable',
      {'bytes': normalized.bytes},
    );
    if (response == null ||
        response['coordinateSpace'] != 'upright-png-top-left' ||
        response['width'] != normalized.width ||
        response['height'] != normalized.height ||
        response['engine'] is! String ||
        response['cells'] is! List) {
      throw const FormatException('OCR_GEOMETRY_CONTRACT');
    }
    final raw = response['cells'] as List;
    if (raw.length > 10000) throw const FormatException('OCR_CELL_LIMIT');
    final cells = <TranscriptCell>[];
    final scopes = <String>{};
    for (final item in raw) {
      if (item is! Map ||
          item['text'] is! String ||
          (item['text'] as String).trim().isEmpty ||
          (item['text'] as String).length > 2000) {
        throw const FormatException('OCR_CELL_TEXT');
      }
      double coord(String key) {
        final v = item[key];
        if (v is! num || !v.isFinite) {
          throw const FormatException('OCR_CELL_BOUNDS');
        }
        return v.toDouble();
      }

      final region = TranscriptRegion(
        page: page,
        left: coord('left'),
        top: coord('top'),
        right: coord('right'),
        bottom: coord('bottom'),
      );
      if (!region.valid) throw const FormatException('OCR_CELL_BOUNDS');
      final score = item['confidence'];
      if (score != null &&
          (score is! num || !score.isFinite || score < 0 || score > 1)) {
        throw const FormatException('OCR_CONFIDENCE');
      }
      final scope = item['confidenceScope'];
      if (score != null && scope != 'line' && scope != 'element') {
        throw const FormatException('OCR_CONFIDENCE_SCOPE');
      }
      if (scope is String) scopes.add(scope);
      cells.add(
        TranscriptCell(
          text: item['text'] as String,
          region: region,
          confidence: (score as num?)?.toDouble(),
        ),
      );
    }
    return TranscriptGeometryPage(
      uprightBytes: normalized.bytes,
      cells: List.unmodifiable(cells),
      width: normalized.width,
      height: normalized.height,
      engineVersion: response['engine'] as String,
      confidenceScopes: Set.unmodifiable(scopes),
    );
  }
}

class NormalizedTranscriptImage {
  const NormalizedTranscriptImage(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width, height;
}

/// Flutter's image decoder applies encoded orientation; explicit rotation is
/// then applied to actual pixels. Output PNG has no EXIF orientation ambiguity.
Future<NormalizedTranscriptImage> normalizeTranscriptImage(
  Uint8List bytes, {
  int quarterTurns = 0,
}) async {
  if (bytes.isEmpty ||
      bytes.length > DeviceTranscriptGeometryReader.maxPageBytes) {
    throw const FormatException('TRANSCRIPT_IMAGE_LIMIT');
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? source;
  ui.Image? upright;
  ui.Picture? picture;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    if (descriptor.width <= 0 ||
        descriptor.height <= 0 ||
        descriptor.width * descriptor.height > 20000000) {
      throw const FormatException('TRANSCRIPT_PIXEL_LIMIT');
    }
    codec = await descriptor.instantiateCodec();
    source = (await codec.getNextFrame()).image;
    final turns = ((quarterTurns % 4) + 4) % 4;
    final width = turns.isOdd ? source.height : source.width,
        height = turns.isOdd ? source.width : source.height;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.translate(width / 2, height / 2);
    canvas.rotate(turns * math.pi / 2);
    canvas.drawImage(
      source,
      ui.Offset(-source.width / 2, -source.height / 2),
      ui.Paint(),
    );
    picture = recorder.endRecording();
    upright = await picture.toImage(width, height);
    final png = await upright.toByteData(format: ui.ImageByteFormat.png);
    if (png == null ||
        png.lengthInBytes > DeviceTranscriptGeometryReader.maxPageBytes) {
      throw const FormatException('TRANSCRIPT_IMAGE_LIMIT');
    }
    return NormalizedTranscriptImage(png.buffer.asUint8List(), width, height);
  } finally {
    upright?.dispose();
    picture?.dispose();
    source?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

/// Local rendering only. No OCR or file leaves the device. The result can be
/// passed to readPages; each PDF page remains separately addressable.
Future<List<Uint8List>> renderTranscriptPdf(Uint8List bytes) async {
  if (bytes.length < 5 ||
      bytes.length > DeviceTranscriptGeometryReader.maxPageBytes ||
      String.fromCharCodes(bytes.take(5)) != '%PDF-') {
    throw const FormatException('TRANSCRIPT_PDF_LIMIT');
  }
  final doc = await PdfDocument.openData(
    bytes,
    sourceName: 'private-transcript',
  );
  try {
    if (doc.isEncrypted ||
        doc.pages.isEmpty ||
        doc.pages.length > DeviceTranscriptGeometryReader.maxPages) {
      throw const FormatException('TRANSCRIPT_PDF_LIMIT');
    }
    final output = <Uint8List>[];
    var total = 0;
    for (final page in doc.pages) {
      final longest = math.max(page.width, page.height);
      if (!longest.isFinite ||
          longest <= 0 ||
          page.width <= 0 ||
          page.height <= 0) {
        throw const FormatException('TRANSCRIPT_PAGE_SIZE');
      }
      final scale = 2500 / longest;
      final raster = await page.render(
        fullWidth: page.width * scale,
        fullHeight: page.height * scale,
      );
      if (raster == null) throw const FormatException('TRANSCRIPT_PDF_RENDER');
      ui.Image? image;
      try {
        image = await raster.createImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null ||
            png.lengthInBytes > DeviceTranscriptGeometryReader.maxPageBytes) {
          throw const FormatException('TRANSCRIPT_IMAGE_LIMIT');
        }
        total += png.lengthInBytes;
        if (total > DeviceTranscriptGeometryReader.maxTotalBytes) {
          throw const FormatException('TRANSCRIPT_BATCH_LIMIT');
        }
        output.add(png.buffer.asUint8List());
      } finally {
        image?.dispose();
        raster.dispose();
      }
    }
    return output;
  } finally {
    doc.dispose();
  }
}
