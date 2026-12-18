import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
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
