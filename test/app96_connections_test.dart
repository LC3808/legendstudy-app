import 'package:legendstudy_app/features/study/trends/shared_goal.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/essay/student_feedback.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_graphs.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_page.dart';
import 'package:legendstudy_app/features/internal_grades/subject_insight.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/trends/study_calendar.dart';

void main() {
  test(
    'shared goals validate revision and never treat invalid responses as unset',
    () {
      const goal = (revision: 2, daily: 60, weekly: 400);
      final response = {
        'revision': 3,
        'daily_minutes': 60,
        'weekly_minutes': 400,
        'recorded_at': '2026-12-23T00:00:00Z',
      };
      expect(parseSharedGoal(response, write: goal).revision, 3);
      expect(parseSharedGoal({'revision': 0}).revision, 0);
      for (final data in [
        {'revision': 0},
        {...response, 'revision': 2},
        {...response, 'daily_minutes': -1},
        {...response, 'weekly_minutes': 10081},
      ]) {
        expect(() => parseSharedGoal(data, write: goal), throwsFormatException);
      }
    },
  );
  final day = DateTime.utc(2026, 12, 23);
  final start = dayStartMs(day);
  final record = StudyRecord(
    id: 'a',
    startedMs: start - 60000,
    endedMs: start + 120000,
    segments: [const ActiveSegment(0, 180000)],
    subject: '수학',
  );
  Widget shell(Widget child) => MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
  testWidgets('Essay excludes unassessable and unknown tasks', (t) async {
    await t.pumpWidget(
      shell(
        ReviewProgress([
          for (final v in [
            'resolved',
            'improved',
            'recurred',
            'unchanged',
            'not_assessable',
            'unknown',
          ])
            {'outcome': v},
        ]),
      ),
    );
    expect(find.textContaining('25%'), findsOneWidget);
    expect(find.textContaining('판단 불가 2개'), findsOneWidget);
    await t.pumpWidget(
      shell(
        const ReviewProgress([
          {'outcome': 'not_assessable'},
        ]),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
  testWidgets(
    'KST midnight split, duplicate interval, selected day and table',
    (t) async {
      t.view.physicalSize = const Size(360, 980);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(shell(StudyCalendar([record, record], day)));
      expect(find.text('12/23 · 2분'), findsOneWidget);
      await t.tap(find.text('22•'));
      await t.pumpAndSettle();
      expect(find.text('12/22 · 1분'), findsOneWidget);
      await t.tap(find.text('날짜별 표 보기'));
      await t.pumpAndSettle();
      expect(find.text('달력 보기'), findsOneWidget);
      expect(find.textContaining('기록 없음'), findsNWidgets(26));
    },
  );
  testWidgets('Subject changes switch study allocation without imputing zero', (
    t,
  ) async {
    String? path;
    await t.pumpWidget(
      shell(
        SubjectInsight(
          metrics: [
            for (final s in ['수학', '영어'])
              {
                'group': 'subject:$s',
                'scheme': 'rank5',
                'average': 2,
                'missing_count': 0,
                'eligible_count': 1,
              },
          ],
          records: [record],
          now: start + 180000,
          mocks: const [],
          notes: null,
          go: (p) => path = p,
          partial: false,
        ),
      ),
    );
    expect(find.textContaining('3분'), findsOneWidget);
    await t.tap(find.text('영어'));
    await t.pumpAndSettle();
    expect(find.textContaining('공부 기록 없음'), findsOneWidget);
    await t.tap(find.text('자료 찾기'));
    expect(Uri.parse(path!).queryParameters['q'], '영어');
    expect(Uri.parse(path!).path, '/materials');
    await t.tap(find.text('공부 시작'));
    expect(path, '/study');
  });
  const fixture = 'test/fixtures/trackc-mirae.json';
  if (!Platform.isIOS && !Platform.isAndroid) {
    test('Stored official history without personal comparison', () {
      final h = expandAdmissionHistory(
        jsonDecode(File(fixture).readAsStringSync())['outcomes']
            as Map<String, dynamic>,
      );
      final rows = h['records'] as List<Map<String, dynamic>>;
      for (final key in ['recruitment_places', 'competition_ratio']) {
        final series = <String>{};
        for (final r in rows.where((r) => r['metric_key'] == key)) {
          final a = r['route'] as Map;
          if (admissionPublishedSeries(
                rows,
                r,
              ).where((p) => p.value != null).length >=
              2) {
            series.add(
              jsonEncode([
                for (final k in [
                  'university_id',
                  'campus',
                  'unit',
                  'track',
                  'phase',
                  'selection_type',
                  'applicant_scope',
                ])
                  a[k],
              ]),
            );
          }
        }
        expect(series.length, 6);
      }
    });
  }
}
