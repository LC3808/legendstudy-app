/// OCR preparation contract. Recognition is never a confirmed grade record.
class TranscriptRegion {
  const TranscriptRegion({
    required this.page,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });
  final int page;
  final double left, top, right, bottom;
  bool get valid =>
      page >= 0 &&
      [left, top, right, bottom].every((v) => v.isFinite && v >= 0 && v <= 1) &&
      left < right &&
      top < bottom;
}

class RecognizedGradeField {
  const RecognizedGradeField({
    required this.column,
    required this.rawText,
    required this.region,
  });
  final String column, rawText;
  final TranscriptRegion region;
}

class TranscriptRecognitionDraft {
  const TranscriptRecognitionDraft({
    required this.owner,
    required this.sourceRevision,
    required this.engineVersion,
    required this.pages,
    required this.rows,
  });
  final String owner, sourceRevision, engineVersion;
  final int pages;
  final List<List<RecognizedGradeField>> rows;

  /// Caller must present fields and original regions to the student, then use
  /// the ordinary validated grade-save command. This type offers no auto-save.
  bool belongsTo(String activeOwner) => owner == activeOwner;
}

abstract class TranscriptRecognitionAdapter {
  Future<TranscriptRecognitionDraft> recognize({
    required String owner,
    required String sourceRevision,
    required List<List<int>> pages,
  });
}

/// Reuses the existing on-device engine, with no network or paid fallback.
/// Existing engine returns text, not table geometry; region is explicitly the
/// entire source page, never a fabricated cell bounding box.
class DeviceTranscriptRecognitionAdapter
    implements TranscriptRecognitionAdapter {
  DeviceTranscriptRecognitionAdapter({required this.readPage});
  final Future<String> Function(List<int>) readPage;
  @override
  Future<TranscriptRecognitionDraft> recognize({
    required String owner,
    required String sourceRevision,
    required List<List<int>> pages,
  }) async {
    if (owner.isEmpty ||
        sourceRevision.isEmpty ||
        pages.isEmpty ||
        pages.length > 20) {
      throw const FormatException('TRANSCRIPT_INPUT');
    }
    final rows = <List<RecognizedGradeField>>[];
    for (var i = 0; i < pages.length; i++) {
      if (pages[i].isEmpty || pages[i].length > 20971520) {
        throw const FormatException('IMAGE_SIZE');
      }
      final text = await readPage(pages[i]);
      rows.add([
        RecognizedGradeField(
          column: 'unparsed_page_text',
          rawText: text,
          region: TranscriptRegion(
            page: i,
            left: 0,
            top: 0,
            right: 1,
            bottom: 1,
          ),
        ),
      ]);
    }
    return TranscriptRecognitionDraft(
      owner: owner,
      sourceRevision: sourceRevision,
      engineVersion: 'existing-device-text-v1',
      pages: pages.length,
      rows: rows,
    );
  }
}
