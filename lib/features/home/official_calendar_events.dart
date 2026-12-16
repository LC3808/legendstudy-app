import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../applications/application_repository.dart';
import '../personal/domain/personal_models.dart';
import '../universities/application/university_providers.dart';
import 'domain/day_target.dart' show koreanCalendarDay;

/// Verified public facts, never estimated from weekdays or the current cohort.
/// Official sources checked 2026-12-12. Future unannounced exams are absent.
class OfficialCalendarEvent {
  const OfficialCalendarEvent({
    required this.id,
    required this.title,
    required this.dateText,
    required this.kind,
    required this.source,
    required this.admissionYear,
    this.grades = const [],
    this.confirmed = true,
  });
  final String id, title, dateText, kind, source;
  final int admissionYear;
  final List<int> grades;
  final bool confirmed;
  DateTime get date => DateTime.parse('${dateText}T00:00:00Z');
  bool get automatic => kind == 'csat';
}

const _nationalSource =
    'https://www.ice.go.kr/upload/ice/na/bbs_570/2026/04/16f9bd0249ccf5ec99fdaa3e12a5df18.pdf';
const _kiceSource =
    'https://www.pen.go.kr/upload/main/na/bbs_2282/ntt_1167268/doc_624bv60cf=bbvfe=42vae=8cvb6=7283vadfav8fd5_v8178.pdf';
final officialExamCalendar = <OfficialCalendarEvent>[
  const OfficialCalendarEvent(
    id: 'csat-2027',
    title: '2027학년도 수능',
    dateText: '2026-11-19',
    kind: 'csat',
    source: _kiceSource,
    admissionYear: 2027,
  ),
  const OfficialCalendarEvent(
    id: 'csat-2028',
    title: '2028학년도 수능',
    dateText: '2027-11-18',
    kind: 'csat',
    source: 'https://www.korea.kr/news/policyNewsView.do?newsId=148943916',
    admissionYear: 2028,
  ),
  for (final date in ['2026-03-24', '2026-06-04', '2026-09-02', '2026-10-20'])
    OfficialCalendarEvent(
      id: 'national-12-$date',
      title: '전국연합학력평가',
      dateText: date,
      kind: 'national',
      source: _nationalSource,
      admissionYear: 2027,
      grades: const [1, 2],
    ),
  for (final date in ['2026-03-24', '2026-05-07', '2026-07-08', '2026-10-20'])
    OfficialCalendarEvent(
      id: 'national-3-$date',
      title: '전국연합학력평가',
      dateText: date,
      kind: 'national',
      source: _nationalSource,
      admissionYear: 2027,
      grades: const [3],
    ),
  for (final date in ['2026-06-04', '2026-09-02'])
    OfficialCalendarEvent(
      id: 'evaluation-$date',
      title: '${date.substring(5, 7) == '06' ? '6월' : '9월'} 모의평가',
      dateText: date,
      kind: 'evaluation',
      source: _kiceSource,
      admissionYear: 2027,
      grades: const [3],
    ),
];
List<OfficialCalendarEvent> selectOfficialExams(
  UserProfile? profile,
  Set<int> explicitYears,
  DateTime now,
) {
  if (profile == null) return [];
  final year = explicitYears.length == 1 ? explicitYears.single : null;
  final currentYear = koreanCalendarDay(now).year;
  return officialExamCalendar.where((e) {
    if (e.kind == 'csat') return year == e.admissionYear;
    if (e.date.year != currentYear) {
      return false; // Never project today's grade onto another year.
    }
    if (profile.academicStatus == 'retaker') return e.kind == 'evaluation';
    return profile.academicStatus == 'student' &&
        profile.gradeLevel != null &&
        e.grades.contains(profile.gradeLevel);
  }).toList();
}

final calendarExplicitYearsProvider = FutureProvider.autoDispose<Set<int>>((
  ref,
) async {
  // Returning to Home resumes paused subscriptions during TickerMode.build.
  // Defer invalidation until the current widget build has finished.
  void refresh() => Future<void>.microtask(() {
    if (ref.mounted) ref.invalidateSelf();
  });
  ref.listen(interestedUniversitiesProvider.future, (_, _) => refresh());
  ref.listen(applicationsProvider.future, (_, _) => refresh());
  final targets = await ref.read(interestedUniversitiesProvider.future);
  if (!ref.mounted) return {};
  final applications = await ref.read(applicationsProvider.future);
  return {
    for (final u in targets)
      if (u.admissionYear != null) u.admissionYear!,
    for (final a in applications) a.year,
  };
});
