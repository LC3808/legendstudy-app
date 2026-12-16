import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';

void main() {
  test(
    'multiple pages retain order and unparsed text without automatic grades',
    () async {
      final adapter = DeviceTranscriptRecognitionAdapter(
        readPage: (b) async => 'page ${b.first}',
      );
      final draft = await adapter.recognize(
        owner: 'a',
        sourceRevision: 'r1',
        pages: [
          [1],
          [2],
        ],
      );
      expect(draft.pages, 2);
      expect(draft.rows[1].single.rawText, 'page 2');
      expect(draft.rows[0].single.column, 'unparsed_page_text');
      expect(draft.rows[1].single.region.page, 1);
      expect(draft.rows[1].single.region.valid, isTrue);
      expect(draft.belongsTo('b'), isFalse);
    },
  );
  test('empty source rejected', () async {
    final adapter = DeviceTranscriptRecognitionAdapter(
      readPage: (b) async => '',
    );
    await expectLater(
      adapter.recognize(owner: 'a', sourceRevision: 'r', pages: [[]]),
      throwsFormatException,
    );
  });
}
