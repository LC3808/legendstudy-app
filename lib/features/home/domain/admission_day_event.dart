/// Provenance and the student's visibility choice for an official admission
/// event. Hidden events deliberately have no D-Day projection to render.
class AdmissionDayEvent {
  const AdmissionDayEvent({
    required this.officialEventId,
    required this.title,
    required this.universityName,
    required this.eventType,
    required this.status,
    required this.revision,
    required this.canRestore,
    this.dayTargetId,
    this.date,
    this.eventTime,
    this.stage,
    this.sourceUrl,
    this.sourceNote,
    this.unavailableReason,
    this.associationKind = 'application',
    this.admissionNames = const [],
    this.divisionNames = const [],
  });

  final String officialEventId;
  final String? dayTargetId;
  final String title;
  final String universityName;
  final String eventType;
  final DateTime? date;
  final String? eventTime;
  final int? stage;
  final String status;
  final String? sourceUrl;
  final String? sourceNote;
  final int revision;
  final bool canRestore;
  final String? unavailableReason;
  final String associationKind;
  final List<String> admissionNames;
  final List<String> divisionNames;

  String get associationLabel => switch (associationKind) {
    'interest' => '관심 대학 일정',
    'both' => '관심·지원 대학 일정',
    'unlinked' => '공식 일정',
    _ => '입시 일정',
  };

  bool get isActive => status == 'ACTIVE';
  bool get isDismissed => status == 'DISMISSED';

  String get typeLabel => switch (eventType.toUpperCase()) {
    'APPLICATION_PERIOD' => '원서접수',
    'DOCUMENT_SUBMISSION' => '서류 제출',
    'ADDITIONAL_RESULT' => '충원 합격자 발표',
    'ESSAY' => '논술고사',
    'INTERVIEW' => '면접고사',
    'PRACTICAL' => '실기고사',
    'STAGE_RESULT' => stage == null ? '단계별 합격자 발표' : '$stage단계 합격자 발표',
    'INITIAL_RESULT' => '최초 합격자 발표',
    'REGISTRATION_DEADLINE' => '등록 마감',
    _ => '공식 일정',
  };

  String get displayTitle => '$universityName $typeLabel';

  factory AdmissionDayEvent.fromJson(Map<String, dynamic> row) {
    String requiredText(String key) {
      final value = row[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Invalid admission event $key');
      }
      return value;
    }

    final association = row['association_kind'] ?? 'application';
    if (!const {
      'interest',
      'application',
      'both',
      'unlinked',
    }.contains(association)) {
      throw const FormatException('Invalid admission event association');
    }
    List<String> names(String key) {
      final value = row[key];
      if (value == null) return const [];
      if (value is! List ||
          value.any((v) => v is! String || v.trim().isEmpty)) {
        throw FormatException('Invalid admission event $key');
      }
      return List<String>.unmodifiable(
        value.cast<String>().map((v) => v.trim()).toSet(),
      );
    }

    final status = requiredText('status');
    final revision = row['revision'];
    if (!const {'ACTIVE', 'DISMISSED', 'CANCELLED'}.contains(status) ||
        revision is! int ||
        revision < 1 ||
        row['can_restore'] is! bool) {
      throw const FormatException('Invalid admission event state');
    }
    final rawDate = row['event_date'];
    DateTime? date;
    if (rawDate != null) {
      if (rawDate is! String ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawDate)) {
        throw const FormatException('Invalid admission calendar date');
      }
      date = DateTime.tryParse(rawDate);
      if (date == null || date.toIso8601String().substring(0, 10) != rawDate) {
        throw const FormatException('Invalid admission calendar date');
      }
      date = DateTime.utc(date.year, date.month, date.day);
    }
    return AdmissionDayEvent(
      officialEventId: requiredText('official_event_id'),
      dayTargetId: row['day_target_id'] as String?,
      title: requiredText('title'),
      universityName: requiredText('university_name'),
      eventType: requiredText('event_type'),
      date: date,
      stage: row['stage'] as int?,
      eventTime: row['event_time'] as String?,
      status: status,
      sourceUrl: row['source_url'] as String?,
      sourceNote: row['source_note'] as String?,
      revision: revision,
      canRestore: row['can_restore'] as bool,
      unavailableReason: row['unavailable_reason'] as String?,
      associationKind: association as String,
      admissionNames: names('admission_names'),
      divisionNames: names('division_names'),
    );
  }
}
