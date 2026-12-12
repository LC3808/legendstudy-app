import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'features/school/domain/school.dart';
import 'features/school/school_providers.dart';
import 'features/internal_grades/grade_pages.dart';
import 'features/internal_admissions/admission_pages.dart';
import 'features/internal_admissions/admission_repository.dart';
import 'features/internal_grades/learning_overview_card.dart';
import 'features/internal_grades/learning_insights_page.dart';
import 'features/internal_grades/internal_grades.dart';
import 'features/internal_grades/review_grade_repository.dart';
import 'features/school_exams/school_exams_page.dart';
import 'features/school_exams/school_exams.dart';

void main() {
  const server = String.fromEnvironment('INTERNAL_LAB_REVIEW_SERVER');
  final GradeRepository repository = server.isEmpty
      ? MemoryGradeRepository('synthetic-preview-owner')
      : ReviewGradeRepository(server);
  runApp(
    ProviderScope(
      overrides: [schoolRepositoryProvider.overrideWithValue(PreviewSchools())],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ko')],
        home: Scaffold(
          appBar: AppBar(
            toolbarHeight: 32,
            title: Text(
              server.isEmpty ? '합성 검수 · 임시 데이터' : '합성 검수 · 테스트 데이터',
              style: AppTokens.caption,
            ),
          ),
          body: GradeHome(
            repository: repository,
            learningSummary: LearningOverviewCard(
              compact: true,
              repository: repository,
              preview: true,
            ),
            targetPage: server.isEmpty
                ? null
                : AdmissionGoalsPage(
                    repository: ServerAdmissionRepository.review(server),
                    grades: repository,
                    schoolExams: SchoolExamsPage(
                      repository: SyntheticSchoolExamRepository(),
                    ),
                  ),
            studyInsights: LearningInsightsPage(
              repository: repository,
              preview: true,
            ),
            schoolExams: SchoolExamsPage(
              repository: SyntheticSchoolExamRepository(),
            ),
          ),
        ),
      ),
    ),
  );
}

class PreviewSchools implements SchoolRepository {
  static const school = School(
    officeCode: 'SYNTHETIC',
    schoolCode: 'SYNTHETIC-01',
    name: '합성 검수 학교 (실제 기출 아님)',
    schoolType: '고등학교',
    address: '합성 fixture',
  );
  @override
  Future<List<School>> search(String query) async => [school];
  @override
  Future<School?> find(String officeCode, String schoolCode) async => school;
  @override
  Future<List<Meal>> meals(School school, String date) async => [];
}
