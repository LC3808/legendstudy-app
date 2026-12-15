import '../../exams/domain/exam_metadata.dart';
import '../../exams/domain/exam_name.dart';

/// Display only: source titles and search matching remain unchanged.
String materialDisplayTitle(
  String title,
  String contentType, {
  ExamMetadata? exam,
  bool list = false,
}) {
  if (list && (contentType == 'exam' || contentType == 'study_material')) {
    if (exam != null) {
      final name = examName({
        'year': exam.year,
        'academic_year': exam.academicYear,
        'grade_level': exam.gradeLevel,
        'exam_month': exam.examMonth,
        'exam_type': exam.examType,
      });
      if (name != null) return name;
    } else {
      // Legacy feed articles without an exam row. Require an explicit sitting year,
      // month and grade. Never substitute the admission year.
      final m = RegExp(
        r'^\s*(?:→\s*)?(?:\[(\d{4})년\s*(\d{1,2})월\s*시행\]\s*\d{4}(?:학년도|년)|(\d{4})년)\s*(\d{1,2})월\s*고([123])\s*모의고사(?:\s+기출(?:\s|$)|$)',
      ).firstMatch(title);
      if (m != null && (m[2] == null || int.parse(m[2]!) == int.parse(m[4]!))) {
        final name = examName({
          'year': int.parse(m[1] ?? m[3]!),
          'exam_month': int.parse(m[4]!),
          'grade_level': int.parse(m[5]!),
          'exam_type': 'national_mock',
        });
        if (name != null) return name;
      }
    }
  }

  // 논술(essay) list titles carry a feed prefix and a long resource-descriptor
  // tail (문제·해설·예시답안 등 + 경쟁률). Strip both for display only — the DB
  // title and search matching are unchanged (Owner 2026-10-09). e.g.
  // "서강대] 2025학년도 서강대 논술 & 모의논술 기출 - 문제, 해설, 답안 등 + 2026학년도 논술 경쟁률"
  //   → "2025학년도 서강대 논술 & 모의논술 기출".
  if (contentType == 'university_essay') {
    var cleaned = title
        // Leading feed prefix of plain name letters, e.g. "서강대] ".
        .replaceFirst(RegExp(r'^\s*[가-힣A-Za-z]{1,12}\]\s*'), '')
        // Descriptor tail introduced by a delimiter, to the end of the title.
        .replaceFirst(
          RegExp(r'\s*[-–—·:,/]\s*(?:문제|해설|예시\s*답안|모범\s*답안|답안|정답).*$'),
          '',
        )
        .trim();
    return cleaned.isEmpty ? title : cleaned;
  }
  if (contentType != 'exam') return title;
  final mock = RegExp(r'모의고사|모의평가').firstMatch(title);
  if (mock != null) return title.substring(0, mock.end);
  final match = RegExp(
    r'^(.*(?:모의고사|모의평가|수능|대학수학능력시험))\s+기출\s*-?\s*문제\s*[,/]\s*(?:정답|답)\s*[,/]\s*해설(?:\s|[,/:]|$)',
  ).firstMatch(title);
  return match?.group(1)?.trimRight() ?? title;
}
