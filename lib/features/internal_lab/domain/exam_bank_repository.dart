import 'exam_bank.dart';

/// 학교별 시험지 DB 서비스의 계약 경계.
///
/// 화면은 이 인터페이스에만 의존한다. 검수판은 fixture 구현을, production은
/// Backend 미연동 동안 Unavailable 구현을 쓰고, Codex의 RPC 배포 후 Supabase
/// 구현을 추가한다. 메서드는 OpenAPI operation에 1:1로 대응한다.
abstract interface class ExamBankRepository {
  /// exam_search — 학교/연도/학년/학기/과목/유형 필터.
  Future<List<Exam>> search(ExamQuery query);

  /// 단건 조회(상세 화면). 계약상 exam_search 결과 + content 메타로 구성.
  Future<Exam?> exam(String examId);

  /// upload_begin + upload_finish — 등록. pages는 로컬에서 준비된 스캔 페이지.
  Future<Upload> upload({
    required String requestId,
    required UploadMetadata metadata,
    required int questionPageCount,
    int answerPageCount,
  });

  /// upload_list — 내 제공 자료.
  Future<List<Upload>> myUploads();

  /// 자료 제공으로 쌓인 포인트(미확정이면 confirmed=false).
  Future<PointsBalance> pointsBalance();

  /// usage_quote — AI 응용 문제 견적(무료/구독/포인트, 금액 미확정 가능).
  Future<Quote> quote({required String examId, required Difficulty difficulty});

  /// generation_request — 응용 문제 생성 시작.
  Future<Job> requestGeneration({
    required String requestId,
    required GenerationSpec spec,
    required String quoteId,
  });

  /// job_status — 진행 조회.
  Future<Job> jobStatus(String jobId);

  /// 나의 응용 문제 목록.
  Future<List<Job>> myGenerations();
}
