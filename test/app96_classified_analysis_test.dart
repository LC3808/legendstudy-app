import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/exams/classified_practice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/exams/classified_analysis.dart';

void main() {
  test(
    'available axes follow subject order and keep raw RPC labels intact',
    () {
      final rows = [
        for (final key in [
          '교차',
          '유형',
          '분야',
          '단원',
          '주제',
          '영역',
          '갈래',
          '시대',
          '개념',
        ])
          {'axis': key, 'label': key == '분야' ? '교육' : '항목'},
      ];
      PracticeAnalysis forSubject(String s) => PracticeAnalysis(s, rows);
      expect(forSubject('국어').primary, ['영역', '분야', '갈래', '유형']);
      expect(forSubject('한국사').primary, ['시대', '주제', '유형']);
      for (final s in ['수학', '물리학Ⅰ', '통합사회']) {
        expect(forSubject(s).primary, ['단원', '개념', '유형']);
      }
      final english = forSubject('영어');
      expect(english.primary.map(english.name), ['유형별', '영역별', '지문 분야별']);
      expect(english.name('교차'), '세부 분석');
      expect(english.text('교차', '교육 × 목적 파악'), '교육 지문 · 목적 파악');
      expect(english.text('교차', '독해 × 독해'), '독해');
      expect(PracticeAnalysis('국어', rows.take(2).toList()).primary, ['유형']);
      expect(PracticeAnalysis('국어', []).axes, isEmpty);
    },
  );

  test('a lower rank alone cannot trigger weakness or a recommendation', () {
    Map<String, dynamic> group(
      int accuracy, {
      int n = 10,
      int tests = 3,
      int wrong = 2,
    }) => {'accuracy': accuracy, 'n': n, 'tests': tests, 'wrong_tests': wrong};
    PracticeAssessment withPeer(Map<String, dynamic> g) =>
        PracticeAssessment.from([group(100, wrong: 0), g]);
    final stable = withPeer(group(95, n: 40));
    expect(stable.review, isNull);
    expect(stable.message, contains('안정적'));
    expect(stable.strong?['accuracy'], 100);
    final mixed = PracticeAssessment.from([
      group(100),
      group(95),
      group(0, n: 4),
    ]);
    expect(mixed.review, isNull);
    expect(mixed.message, contains('판단을 보류'));
    expect(withPeer(group(70)).message, contains('뚜렷한 취약점이 없어요'));
    expect(withPeer(group(60, wrong: 1)).review, isNull);
    expect(withPeer(group(60)).review?['accuracy'], 60);
    for (final g in [group(50, tests: 2), group(50, n: 9)]) {
      expect(withPeer(g).message, contains('기록이 더'));
      expect(withPeer(g).strong, isNull);
      expect(withPeer(g).review, isNull);
    }
  });

  testWidgets(
    'English analysis opens the right group at 360dp with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final rows = [
        for (int i = 0; i < 40; i++)
          <String, dynamic>{
            'subject': '영어',
            'curriculum': '2015',
            'verified': true,
            'variant': '공통',
            'question_id': 'practice-$i',
            'exam_id': 'exam-${i % 4}',
            'exam_subject_id': 'subject-${i % 4}',
            'answer_key_version_id': 'key-${i % 4}',
            'answer_type': 'multiple_choice',
            'number': 18 + i ~/ 4,
            'title': '연습 시험 ${i % 4}',
            'item_type': i < 20 ? '목적 파악' : '요지 파악',
            'current': i % 4 == 0 ? i != 0 : null,
            for (final kind in ['paper', 'solution']) ...{
              '${kind}_id': '$kind-${i % 4}',
              '${kind}_sha256': '0' * 64,
            },
          },
      ];
      PracticeGroup group(String axis, String label, int start) => {
        'axis': axis,
        'label': label,
        'n': 20,
        'tests': 4,
        'blanks': 0,
        'accuracy': start == 0 ? 95 : 100,
        'misses': start == 0 ? 1 : 0,
        'loss': start == 0 ? 2 : 0,
        'wrong_rate': start == 0 ? 5 : 0,
        'wrong_tests': start == 0 ? 1 : 0,
        'trend': [
          for (int day = 0; day < 4; day++)
            {
              'at': '2026-01-0${day + 1}',
              'n': 5,
              'accuracy': day == 0 && start == 0 ? 80 : 100,
              'ids': [
                for (int pos = start + day; pos < start + 20; pos += 4)
                  rows[pos]['question_id'],
              ],
            },
        ],
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (_) => Stream.value(const AuthStatus('owner')),
            ),
            classifiedPaperProvider.overrideWithValue(
              (_, _, _, _) async => false,
            ),
            classifiedRpcProvider.overrideWithValue(
              (_) async => <String, dynamic>{
                'state': 'ready',
                'revision': 'test',
                'subject': '영어',
                'curriculum': '2015',
                'covered': 40,
                'total': 180,
                'coverage': 22.2,
                'tests': 4,
                'items': rows,
                'overall': {'n': 40, 'hits': 39, 'accuracy': 97.5},
                'groups': [
                  group('유형', '목적 파악', 0),
                  group('유형', '요지 파악', 20),
                  group('분야', '교육', 0),
                  group('교차', '교육 × 목적 파악', 0),
                ],
              },
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: SingleChildScrollView(
                  child: ClassifiedPractice(attempt: 'a', onAnswer: (_) {}),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('97.5%'), findsOneWidget);
      expect(find.text('안정적인 학습 상태예요.'), findsOneWidget);
      expect(find.text('지문 분야별'), findsOneWidget);
      expect(find.text('영역별'), findsNothing);
      expect(find.text('세부 분석'), findsNothing);
      for (final name in ['분류 더 보기', '세부 분석', '교육 지문 · 목적 파악 · 20문항']) {
        final chip = find.text(name);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }
      expect(find.text('교육 지문 · 목적 파악 · 정답률 95%'), findsOneWidget);
      expect(find.text('연습 시험 0 · 18번'), findsOneWidget);
      expect(find.text('연습 시험 0 · 23번'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
