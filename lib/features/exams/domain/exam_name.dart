String? examName(Map<String, dynamic> e) {
  final month = e['exam_month'],
      year = e['year'],
      academic = e['academic_year'],
      grade = e['grade_level'];
  if (month is! int || month < 1 || month > 12) return null;
  if (e['exam_type'] == 'evaluation_mock' && academic is int) {
    return '$academic학년도 $month월 모의평가';
  }
  if (e['exam_type'] == 'national_mock' && year is int && grade is int) {
    return '$year년 $month월 고$grade 모의고사';
  }
  return null;
}
