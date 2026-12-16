import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_lab/application/providers.dart';
import 'package:legendstudy_app/features/internal_lab/data/exam_bank_fixtures.dart';
import 'package:legendstudy_app/features/internal_lab/data/exam_bank_repository_impl.dart';
import 'package:legendstudy_app/features/internal_lab/domain/exam_bank.dart';
import 'package:legendstudy_app/features/internal_lab/presentation/exam_bank_pages.dart';

Widget _wrap(Widget child, ExamBankRepositoryOverride override) => ProviderScope(
      overrides: [examBankRepositoryProvider.overrideWithValue(override.repo)],
      child: MaterialApp(theme: AppTheme.light, home: Scaffold(body: child)),
    );

/// Small holder so each test gets its own repo instance.
class ExamBankRepositoryOverride {
  ExamBankRepositoryOverride() : repo = FixtureExamBankRepository();
  final FixtureExamBankRepository repo;
}

void main() {
  testWidgets('B. 학교별 기출 lists real exam cards with both actions',
      (tester) async {
    await tester.pumpWidget(_wrap(const SchoolExamsPage(), ExamBankRepositoryOverride()));
    await tester.pumpAndSettle();

    expect(find.text('학교별 기출문제'), findsOneWidget);
    expect(find.text('1학기 중간고사 · 공통국어1'), findsOneWidget);
    expect(find.text('시험지 보기'), findsWidgets);
    expect(find.text('응용 문제 만들기'), findsWidgets);
    // no fabricated grade/score anywhere on an exam list
    expect(find.textContaining(RegExp(r'\d\.\d\d등급')), findsNothing);
  });

  testWidgets('G. 상세 열람 marks PDFs as backend-pending, never a fake document',
      (tester) async {
    const exam = Exam(
      id: 'x1',
      officeCode: kExampleOffice,
      schoolCode: kExampleSchoolCode,
      schoolName: kExampleSchoolName,
      academicYear: 2025,
      grade: 1,
      semester: 1,
      examType: ExamType.midterm,
      examName: '1학기 중간고사',
      subjectLabel: '공통국어1',
      materialRoles: [MaterialRole.question, MaterialRole.answer],
    );
    await tester.pumpWidget(_wrap(const ExamDetailPage(exam: exam), ExamBankRepositoryOverride()));
    await tester.pumpAndSettle();
    expect(find.text('시험지 PDF'), findsOneWidget);
    expect(find.text('정답 PDF'), findsOneWidget);
    expect(find.text('열람과 다운로드는 무료예요.'), findsOneWidget);
  });

  testWidgets('H. 응용 문제 설정 offers 기본/실전/심화 and an undetermined price note',
      (tester) async {
    const exam = Exam(
      id: 'x1',
      officeCode: kExampleOffice,
      schoolCode: kExampleSchoolCode,
      schoolName: kExampleSchoolName,
      academicYear: 2025,
      grade: 1,
      semester: 1,
      examType: ExamType.midterm,
      examName: '1학기 중간고사',
      subjectLabel: '공통수학1',
      materialRoles: [MaterialRole.question],
    );
    await tester
        .pumpWidget(_wrap(const GenerationSetupPage(exam: exam), ExamBankRepositoryOverride()));
    await tester.pumpAndSettle();
    expect(find.text('기본'), findsOneWidget);
    expect(find.text('실전'), findsOneWidget);
    expect(find.text('심화'), findsOneWidget);
    expect(find.textContaining('가격·포인트는 아직 확정되지 않았어요.'), findsOneWidget);
  });

  testWidgets('I. completed generation shows downloads gated behind the backend',
      (tester) async {
    final job = (await ExamBankRepositoryOverride().repo.myGenerations()).first;
    await tester
        .pumpWidget(_wrap(GenerationResultPage(job: job), ExamBankRepositoryOverride()));
    await tester.pumpAndSettle();
    expect(find.text('응용 문제가 준비됐어요.'), findsOneWidget);
    expect(find.text('문제지 다운로드'), findsOneWidget);
    expect(find.text('정답·해설 다운로드'), findsOneWidget);
  });

  testWidgets('J. 나의 자료 shows seeded uploads and points as undetermined',
      (tester) async {
    await tester
        .pumpWidget(_wrap(const MyContributionsPage(), ExamBankRepositoryOverride()));
    await tester.pumpAndSettle();
    expect(find.text('1학기 중간고사 · 공통국어1'), findsOneWidget);
    expect(find.text('공통수학1 · 1학기 중간고사 응용'), findsOneWidget);
    // points policy undefined → never a fabricated balance
    expect(find.text('정책 확정 후 반영'), findsOneWidget);
  });
}
