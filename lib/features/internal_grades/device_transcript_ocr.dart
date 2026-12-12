import 'dart:typed_data';

import '../essay/answer_ocr.dart';
import 'transcript_draft.dart';

TranscriptRecognitionAdapter deviceTranscriptOcr() =>
    DeviceTranscriptRecognitionAdapter(
      readPage: (bytes) =>
          AnswerOcrEngine().recognize(Uint8List.fromList(bytes)),
    );
