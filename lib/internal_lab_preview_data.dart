// Explicit synthetic review data. Import only from the isolated preview entry
// and tests; production feature code must never import this file.
import 'features/internal_grades/learning_chart_data.dart';
import 'features/study/domain/study_models.dart';
import 'features/study/scoring/mock_result_history.dart';
import 'features/wrong_notes/wrong_notes.dart';

LearningInsightPreviewData internalLabInsightPreviewData() {
  final now = DateTime.utc(2026, 12, 12, 3).millisecondsSinceEpoch; // KST 12:00
  StudyRecord study(
    String id,
    int day,
    int milliseconds,
    String? subject, {
    int offsetHours = 0,
  }) {
    final start =
        DateTime.utc(2026, 12, day).millisecondsSinceEpoch +
        offsetHours * 3600000; // KST 09:00 plus offset
    return StudyRecord(
      id: id,
      startedMs: start,
      endedMs: start + milliseconds,
      segments: [ActiveSegment(0, milliseconds)],
      subject: subject,
    );
  }

  MockResultRecord mock(
    String id,
    String date,
    int grade, {
    String subject = 'math',
    String method = 'official_raw',
    int scale = 9,
    num raw = 80,
  }) => MockResultRecord.fromJson({
    'attempt_id': id,
    'exam_id': 'exam-$id',
    'exam_title': '합성 검수 모의고사',
    'subject_label': subject == 'math' ? '수학' : '영어',
    'subject_id': subject,
    'exam_subject_id': 'subject-$id',
    'answer_key_version_id': 'key-$id',
    'paper_variant': 'common',
    'year': 2026,
    'academic_year': 2026,
    'grade_level': 2,
    'exam_date': date,
    'raw_score': raw,
    'max_score': 100,
    'grade_best': grade,
    'grade_worst': grade,
    'grade_kind': 'confirmed',
    'grade_basis': {'method': method, 'grade_count': scale},
    'submitted_at': '${date}T12:00:00Z',
    'attempt_number': 1,
  });
  WrongNote note(int number, bool reviewed) => WrongNote.fromJson({
    'key_id': 'synthetic-key',
    'number': number,
    'exam_subject_id': 'synthetic-subject',
    'exam_title': '합성 검수 모의고사',
    'subject': '수학',
    'answered_wrong_count': 1,
    'unanswered_count': 0,
    'review_state': reviewed ? 'reviewed' : 'to_review',
    'review_revision': 1,
  });
  return LearningInsightPreviewData(
    asOfMs: now,
    goal: {'daily_minutes': 60, 'weekly_minutes': 600},
    studyRecords: [
      study('preview-week1', -11, 180 * 60000, '국어'),
      study('preview-week2', -4, 120 * 60000, '영어'),
      // Nov30 week intentionally has no record. No zero-duration source is invented.
      study('preview-monday', 7, 60 * 60000, '수학'),
      study('preview-wednesday', 9, 90 * 60000, '영어'),
      study('preview-friday', 11, 60 * 60000, '국어'),
      study('preview-saturday', 12, 90 * 60000, '수학'),
      study(
        'preview-second',
        12,
        1000,
        null,
        offsetHours: 2,
      ), // valid <1 minute; distinct from an unrecorded day
    ],
    mockResults: [
      mock('preview-math-jul-zero', '2026-07-08', 9, raw: 0),
      mock('preview-math-sep', '2026-09-04', 5),
      mock('preview-math-nov', '2026-11-12', 4),
      mock('preview-math-dec', '2026-12-03', 3),
      mock(
        'preview-english-aug',
        '2026-08-12',
        3,
        subject: 'english',
        method: 'official_absolute',
      ),
      mock(
        'preview-english-oct',
        '2026-10-12',
        2,
        subject: 'english',
        method: 'official_absolute',
      ),
      mock(
        'preview-english-dec',
        '2026-12-01',
        1,
        subject: 'english',
        method: 'official_absolute',
      ),
      // A separate scale remains in raw history but never joins the 9-grade line.
      mock('preview-five-scale', '2026-11-20', 2, scale: 5),
    ],
    reviewNotes: [note(1, false), note(2, true), note(3, false)],
  );
}
