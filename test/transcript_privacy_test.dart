import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_capture_page.dart';
import 'package:legendstudy_app/features/internal_grades/device_transcript_ocr.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';

// Synthetic one-pixel image; no student original is used by this test.
Uint8List image() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);
TranscriptTableRow row({int page = 0}) => TranscriptTableRow(
  scheme: 'rank5',
  fields: {
    'subject_name': const TranscriptValue(
      '합성 비공개 과목',
      '합성 비공개 과목',
      TranscriptValueState.value,
    ),
    'rank_grade': const TranscriptValue('2', 2, TranscriptValueState.value),
  },
  source: [
    TranscriptCell(
      text: 'SYNTHETIC PRIVATE',
      region: TranscriptRegion(
        page: page,
        left: 0,
        top: 0,
        right: 1,
        bottom: 1,
      ),
    ),
  ],
);

class _DelayedReader extends DeviceTranscriptGeometryReader {
  final pending = Completer<List<TranscriptGeometryPage>>();
  int calls = 0;
  @override
  Future<List<TranscriptGeometryPage>> readPages(List<Uint8List> pages) {
    calls++;
    return pending.future;
  }
}

List<TranscriptGeometryPage> _syntheticResult(Uint8List png) {
  TranscriptCell cell(String text, double x, double y) => TranscriptCell(
    text: text,
    region: TranscriptRegion(
      page: 0,
      left: x,
      top: y,
      right: x + .15,
      bottom: y + .04,
    ),
  );
  return [
    TranscriptGeometryPage(
      uprightBytes: Uint8List.fromList(png),
      cells: [
        cell('과목', .1, .1),
        cell('학점', .4, .1),
        cell('등급', .7, .1),
        cell('합성 비공개 과목', .1, .2),
        cell('3', .4, .2),
        cell('2', .7, .2),
      ],
      width: 1,
      height: 1,
      engineVersion: 'synthetic-delayed-v1',
      confidenceScopes: const {},
    ),
  ];
}

Future<void> _startRecognition(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('표 인식하기'),
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('표 인식하기'));
  // The future is intentionally pending; an indeterminate progress indicator
  // means pumpAndSettle must not be used before leaving/completing the request.
  await tester.pump();
}

void main() {
  testWidgets(
    'row review permanently closes and evicts decoded original after owner changes',
    (tester) async {
      final auth = StreamController<AuthStatus>.broadcast();
      addTearDown(auth.close);
      final png = image();
      final pages = [png];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authStateProvider.overrideWith((_) => auth.stream)],
          child: MaterialApp(
            home: TranscriptRowReviewPage(
              owner: 'owner-a',
              enforceAuth: true,
              row: row(),
              pages: pages,
            ),
          ),
        ),
      );
      auth.add(const AuthStatus('owner-a'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(
        PaintingBinding.instance.imageCache.containsKey(MemoryImage(png)),
        isTrue,
      );
      auth.add(const AuthStatus('owner-b'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        PaintingBinding.instance.imageCache.containsKey(MemoryImage(png)),
        isFalse,
      );
      // The capture parent also discards its source list on sign-out. Returning to
      // owner-a must not index the old row's now-missing page or revive its fields.
      pages.clear();
      auth.add(const AuthStatus('owner-a'));
      await tester.pumpAndSettle();
      expect(find.text('계정이 변경되었어요. 다시 진입해 주세요.'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'missing original page blocks confirmation without indexing out of range',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: TranscriptRowReviewPage(
              owner: 'synthetic',
              enforceAuth: false,
              row: row(page: 4),
              pages: [image()],
            ),
          ),
        ),
      );
      expect(find.text('원본 페이지를 다시 불러온 뒤 대조해 주세요.'), findsOneWidget);
      expect(find.text('대조 완료'), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('pending capture OCR is discarded after owner A to B to A', (
    tester,
  ) async {
    final auth = StreamController<AuthStatus>.broadcast();
    addTearDown(auth.close);
    final reader = _DelayedReader();
    final png = image();
    var applies = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authStateProvider.overrideWith((_) => auth.stream)],
        child: MaterialApp(
          home: TranscriptCapturePage(
            owner: 'owner-a',
            initialPages: [png],
            reader: reader,
            onApply: (_, values) async {
              applies++;
              return true;
            },
          ),
        ),
      ),
    );
    auth.add(const AuthStatus('owner-a'));
    await tester.pumpAndSettle();
    await _startRecognition(tester);
    expect(reader.calls, 1);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    auth.add(const AuthStatus('owner-b'));
    await tester.pumpAndSettle();
    auth.add(const AuthStatus('owner-a'));
    await tester.pumpAndSettle();
    expect(find.text('계정이 변경되었어요. 다시 진입해 주세요.'), findsOneWidget);
    reader.pending.complete(_syntheticResult(png));
    await tester.pumpAndSettle();
    expect(find.text('계정이 변경되었어요. 다시 진입해 주세요.'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.textContaining('합성 비공개 과목'), findsNothing);
    expect(find.text('표 인식하기'), findsNothing);
    expect(applies, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final fail in [false, true]) {
    testWidgets(
      'pending OCR ${fail ? 'failure' : 'success'} after capture removal causes no update or apply',
      (tester) async {
        final reader = _DelayedReader();
        final png = image();
        var applies = 0;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: TranscriptCapturePage(
                owner: 'synthetic',
                enforceAuth: false,
                initialPages: [png],
                reader: reader,
                onApply: (_, values) async {
                  applies++;
                  return true;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _startRecognition(tester);
        expect(reader.calls, 1);
        await tester.pumpWidget(const SizedBox());
        if (fail) {
          reader.pending.completeError(
            const FormatException('SYNTHETIC_FAILURE'),
          );
        } else {
          reader.pending.complete(_syntheticResult(png));
        }
        await tester.pumpAndSettle();
        expect(applies, 0);
        expect(find.byType(TranscriptCapturePage), findsNothing);
        expect(find.byType(Image), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
