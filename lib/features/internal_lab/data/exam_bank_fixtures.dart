import '../domain/exam_bank.dart';

/// 검수용 예시 학교 — 성적 fixture와 동일한 '예시 고등학교'.
const String kExampleOffice = 'B10';
const String kExampleSchoolCode = 'EXAMPLE';
const String kExampleSchoolName = '예시 고등학교';

/// 자료가 하나도 없는 학교(화면 C 검수용).
const String kEmptySchoolCode = 'EXAMPLE_EMPTY';
const String kEmptySchoolName = '예시 중앙고등학교';

/// 모두 검수용 예시이며 실제 학교 시험지가 아니다.
List<Exam> seedExams() => <Exam>[
      const Exam(
        id: '55555555-0000-4000-8000-000000000001',
        officeCode: kExampleOffice,
        schoolCode: kExampleSchoolCode,
        schoolName: kExampleSchoolName,
        academicYear: 2025,
        grade: 1,
        semester: 1,
        examType: ExamType.midterm,
        examName: '1학기 중간고사',
        subjectLabel: '공통국어1',
        materialRoles: <MaterialRole>[MaterialRole.question, MaterialRole.answer],
      ),
      const Exam(
        id: '55555555-0000-4000-8000-000000000002',
        officeCode: kExampleOffice,
        schoolCode: kExampleSchoolCode,
        schoolName: kExampleSchoolName,
        academicYear: 2025,
        grade: 1,
        semester: 1,
        examType: ExamType.midterm,
        examName: '1학기 중간고사',
        subjectLabel: '공통수학1',
        materialRoles: <MaterialRole>[
          MaterialRole.question,
          MaterialRole.answer,
          MaterialRole.explanation,
        ],
      ),
      const Exam(
        id: '55555555-0000-4000-8000-000000000003',
        officeCode: kExampleOffice,
        schoolCode: kExampleSchoolCode,
        schoolName: kExampleSchoolName,
        academicYear: 2025,
        grade: 1,
        semester: 1,
        examType: ExamType.finalExam,
        examName: '1학기 기말고사',
        subjectLabel: '공통영어1',
        materialRoles: <MaterialRole>[MaterialRole.question],
      ),
      const Exam(
        id: '55555555-0000-4000-8000-000000000004',
        officeCode: kExampleOffice,
        schoolCode: kExampleSchoolCode,
        schoolName: kExampleSchoolName,
        academicYear: 2024,
        grade: 1,
        semester: 2,
        examType: ExamType.finalExam,
        examName: '2학기 기말고사',
        subjectLabel: '공통수학1',
        materialRoles: <MaterialRole>[MaterialRole.question, MaterialRole.answer],
      ),
    ];

/// 내 제공 자료 예시(검수용).
List<Upload> seedUploads() => <Upload>[
      Upload(
        id: '66666666-0000-4000-8000-000000000001',
        revision: 2,
        state: UploadState.mapped,
        rewardState: RewardState.pending,
        schoolName: kExampleSchoolName,
        subjectLabel: '공통국어1',
        examName: '1학기 중간고사',
        pageCount: 4,
        hasAnswerSheet: true,
        createdAt: DateTime.utc(2025, 4, 30),
      ),
      Upload(
        id: '66666666-0000-4000-8000-000000000002',
        revision: 1,
        state: UploadState.receiving,
        rewardState: RewardState.notEligible,
        schoolName: kExampleSchoolName,
        subjectLabel: '공통수학1',
        examName: '1학기 기말고사',
        pageCount: 3,
        createdAt: DateTime.utc(2025, 7, 12),
      ),
    ];

/// 나의 응용 문제 예시(검수용, 완료 1건).
List<Job> seedGenerations() => <Job>[
      Job(
        id: '77777777-0000-4000-8000-000000000001',
        version: 3,
        state: JobState.succeeded,
        stage: 'completed',
        completedUnits: 10,
        totalUnits: 10,
        resultRefs: const <String>['question_sheet', 'answer_explanation'],
        title: '공통수학1 · 1학기 중간고사 응용',
        difficulty: Difficulty.standard,
        questionCount: 10,
        createdAt: DateTime.utc(2025, 5, 2),
      ),
    ];
