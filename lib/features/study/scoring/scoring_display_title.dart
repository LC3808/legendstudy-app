import '../../content/presentation/material_display_title.dart';

/// Presentation only. Keep the original title, exam IDs and saved results intact.
String scoringDisplayTitle(String title) {
  final withoutDate = title.replaceFirst(
    RegExp(r'^\s*\[\d{4}년\s*\d{1,2}월\s*시행\]\s*'),
    '',
  );
  final csat = RegExp(r'^(.+?(?:수능|대학수학능력시험)\s*기출)(?:\s*[-–—:].*|\s*)$')
      .firstMatch(withoutDate);
  if (csat != null) return csat.group(1)!.trim();
  // Use the same mock-exam trimming as the materials search/list.
  final name = materialDisplayTitle(withoutDate, 'exam')
      .replaceFirst(
        RegExp(r'\s*[-–—,:·]?\s*(?:문제지?|정답|등급컷|영어듣기)\s*[,/·:].*$'),
        '',
      )
      .trim();
  return name.isEmpty || name.contains(RegExp(r'https?://')) ? '시험 기록' : name;
}

/// Use the saved subject, never infer it from a title or score.
String scoringResultTitle(String title, String? subject) => [
  scoringDisplayTitle(title),
  if (subject?.trim().isNotEmpty == true) subject!.trim(),
].join(' · ');

/// Verified metadata only; do not fabricate a missing date or repeat the title.
String scoringExamContext(
  String title, {
  String? examDate,
  int? gradeLevel,
  int? academicYear,
}) {
  final displayed = scoringDisplayTitle(title);
  final date = examDate?.trim();
  final hasGrade =
      gradeLevel != null &&
      RegExp(
        r'(?:고(?:등학교)?\s*'
        '$gradeLevel'
        r'(?!\d)|'
        '$gradeLevel'
        r'\s*학년)',
      ).hasMatch(displayed);
  final hasYear =
      academicYear != null &&
      RegExp(
        '$academicYear'
        r'\s*학년도',
      ).hasMatch(displayed);
  return [
    if (date != null && date.isNotEmpty && !displayed.contains(date)) date,
    if (gradeLevel != null && !hasGrade) '고$gradeLevel',
    if (academicYear != null && !hasYear) '$academicYear학년도',
  ].join(' · ');
}
