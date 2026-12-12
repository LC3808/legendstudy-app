# Transcript table OCR fixtures

These are generated synthetic records, never student data. The offline macOS tool uses AppKit to draw PNG/PDF pages and Vision to produce **observed** token boxes. It does not fabricate successful OCR output. Non-whitespace token ranges preserve `/`, parentheses and decimal punctuation.

```sh
swift tool/internal_transcript_ocr/synthetic_vision.swift /private/tmp/transcript-simple
swift tool/internal_transcript_ocr/synthetic_vision.swift /private/tmp/transcript-composite --composite
flutter test test/device_transcript_geometry_test.dart test/internal_transcript_table_test.dart test/internal_transcript_ui_test.dart test/transcript_privacy_test.dart test/transcript_research_import_test.dart
```

Pinned observations live in `test/fixtures/transcript_ocr/`: simple 43 tokens and composite 31 tokens. Tool versions and OS recognition may change observations, so review regenerated output before replacing a fixture. macOS Vision success is not Android/iOS device, camera, handwritten, skewed or general school-layout accuracy certification.

Dart parsing and research staging reuse `TranscriptTableRow`. `ResearchConfirmedCourse.fromTable` requires explicit original confirmation, valid source regions and validated grade context. `ResearchTranscriptStaging` scopes participant keys to a dataset, appends revisions, detects replay/CAS conflicts and keeps deletion suppression only for that in-memory session. It does not collect consent, deidentify arbitrary strings, write a DB, or map identities to app accounts. Actual data import and durable storage need their own reviewed policy and implementation.
