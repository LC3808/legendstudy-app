import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/trends/study_execution.dart';
import 'package:legendstudy_app/features/study/trends/study_calendar.dart';

void main() {
  final f = jsonDecode(
    File('test/fixtures/study_execution_v1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final now = DateTime.parse(f['asOf'] as String).millisecondsSinceEpoch;
  final rows = (f['rows'] as List)
      .cast<Map<String, dynamic>>()
      .map(StudyRecord.fromJson)
      .toList();
  test(
    'S2-S5 shared fixture unions plans, excludes uncounted, splits midnight',
    () {
      final x = StudyExecution.from([...rows, rows.first], now);
      expect({
        'days': x.days,
        'activeDays': x.activeDays,
        'streak': x.streak,
        'subjects': x.subjects,
        'planMs': x.planMs,
        'executedMs': x.executedMs,
        'percent': x.percent,
      }, f['expected']);
    },
  );
  test('absent plan and streak stay null', () {
    final x = StudyExecution.from([rows.first], now);
    expect(x.planMs, isNull);
    expect(x.percent, isNull);
    expect(x.streak, isNull);
  });
  testWidgets('calendar opens the actual plan and execution evidence', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StudyCalendar(rows, koreanDay(now), asOf: now),
          ),
        ),
      ),
    );
    expect(find.text('학습 계획 달성률 48% · 2회'), findsOneWidget);
    expect(t.getCenter(find.text('월')).dy, t.getCenter(find.text('일')).dy);
    expect(t.getCenter(find.text('22•')).dx, t.getCenter(find.text('화')).dx);
    await t.tap(find.text('과목별 공부시간과 계획'));
    await t.pumpAndSettle();
    expect(find.text('계획 25분 · 실행 12분'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
