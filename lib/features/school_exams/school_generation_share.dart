import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'school_exams.dart';

/// The caller refreshes the validated result before this explicit user action.
/// Web may download when Web Share is unavailable; no public link is created.
Future<ShareResultStatus> shareSchoolGenerationPdfs(
  List<SchoolExamFile> files,
  Rect origin,
) async {
  if (files.isEmpty || files.length > 2 || files.any((f) => !f.isPdf)) {
    throw const FormatException('INVALID_SHARE_FILES');
  }
  final result = await Share.shareXFiles(
    [for (final f in files) XFile.fromData(f.bytes, mimeType: f.mime)],
    fileNameOverrides: [for (final f in files) f.name],
    subject: '레전드스터디 응용 문제 · 합성 검수자료',
    sharePositionOrigin: origin,
  );
  return result.status;
}
