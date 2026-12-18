import 'dart:convert';

class SchoolScheduleEvent {
  SchoolScheduleEvent(Map<String, dynamic> source)
    : raw = Map.unmodifiable(source) {
    final value = raw['AA_YMD'] as String;
    if (!RegExp(r'^\d{8}$').hasMatch(value)) {
      throw const FormatException('Invalid schedule date');
    }
    date = DateTime.utc(
      int.parse(value.substring(0, 4)),
      int.parse(value.substring(4, 6)),
      int.parse(value.substring(6)),
    );
    if (date.year.toString().padLeft(4, '0') +
            date.month.toString().padLeft(2, '0') +
            date.day.toString().padLeft(2, '0') !=
        value) {
      throw const FormatException('Invalid schedule date');
    }
  }
  final Map<String, dynamic> raw;
  late final DateTime date;
  String get calendarKey =>
      'school:${jsonEncode([raw['ATPT_OFCDC_SC_CODE'], raw['SD_SCHUL_CODE'], raw['AA_YMD'], raw['EVENT_NM']])}';
  String get name => raw['EVENT_NM'] as String;
  String get content => (raw['EVENT_CNTNT'] as String? ?? '').trim();
  String get closure => (raw['SBTR_DD_SC_NM'] as String? ?? '').trim();
  static const gradeKeys = [
    'ONE_GRADE_EVENT_YN',
    'TW_GRADE_EVENT_YN',
    'THREE_GRADE_EVENT_YN',
    'FR_GRADE_EVENT_YN',
    'FIV_GRADE_EVENT_YN',
    'SIX_GRADE_EVENT_YN',
  ];
  List<int> get grades => [
    for (var i = 0; i < 6; i++)
      if (raw[gradeKeys[i]] == 'Y') i + 1,
  ];
  bool appliesTo(int? grade) =>
      grade == null ||
      grade < 1 ||
      grade > 6 ||
      raw[gradeKeys[grade - 1]] != 'N';
}

abstract interface class SchoolScheduleRepository {
  Future<List<SchoolScheduleEvent>> schedule(
    String office,
    String school,
    String month,
  );
}
