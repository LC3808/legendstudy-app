import '../../../core/supabase/supabase_providers.dart';
import '../domain/exam_bank.dart';
import '../domain/exam_bank_repository.dart';
import 'exam_bank_fixtures.dart';

/// 검수판/테스트용 in-memory 구현. 실제 Storage·AI·포인트 원장은 쓰지 않는다.
class FixtureExamBankRepository implements ExamBankRepository {
  FixtureExamBankRepository()
      : _exams = seedExams(),
        _uploads = seedUploads(),
        _jobs = seedGenerations();

  final List<Exam> _exams;
  final List<Upload> _uploads;
  final List<Job> _jobs;
  final Map<String, Upload> _uploadByRequest = <String, Upload>{};
  final Map<String, Job> _jobByRequest = <String, Job>{};
  int _seq = 0;

  @override
  Future<List<Exam>> search(ExamQuery query) async {
    return _exams.where((e) {
      if (query.schoolCode != null && e.schoolCode != query.schoolCode) {
        return false;
      }
      if (query.academicYear != null && e.academicYear != query.academicYear) {
        return false;
      }
      if (query.grade != null && e.grade != query.grade) return false;
      if (query.semester != null && e.semester != query.semester) return false;
      if (query.examType != null && e.examType != query.examType) return false;
      if (query.subjectLabel != null &&
          query.subjectLabel!.isNotEmpty &&
          !e.subjectLabel.contains(query.subjectLabel!)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<Exam?> exam(String examId) async {
    for (final e in _exams) {
      if (e.id == examId) return e;
    }
    return null;
  }

  @override
  Future<Upload> upload({
    required String requestId,
    required UploadMetadata metadata,
    required int questionPageCount,
    int answerPageCount = 0,
  }) async {
    final existing = _uploadByRequest[requestId];
    if (existing != null) return existing; // request_id 멱등.
    final upload = Upload(
      id: 'upload-${++_seq}',
      revision: 1,
      state: UploadState.receiving,
      rewardState: RewardState.pending,
      schoolName: metadata.schoolName ?? kExampleSchoolName,
      subjectLabel: metadata.subjectLabel,
      examName: metadata.examName ?? '${metadata.examType?.label ?? ''} 자료',
      pageCount: questionPageCount,
      hasAnswerSheet: answerPageCount > 0,
      createdAt: DateTime.now(),
    );
    _uploadByRequest[requestId] = upload;
    _uploads.insert(0, upload);
    return upload;
  }

  @override
  Future<List<Upload>> myUploads() async => List<Upload>.unmodifiable(_uploads);

  @override
  Future<PointsBalance> pointsBalance() async =>
      // 포인트 정책 미확정 → 확정 잔액 없음. 가짜 숫자를 지어내지 않는다.
      const PointsBalance(
        balance: null,
        reserved: null,
        available: null,
        confirmed: false,
      );

  @override
  Future<Quote> quote({
    required String examId,
    required Difficulty difficulty,
  }) async =>
      // AI 응용 문제 = 향후 구독 또는 포인트. 금액·포인트 정책 미확정.
      Quote(
        quoteId: 'quote-${++_seq}',
        funding: Funding.points,
        pointAmount: null,
        limitations: const <String>['가격·포인트 정책은 아직 확정되지 않았어요.'],
      );

  @override
  Future<Job> requestGeneration({
    required String requestId,
    required GenerationSpec spec,
    required String quoteId,
  }) async {
    final existing = _jobByRequest[requestId];
    if (existing != null) return existing;
    final job = Job(
      id: 'job-${++_seq}',
      version: 1,
      state: JobState.queued,
      stage: 'queued',
      completedUnits: 0,
      totalUnits: spec.questionCount,
      title: '${spec.subjectLabel} 응용',
      difficulty: spec.difficulty,
      questionCount: spec.questionCount,
      createdAt: DateTime.now(),
    );
    _jobByRequest[requestId] = job;
    _jobs.insert(0, job);
    return job;
  }

  @override
  Future<Job> jobStatus(String jobId) async {
    final idx = _jobs.indexWhere((j) => j.id == jobId);
    if (idx < 0) {
      throw const BackendUnavailable('작업을 찾을 수 없어요.');
    }
    final job = _jobs[idx];
    if (job.state.isTerminal) return job;
    final total = job.totalUnits ?? 1;
    final next = (job.completedUnits + (total / 3).ceil()).clamp(0, total);
    final advanced = next >= total
        ? job.copyWith(
            version: job.version + 1,
            state: JobState.succeeded,
            stage: 'completed',
            completedUnits: total,
            resultRefs: const <String>['question_sheet', 'answer_explanation'],
          )
        : job.copyWith(
            version: job.version + 1,
            state: JobState.running,
            stage: 'generating',
            completedUnits: next,
          );
    _jobs[idx] = advanced;
    return advanced;
  }

  @override
  Future<List<Job>> myGenerations() async => List<Job>.unmodifiable(_jobs);
}

/// Backend 미연동(production) 구현. 모든 호출이 미제공으로 응답한다 —
/// 실제 제품 화면에 가상 시험지/포인트가 흘러가지 않도록 한다.
class UnavailableExamBankRepository implements ExamBankRepository {
  const UnavailableExamBankRepository();

  Never _unavailable() =>
      throw const BackendUnavailable('학교별 시험지 서비스는 아직 준비 중이에요.');

  @override
  Future<List<Exam>> search(ExamQuery query) async => _unavailable();
  @override
  Future<Exam?> exam(String examId) async => _unavailable();
  @override
  Future<Upload> upload({
    required String requestId,
    required UploadMetadata metadata,
    required int questionPageCount,
    int answerPageCount = 0,
  }) async =>
      _unavailable();
  @override
  Future<List<Upload>> myUploads() async => _unavailable();
  @override
  Future<PointsBalance> pointsBalance() async => _unavailable();
  @override
  Future<Quote> quote({
    required String examId,
    required Difficulty difficulty,
  }) async =>
      _unavailable();
  @override
  Future<Job> requestGeneration({
    required String requestId,
    required GenerationSpec spec,
    required String quoteId,
  }) async =>
      _unavailable();
  @override
  Future<Job> jobStatus(String jobId) async => _unavailable();
  @override
  Future<List<Job>> myGenerations() async => _unavailable();
}
