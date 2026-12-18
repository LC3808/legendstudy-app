import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'school_exams.dart';

enum SchoolExamSaveResult { saved, browserRequested, cancelled }

typedef SchoolExamSavePdf = Future<SchoolExamSaveResult> Function(
  Uint8List bytes,
  String name,
);

/// Reuses the existing Android SAF / iOS document export bridge. Web delegates
/// to cross_file's browser download; it cannot attest final disk persistence.
Future<SchoolExamSaveResult> saveSchoolExamPdf(
  Uint8List bytes,
  String name,
) async {
  if (kIsWeb) {
    await XFile.fromData(
      bytes,
      name: name,
      mimeType: 'application/pdf',
    ).saveTo(name);
    return SchoolExamSaveResult.browserRequested;
  }
  if (defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    final saved = await const MethodChannel('com.legendstudy.app/pdf-download')
        .invokeMethod<bool>('save', {'bytes': bytes, 'name': name});
    return saved == true
        ? SchoolExamSaveResult.saved
        : SchoolExamSaveResult.cancelled;
  }
  final location = await getSaveLocation(suggestedName: name);
  if (location == null) return SchoolExamSaveResult.cancelled;
  await XFile.fromData(
    bytes,
    name: name,
    mimeType: 'application/pdf',
  ).saveTo(location.path);
  return SchoolExamSaveResult.saved;
}

class SchoolExamDownloadService {
  SchoolExamDownloadService({SchoolExamSavePdf? save})
    : save = save ?? saveSchoolExamPdf;
  final SchoolExamSavePdf save;
  bool _busy = false;
  Future<SchoolExamSaveResult> download({
    required SchoolExamRepository repository,
    required SchoolExamRecord record,
    required SchoolExamFile file,
    bool Function()? active,
  }) async {
    if (_busy) throw StateError('DOWNLOAD_BUSY');
    if (!file.isPdf) throw const FormatException('PDF 파일만 다운로드할 수 있어요.');
    _busy = true;
    try {
      // Do not export stale bytes after review revocation or source replacement.
      final fresh = await repository.read(record);
      if (active?.call() == false) throw StateError('ACCOUNT_CHANGED');
      final matches = fresh.where((f) => f.hash == file.hash && f.isPdf);
      if (matches.length != 1) throw StateError('WITHDRAWN');
      return await saveFreshPdf(matches.single);
    } finally {
      _busy = false;
    }
  }

  /// For an immediate export from a fresh authorized repository read only.
  /// The reader must call download() to revalidate previously displayed files.
  Future<SchoolExamSaveResult> saveFreshPdf(SchoolExamFile file) async {
    if (!file.isPdf) throw const FormatException('PDF 파일만 다운로드할 수 있어요.');
    final bytes = file.bytes;
    if (bytes.length < 5 ||
        bytes.length > 20 * 1024 * 1024 ||
        String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw const FormatException('PDF 파일을 확인하지 못했어요.');
    }
    final clean = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9가-힣_() .-]'), '_');
    final stem = clean.toLowerCase().endsWith('.pdf')
        ? clean.substring(0, clean.length - 4)
        : clean;
    final name =
        '${(stem.isEmpty ? 'school-exam' : stem).substring(0, (stem.isEmpty ? 11 : stem.length).clamp(0, 100))}.pdf';
    return await save(bytes, name);
  }
}
