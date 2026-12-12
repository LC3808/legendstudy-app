import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'features/school/domain/school.dart';
import 'features/school/school_providers.dart';
import 'features/internal_grades/grade_pages.dart';
import 'features/internal_grades/internal_grades.dart';
import 'features/school_exams/school_exams_page.dart';
import 'features/school_exams/school_exams.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [schoolRepositoryProvider.overrideWithValue(PreviewSchools())],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ko')],
        home: Scaffold(
          appBar: AppBar(title: const Text('내신 LAB 격리 검수 · 합성 자료')),
          body: GradeHome(
            repository: MemoryGradeRepository('synthetic-preview-owner'),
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
