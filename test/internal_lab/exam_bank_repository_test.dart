import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_lab/data/exam_bank_fixtures.dart';
import 'package:legendstudy_app/features/internal_lab/data/exam_bank_repository_impl.dart';
import 'package:legendstudy_app/features/internal_lab/domain/exam_bank.dart';

void main() {
  late FixtureExamBankRepository repo;
  setUp(() => repo = FixtureExamBankRepository());

  test('search returns example-school exams and filters by term/subject', () async {
    final all = await repo.search(const ExamQuery(schoolCode: kExampleSchoolCode));
    expect(all, isNotEmpty);
    expect(all.every((e) => e.schoolCode == kExampleSchoolCode), isTrue);

    final byTerm = await repo.search(const ExamQuery(
      schoolCode: kExampleSchoolCode,
      academicYear: 2025,
      grade: 1,
      semester: 1,
    ));
    expect(byTerm.length, greaterThanOrEqualTo(2));
    expect(byTerm.every((e) => e.academicYear == 2025 && e.semester == 1), isTrue);

    final korean = await repo.search(
        const ExamQuery(schoolCode: kExampleSchoolCode, subjectLabel: '국어'));
    expect(korean.every((e) => e.subjectLabel.contains('국어')), isTrue);
  });

  test('a school with no uploads yields an empty list (no fabricated exams)',
      () async {
    final none = await repo.search(const ExamQuery(schoolCode: kEmptySchoolCode));
    expect(none, isEmpty);
  });

  test('exam() resolves a single occurrence, with material roles', () async {
    final list = await repo.search(const ExamQuery(schoolCode: kExampleSchoolCode));
    final one = await repo.exam(list.first.id);
    expect(one, isNotNull);
    expect(one!.id, list.first.id);
    expect(one.materialRoles, isNotEmpty);
    expect(await repo.exam('nope'), isNull);
  });

  test('upload is idempotent by request_id and appears in myUploads', () async {
    final before = (await repo.myUploads()).length;
    const req = 'req-1';
    final a = await repo.upload(
      requestId: req,
      metadata: const UploadMetadata(
        subjectLabel: '공통수학1',
        schoolName: kExampleSchoolName,
        examName: '1학기 중간고사',
      ),
      questionPageCount: 4,
      answerPageCount: 2,
    );
    final b = await repo.upload(
      requestId: req,
      metadata: const UploadMetadata(subjectLabel: '공통수학1'),
      questionPageCount: 4,
      answerPageCount: 2,
    );
    expect(a.id, b.id); // same request → same upload
    expect(a.state, UploadState.receiving);
    expect(a.rewardState, RewardState.pending);
    expect(a.hasAnswerSheet, isTrue);
    final after = await repo.myUploads();
    expect(after.length, before + 1);
  });

  test('points balance is unconfirmed while the policy is undefined', () async {
    final b = await repo.pointsBalance();
    expect(b.confirmed, isFalse);
    expect(b.balance, isNull); // never a fabricated number
  });

  test('AI quote uses points funding with no fabricated amount', () async {
    final q = await repo.quote(
        examId: 'e', difficulty: Difficulty.standard);
    expect(q.funding, Funding.points);
    expect(q.pointAmount, isNull);
    expect(q.limitations, isNotEmpty);
  });

  test('generation is idempotent and progresses to succeeded with both sheets',
      () async {
    const req = 'gen-1';
    final spec = const GenerationSpec(
      sourceExamId: 'e1',
      subjectLabel: '공통수학1',
      difficulty: Difficulty.standard,
      questionCount: 10,
    );
    final j1 = await repo.requestGeneration(requestId: req, spec: spec, quoteId: 'q');
    final j2 = await repo.requestGeneration(requestId: req, spec: spec, quoteId: 'q');
    expect(j1.id, j2.id); // idempotent
    expect(j1.state, JobState.queued);

    var job = await repo.jobStatus(j1.id);
    var guard = 0;
    while (!job.state.isTerminal && guard++ < 20) {
      job = await repo.jobStatus(job.id);
    }
    expect(job.state, JobState.succeeded);
    expect(job.completedUnits, 10);
    expect(job.hasQuestionSheet, isTrue);
    expect(job.hasAnswerSheet, isTrue);

    // status of a terminal job is stable.
    final again = await repo.jobStatus(job.id);
    expect(again.state, JobState.succeeded);
  });

  test('seeded generations expose a completed example job', () async {
    final jobs = await repo.myGenerations();
    expect(jobs.any((j) => j.state == JobState.succeeded), isTrue);
  });
}
