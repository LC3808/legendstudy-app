import 'dart:ffi' show Abi;
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/features/school_exams/school_exam_download.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exams_page.dart';

class ReviewRepo extends SyntheticSchoolExamRepository
    implements SchoolVersionReader {
  final List<SchoolExamVersion> available = [];
  final Map<String, SchoolExamFile> pdfs = {};
  @override
  Future<List<SchoolExamVersion>> versions(SchoolExamRecord record) async =>
      available;
  @override
  Future<SchoolExamFile> fetchVersion(
    SchoolExamRecord record,
    SchoolExamVersion file,
  ) async => pdfs[file.path]!;
}

void main() {
  const folder = String.fromEnvironment('PRIVATE_PDF_TEST');
  test('unexpected version rejected', () {
    expect(
      () => SchoolExamVersion.fromMap({
        'kind': 'digital1',
        'path': '../file.pdf',
        'bucket': 'school-exam-private',
        'sha256': 'a' * 64,
        'page_count': 2,
      }),
      throwsFormatException,
    );
  });
  testWidgets(
    'real private manifest opens only available versions and exports fresh bytes',
    (t) async {
      final repo = ReviewRepo();
      final row = repo.records.single;
      row.data.addAll({'can_withdraw': true, 'status': 'review_pending'});
      final saved = <String>[];
      await t.runAsync(() async {
        Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
        final host =
            '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
        final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
        final native =
            Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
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
        final data =
            jsonDecode(File('$folder/files.json').readAsStringSync()) as List;
        for (final r in data) {
          final v = SchoolExamVersion.fromMap(r as Map<String, dynamic>);
          final bytes = File('$folder/${v.kind}${v.ordinal ?? ''}.pdf')
              .readAsBytesSync();
          final pdf = await v.verify(bytes);
          repo.available.add(v);
          repo.pdfs[v.path] = pdf;
        }
      });
      repo.available.sort((a, b) => b.kind.compareTo(a.kind));
      final v = repo.available.firstWhere((f) => f.kind == 'digital2');
      repo.available.remove(v);
      repo.available.insert(0, v);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: SchoolExamReadPage(
              record: row,
              files: const [],
              repository: repo,
              downloadService: SchoolExamDownloadService(
                save: (bytes, name) async {
                  expect(bytes, same(repo.pdfs[v.path]!.bytes));
                  saved.add(name);
                  return SchoolExamSaveResult.saved;
                },
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('${v.label} 다운로드'));
      await t.pump();
      expect(saved.single, endsWith('.pdf'));
      await t.tap(find.text(v.label));
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
      expect(find.byType(PdfViewer), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
    skip: folder.isEmpty,
  );
}
