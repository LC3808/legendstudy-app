import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/school_exams/exam_header.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';
import 'package:legendstudy_app/features/school/domain/school.dart';
import 'package:legendstudy_app/features/school_exams/school_exam_download.dart';
import 'package:legendstudy_app/features/school_exams/school_exam_generation.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exams_page.dart';

class FilterRepository extends SyntheticSchoolExamRepository {
  Map<String, dynamic>? filters;
  @override
  Future<List<SchoolExamRecord>> search(
    Map<String, dynamic> value, {
    bool own = false,
  }) {
    filters = Map.of(value);
    return super.search(value, own: own);
  }
}

void main() {
  test(
    'printed page diagnostics leave incomplete batches in capture order',
    () {
      Map<String, String> page(int n, [int total = 3]) => {
        '_series': 'A',
        '_page': '$n',
        '_total': '$total',
      };
      final complete = [page(3), page(1), page(2)];
      expect(printedOrder(complete), [1, 2, 0]);
      expect(printedPageWarning(complete), isNull);
      final partial = [page(1), page(3), page(3)];
      expect(printedOrder(partial), isNull);
      expect(printedPageWarning(partial), contains('누락 2쪽'));
      expect(printedPageWarning(partial), contains('중복 3쪽'));
      expect(printedPageWarning([page(1), page(2, 4)]), contains('전체 쪽수'));
      expect(printedPageWarning([page(1), {}]), contains('읽지 못했어요'));
    },
  );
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
    expect(
      native,
      isNotEmpty,
      reason: 'Use the already-built local PDFium host asset',
    );
    Pdfrx.pdfiumModulePath = native.last.absolute.path;
    await pdfrxFlutterInitialize();
  });

  test(
    'scanned image uses device geometry and never submits OCR text',
    () async {
      const channel = MethodChannel('com.legendstudy.app/answer-ocr');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'recognizeTable');
        return {
          'engine': 'test',
          'coordinateSpace': 'upright-png-top-left',
          'width': 2,
          'height': 3,
          'cells': [
            {
              'text': '과목명: 기술·가정 성명: 비공개',
              'top': .1,
              'left': .05,
              'right': .9,
              'bottom': .13,
            },
          ],
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAIAAAA2iEnWAAAADklEQVR4nGP4DwYMKBQAvFgR71PJ/rgAAAAASUVORK5CYII=',
      );
      final photo = SchoolExamFile('photo.png', bytes, 'image/png', 1);
      expect(await readExamHeader(photo, [], () async => bytes), {
        'subject': '기술·가정',
      });
    },
  );
  group('first page exam header', () {
    for (final subject in [
      '국어',
      '영어',
      '수학',
      '일본어Ⅰ',
      '정보',
      '기술·가정',
      '미래 로봇 설계',
    ]) {
      test('extracts $subject and independent date fields', () {
        final result = parseExamHeader(
          '합성고등학교 2025학년도 2학년 2학기 기말고사\n2026. 1. 3. 2022 개정 교육과정\n과목명: $subject 성명: 비공개',
        );
        expect(result, {
          'school_name': '합성고등학교',
          'academic_year': '2025',
          'execution_year': '2026',
          'curriculum': '2022',
          'grade': '2',
          'semester': '2',
          'exam_name': '기말고사',
          'exam_type': 'final',
          'subject': subject,
        });
      });
    }
    test('does not infer a date, grade, type or ambiguous subject', () {
      expect(parseExamHeader('2022 개정 교육과정\n과목: 일본어\n과목: 영어'), {
        'curriculum': '2022',
      });
      expect(parseExamHeader('성명: 비공개 2반 4번'), isEmpty);
      expect(parseExamHeader('2026학년도 1학기 공통수학 1 중간고사')['subject'], '공통수학 1');
      expect(parseExamHeader('1차 지필평가')['exam_type'], isNull);
      expect(parseExamHeader('교과군: 사회\n과목명: 사회·문화')['subject_group'], '사회');
    });
    test('ID assignment requires an unambiguous alias and curriculum', () {
      final catalog = <Map<String, dynamic>>[
        {'name': '물리학Ⅰ', 'id': 'a', 'curriculum_version': '2015'},
        {'name': '물리학Ⅱ', 'id': 'b', 'curriculum_version': '2015'},
        {'name': '물리학Ⅰ', 'id': 'c', 'curriculum_version': '2022'},
      ];
      expect(subjectMatches('물리학 1', '2015', catalog).single['id'], 'a');
      expect(subjectMatches('물리학', '2015', catalog, suggest: true).length, 2);
      expect(subjectMatches('물리학', '2015', catalog), isEmpty);
      expect(subjectMatches('미래 로봇 설계', '2022', catalog), isEmpty);
    });
  });
  test('geometry keeps only confident cells at the top', () {
    TranscriptCell cell(String text, double y, {double score = 1}) =>
        TranscriptCell(
          text: text,
          confidence: score,
          region: TranscriptRegion(
            page: 0,
            left: .1,
            right: .9,
            top: y,
            bottom: y + .02,
          ),
        );
    expect(
      headerFromCells([
        cell('과목: 일본어', .08),
        cell('과목: 수학', .5),
        cell('영어', .1, score: .1),
      ]),
      {'subject': '일본어'},
    );
  });
  testWidgets('changing first page invalidates old OCR but keeps edits', (
    t,
  ) async {
    t.view.physicalSize = const Size(820, 4600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final repo = SyntheticSchoolExamRepository();
    final files = await repo.read(repo.records.single);
    final lateRead = Completer<Map<String, String>>();
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: SchoolExamUploadPage(
            repository: repo,
            pickFiles: (_) async => files,
            headerReader: (file) => file == files.first
                ? lateRead.future
                : Future.value({'subject': '정보', 'exam_name': '기말고사'}),
          ),
        ),
      ),
    );
    await t.tap(find.text('PDF 선택'));
    await t.pump();
    await t.pump();
    Finder input(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );
    await t.enterText(input('시험명'), '직접 입력');
    await t.pump();
    await t.tap(find.byTooltip('뒤로').first);
    await t.pump();
    await t.pump();
    lateRead.complete({'subject': '국어', 'exam_name': '중간고사'});
    await t.pump();
    expect(t.widget<TextField>(input('과목')).controller!.text, '정보');
    expect(t.widget<TextField>(input('시험명')).controller!.text, '직접 입력');
    await t.tap(find.byTooltip('페이지 삭제').last);
    await t.pump();
    await t.tap(find.byTooltip('페이지 삭제').first);
    await t.pump();
    expect(t.widget<TextField>(input('과목')).controller!.text, isEmpty);
    expect(t.widget<TextField>(input('시험명')).controller!.text, '직접 입력');
  });
  for (final scenario in ['camera', 'manual', 'failure']) {
    testWidgets('registration $scenario preserves sources and confirmation', (
      t,
    ) async {
      t.view.physicalSize = const Size(820, 3600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final repo = SyntheticSchoolExamRepository();
      final file = (await repo.read(repo.records.single)).first;
      final read = Completer<Map<String, String>>();
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: SchoolExamUploadPage(
              repository: repo,
              pickFiles: (kind) async => [file],
              headerReader: (_) => read.future,
            ),
          ),
        ),
      );
      await t.pump();
      Finder input(String label) => find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == label,
      );
      String value(String label) =>
          t.widget<TextField>(input(label)).controller!.text;
      expect(value('학년도'), isEmpty);
      if (scenario == 'manual') await t.enterText(input('과목'), '정보');
      await t.tap(find.text('카메라 촬영'));
      await t.pump();
      await t.pump();
      if (scenario == 'failure') {
        read.completeError(const FormatException());
      } else {
        read.complete(
          parseExamHeader('2026학년도 2학년 1학기 중간고사\n2022 개정 교육과정\n과목명: 미래 로봇 설계'),
        );
      }
      await t.pump();
      await t.pump();
      expect(find.text('스캔 확인 · 총 1쪽'), findsOneWidget);
      expect(find.text('필기 제거'), findsOneWidget);
      if (scenario == 'manual') {
        await t.tap(find.text('자동 필기 제거'));
        await t.pump();
      }
      if (scenario == 'failure') {
        expect(value('과목'), isEmpty);
        for (final entry in {
          '과목': '기술가정',
          '시험명': '기말고사',
          '학년도': '2026',
          '교육과정': '2022',
        }.entries) {
          await t.enterText(input(entry.key), entry.value);
        }
        for (final pair in {
          '학년': '2학년',
          '학기': '1학기',
          '시험 유형': '기말고사',
        }.entries) {
          await t.tap(find.byKey(ValueKey('${pair.key}-null')));
          await t.pump();
          await t.pump(const Duration(milliseconds: 450));
          await t.tap(find.text(pair.value).last);
          await t.pump();
          await t.pump(const Duration(milliseconds: 450));
        }
      } else {
        expect(value('과목'), scenario == 'manual' ? '정보' : '미래 로봇 설계');
        if (scenario == 'manual') {
          expect(find.text('과목 · 미래 로봇 설계'), findsOneWidget);
        }
        expect(value('시험명'), '중간고사');
      }
      await t.tap(find.text('합성 학교 선택'));
      await t.pump();
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await t.tap(find.text('비공개 업로드'));
      await t.pump();
      await t.pump();
      final saved = repo.records.last.data;
      expect(
        saved['subject'],
        scenario == 'failure'
            ? '기술가정'
            : scenario == 'manual'
            ? '정보'
            : '미래 로봇 설계',
      );
      expect(saved['subject_ocr'], scenario == 'failure' ? null : '미래 로봇 설계');
      expect(saved['remove_ink'], scenario != 'manual');
      expect(saved['subject_original'], saved['subject_ocr']);
      expect(saved['standard_subject_id'], isNull);
      expect(saved['page_count'], 1);
      expect(saved['school_code'], '001');
      expect(saved['grade'], 2);
      expect(saved['semester'], 1);
      expect(saved['academic_year'], 2026);
    });
  }
  test(
    'digital PDF header excludes the question body without platform OCR',
    () async {
      final bytes = await File('test/fixtures/school_exam_header.pdf')
          .readAsBytes();
      final file = await SchoolExamFile.inspect('header.pdf', bytes);
      final header = await readExamHeader(
        file,
        [],
        () async => throw StateError('unexpected raster fallback'),
      );
      expect(header['subject'], '정보');
      expect(header['school_name'], '합성고등학교');
      expect(header['grade'], '2');
    },
  );
  test('synthetic question and explanation PDFs parse render and contain separate text', () async {
    final repo = SyntheticSchoolExamRepository();
    final files = await repo.read((await repo.search({})).single);
    expect(files.map((f) => f.role), ['question', 'answer_explanation']);
    for (final file in files) {
      final checked = await SchoolExamFile.inspect(file.name, file.bytes);
      expect(checked.pageCount, 1);
      final doc = await PdfDocument.openData(file.bytes);
      try {
        final text = (await doc.pages.single.loadText())!.fullText;
        expect(text, contains('SYNTHETIC QA ONLY'));
        expect(
          text,
          contains(
            file.role == 'question'
                ? 'QUESTION PAPER'
                : 'ANSWER AND EXPLANATION',
          ),
        );
        if (file.role == 'question') {
          expect(text, isNot(contains('Question 1: 5')));
        }
        final image = await doc.pages.single.render(width: 595, height: 842);
        expect(image, isNotNull);
        expect(
          image!.pixels.any((value) => value < 128),
          isTrue,
          reason: 'PDF text must produce visible dark pixels, not a blank page',
        );
        image.dispose();
      } finally {
        doc.dispose();
      }
    }
  });
  test('catalog aliases deduplicate without merging levels or restricting custom labels', () {
    expect(examSubjects('기술가정', ['기술·가정', '기술 가정']), ['기술·가정']);
    expect(examSubjects('일본어1', ['일본어Ⅰ', '일본어Ⅱ']), ['일본어Ⅰ']);
    expect(examSubjects('로봇설계', ['로봇 설계 실습']), ['로봇 설계 실습']);
    for (final name in ['국어', '영어Ⅰ', '공통 수학 2']) {
      expect(supportsExamGeneration(name), isTrue);
    }
    for (final name in ['과학', '사회', '일본어', '정보', '기술·가정', '음악', '로봇 설계 실습']) {
      expect(supportsExamGeneration(name), isFalse);
    }
  });
  testWidgets('non-AI papers offer free view and direct PDF download', (
    t,
  ) async {
    final repo = SyntheticSchoolExamRepository();
    final row = repo.records.single;
    row.data.addAll({
      'subject': '기술·가정',
      'ai_allowed': true,
      'material_role': 'question',
    });
    expect((await repo.search({'subject': '기술가정'})).single, row);
    repo.files[row.id] = [(await repo.read(row)).first];
    var saved = false;
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: SchoolExamsPage(
            repository: repo,
            downloadService: SchoolExamDownloadService(
              save: (bytes, name) async {
                saved = bytes.isNotEmpty;
                return SchoolExamSaveResult.saved;
              },
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('시험지 보기'), findsOneWidget);
    expect(find.text('응용 문제 만들기'), findsNothing);
    await t.ensureVisible(find.text('다운로드'));
    await t.pumpAndSettle();
    await t.tap(find.text('다운로드'));
    await t.pumpAndSettle();
    expect(saved, isTrue);
  });
  test(
    'all school metadata filters narrow exact identity except text fields',
    () async {
      final repo = SyntheticSchoolExamRepository();
      expect(
        await repo.search({
          'office_code': 'SYNTH',
          'school_code': '001',
          'school_name': '합성',
          'academic_year': 2026,
          'grade': 1,
          'semester': 1,
          'subject': '수학',
          'exam_type': 'midterm',
        }),
        hasLength(1),
      );
      for (final filter in [
        {'office_code': 'SYN'},
        {'school_code': '00'},
        {'academic_year': 2025},
        {'grade': 2},
        {'semester': 2},
        {'subject': '국어'},
        {'exam_type': 'final'},
      ]) {
        expect(await repo.search(filter), isEmpty, reason: filter.toString());
      }
    },
  );
  test(
    'fresh authorization uses matching PDF bytes and safe filename',
    () async {
      final repo = SyntheticSchoolExamRepository();
      final record = (await repo.search({})).single;
      final file = (await repo.read(record)).first;
      Uint8List? saved;
      String? name;
      final service = SchoolExamDownloadService(
        save: (bytes, filename) async {
          saved = bytes;
          name = filename;
          return SchoolExamSaveResult.saved;
        },
      );
      expect(
        await service.download(repository: repo, record: record, file: file),
        SchoolExamSaveResult.saved,
      );
      expect(saved, file.bytes);
      expect(name, '합성-문제지.pdf');
      await repo.withdraw(record);
      await expectLater(
        service.download(repository: repo, record: record, file: file),
        throwsStateError,
      );
    },
  );
  test('changed source and account switch never export cached bytes', () async {
    final repo = SyntheticSchoolExamRepository();
    final record = (await repo.search({})).single;
    final files = await repo.read(record);
    var calls = 0;
    final service = SchoolExamDownloadService(
      save: (_, _) async {
        calls++;
        return SchoolExamSaveResult.saved;
      },
    );
    await expectLater(
      service.download(
        repository: repo,
        record: record,
        file: files.first,
        active: () => false,
      ),
      throwsStateError,
    );
    repo.files[record.id] = [files.last];
    await expectLater(
      service.download(repository: repo, record: record, file: files.first),
      throwsStateError,
    );
    expect(calls, 0);
  });
  test('download lock lasts until native save completes and cancellation is not success', () async {
    final repo = SyntheticSchoolExamRepository();
    final record = (await repo.search({})).single;
    final file = (await repo.read(record)).first;
    final receipt = Completer<SchoolExamSaveResult>();
    final started = Completer<void>();
    final service = SchoolExamDownloadService(
      save: (_, _) {
        started.complete();
        return receipt.future;
      },
    );
    final first = service.download(
      repository: repo,
      record: record,
      file: file,
    );
    await started.future;
    await expectLater(
      service.download(repository: repo, record: record, file: file),
      throwsStateError,
    );
    receipt.complete(SchoolExamSaveResult.cancelled);
    expect(await first, SchoolExamSaveResult.cancelled);
  });
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test(
      'existing native PDF export bridge $platform preserves real result',
      () async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        const channel = MethodChannel('com.legendstudy.app/pdf-download');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        var success = true;
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'save');
          expect((call.arguments as Map)['name'], 'fixture.pdf');
          return success;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        expect(
          await saveSchoolExamPdf(
            Uint8List.fromList([37, 80, 68, 70, 45]),
            'fixture.pdf',
          ),
          SchoolExamSaveResult.saved,
        );
        success = false;
        expect(
          await saveSchoolExamPdf(
            Uint8List.fromList([37, 80, 68, 70, 45]),
            'fixture.pdf',
          ),
          SchoolExamSaveResult.cancelled,
        );
      },
    );
  }
  test('generation manifest has separate artifacts and immutable school references', () async {
    final repo = SyntheticSchoolExamRepository();
    final files = await repo.read((await repo.search({})).single);
    final sources = [
      SchoolExamSourceReference(
        occurrenceId: 'school-occurrence',
        revision: 3,
        sha256: files.first.hash,
        page: 1,
      ),
    ];
    SchoolExamGenerationResult result({
      List<SchoolExamGeneratedItem>? items,
      SchoolExamGeneratedPdf? answers,
    }) => SchoolExamGenerationResult(
      generationId: 'generation-1',
      engineVersion: 'fixture-v1',
      synthetic: true,
      question: SchoolExamGeneratedPdf(
        role: SchoolExamPdfRole.question,
        file: files.first,
        sha256: files.first.hash,
      ),
      answerExplanation:
          answers ??
          SchoolExamGeneratedPdf(
            role: SchoolExamPdfRole.answerExplanation,
            file: files.last,
            sha256: files.last.hash,
          ),
      items:
          items ??
          [
            SchoolExamGeneratedItem(
              id: 'q1',
              number: 1,
              questionPage: 1,
              answerPage: 1,
              sources: sources,
            ),
          ],
    );
    final manifest = result().toManifest();
    expect(manifest['domain'], 'school_exam');
    expect(manifest['review_status'], 'pending');
    expect((manifest['documents'] as List).map((d) => d['role']), [
      'question',
      'answer_explanation',
    ]);
    expect(manifest.containsKey('exam_id'), isFalse);
    expect(
      () => result(
        answers: SchoolExamGeneratedPdf(
          role: SchoolExamPdfRole.answerExplanation,
          file: files.first,
          sha256: files.first.hash,
        ),
      ).validate(),
      throwsFormatException,
    );
    expect(
      () => result(
        answers: SchoolExamGeneratedPdf(
          role: SchoolExamPdfRole.answerExplanation,
          file: files.last,
          sha256: '0' * 64,
        ),
      ).validate(),
      throwsFormatException,
    );
    expect(
      () => result(
        items: [
          SchoolExamGeneratedItem(
            id: 'q1',
            number: 1,
            questionPage: 2,
            answerPage: 1,
            sources: sources,
          ),
        ],
      ).validate(),
      throwsFormatException,
    );
    expect(
      () => result(
        items: [
          for (var i = 0; i < 2; i++)
            SchoolExamGeneratedItem(
              id: 'q1',
              number: 1,
              questionPage: 1,
              answerPage: 1,
              sources: sources,
            ),
        ],
      ).validate(),
      throwsFormatException,
    );
    expect(
      () => const SchoolExamSourceReference(
        occurrenceId: '',
        revision: 0,
        sha256: 'invalid',
        page: 0,
      ).validate(),
      throwsFormatException,
    );
  });
  testWidgets(
    'NEIS default exact pair persists until user changes school query',
    (t) async {
      final repo = FilterRepository();
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: SchoolExamsPage(
              repository: repo,
              initialSchool: const School(
                officeCode: 'SYNTH',
                schoolCode: '001',
                name: '합성 검수학교',
                schoolType: '고등학교',
                address: '',
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(repo.filters!['school_code'], '001');
      expect(repo.filters!['office_code'], 'SYNTH');
      await t.enterText(find.byType(TextField).first, '다른 학교');
      await t.ensureVisible(find.text('검색'));
      await t.tap(find.text('검색'));
      await t.pumpAndSettle();
      expect(repo.filters!['school_code'], isNull);
      expect(repo.filters!['office_code'], isNull);
      expect(repo.filters!['school_name'], '다른 학교');
    },
  );
  testWidgets(
    'public reader offers separate PDFs and truthful download receipts',
    (t) async {
      final repo = SyntheticSchoolExamRepository();
      final record = (await repo.search({})).single;
      final files = await repo.read(record);
      var result = SchoolExamSaveResult.cancelled;
      final service = SchoolExamDownloadService(save: (_, _) async => result);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: SchoolExamReadPage(
              record: record,
              files: files,
              repository: repo,
              downloadService: service,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('문제지'), findsOneWidget);
      expect(find.text('정답·해설'), findsOneWidget);
      await t.tap(find.text('다운로드').first);
      await t.pumpAndSettle();
      expect(find.text('저장을 취소했어요.'), findsOneWidget);
      result = SchoolExamSaveResult.saved;
      await t.pump(const Duration(seconds: 5));
      await t.tap(find.text('다운로드').first);
      await t.pumpAndSettle();
      expect(find.text('PDF를 저장했어요.'), findsOneWidget);
    },
  );
}
