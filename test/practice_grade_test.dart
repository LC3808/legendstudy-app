import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/study/scoring/practice_grade.dart';
import 'package:legendstudy_app/features/study/scoring/practice_grade_policy_data.dart';
import 'package:legendstudy_app/features/study/scoring/practice_grade_reference_data.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_result_view.dart';

ScoringAttempt sampleAttempt({bool mismatch = false, bool sameExam = false}) {
  final data = jsonDecode(
    File('data/mock_expansion/task03b/load_data.json').readAsStringSync(),
  ) as Map;
  final keys = data['answer_key_versions'] as List;
  final key =
      (sameExam
              ? keys.firstWhere((k) {
                  final ref =
                      (practiceGradeReferenceData['keys'] as Map)[k['id']];
                  if (ref is! Map) return false;
                  return ((practiceGradeReferenceData['curves']
                              as Map)[ref['curve']]
                          as Map)['estimated'] ==
                      false;
                })
              : keys.first)
          as Map;
  final qs = (data['exam_questions'] as List)
      .where((q) => q['answer_key_version_id'] == key['id'])
      .toList();
  final choices = qs
      .map<int?>((q) => (q['accepted_answers'] as List).first as int)
      .toList();
  final a = MockScoringAvailability.fromJson({
    'exam_subject_id': mismatch ? 'other-subject' : key['exam_subject_id'],
    'paper_variant': key['paper_variant'],
    'answer_key_version_id': key['id'],
    'answer_key_version': 1,
    'question_count': key['question_count'],
    'max_score': key['max_score'],
    'grade_status': 'unavailable',
    'scoring_version': 'mixed-v2',
    'verification_status': 'READY',
    'availability': 'scoring_available',
  });
  return ScoringAttempt(
    id: 'synthetic-grade',
    outcome: ScoringOutcome.complete,
    title: '2022학년도 6월 모의평가',
    draft: AnswerDraft(
      a,
      qs
          .map(
            (q) => AnswerEntryQuestion(
              q['question_number'] as int,
              q['points'] as int,
              answerType: q['answer_type'] as String,
            ),
          )
          .toList(),
      choices,
    ),
    result: scoreMixed(
      qs.map((q) => Map<String, dynamic>.from(q as Map)).toList(),
      choices,
    ),
  );
}

void main() {
  final keys = practiceGradeReferenceData['keys'] as Map;
  final curves = practiceGradeReferenceData['curves'] as Map;
  test(
    'same-exam version-pinned keys: monotone, bounded and single-source',
    () {
      expect(keys.length, 357);
      var expected = 0, estimated = 0;
      for (final k in keys.values) {
        final curve = curves[k['curve']] as Map;
        final max = k['max_score'] as int;
        if (curve['estimated'] as bool) {
          estimated++;
          expect(curve['basis'], isNotEmpty);
        } else {
          expected++;
        }
        expect(curve['urls'], isNotEmpty);
        expect(curve['revision'].length, 64);
        var prevBest = 9, prevWorst = 9;
        for (var raw = 0; raw <= max; raw++) {
          final g = PracticeGrade.fromCurve(raw, max, curve)!;
          expect(g.best, inInclusiveRange(1, g.worst));
          expect(g.worst, lessThanOrEqualTo(9));
          expect(g.best, lessThanOrEqualTo(prevBest));
          expect(g.worst, lessThanOrEqualTo(prevWorst));
          prevBest = g.best;
          prevWorst = g.worst;
        }
        expect(prevBest, 1);
        expect(prevWorst, 1);
      }
      expect(expected, 357);
      expect(estimated, 0);
    },
  );
  test('exact threshold, range, missing evidence, malformed order', () {
    final c = <String, dynamic>{
      'bands': [
        [90, 92],
        [80, 82],
        [70, 72],
        [60, 62],
        [50, 52],
        [40, 42],
        [30, 32],
        [20, 22],
      ],
      'estimated': false,
      'method': 'test',
      'revision': 'v1',
      'basis': <String>[],
      'urls': ['https://example.com'],
    };
    expect(PracticeGrade.fromCurve(90, 100, c)!.label, '예상 1~2등급');
    expect(PracticeGrade.fromCurve(92, 100, c)!.label, '예상 1등급');
    expect(PracticeGrade.fromCurve(19, 100, c)!.label, '예상 9등급');
    expect(PracticeGrade.fromCurve(-1, 100, c), isNull);
    expect(PracticeGrade.fromCurve(101, 100, c), isNull);
    expect(
      PracticeGrade.fromCurve(50, 100, {
        ...c,
        'bands': [
          [90, 92],
        ],
      }),
      isNull,
    );
    expect(
      PracticeGrade.fromCurve(50, 100, {
        ...c,
        'bands': List.filled(8, [90, 80]),
      }),
      isNull,
    );
    expect(
      PracticeGrade.fromCurve(50, 100, {
        ...c,
        'bands': [
          [70, 72],
          ...List.filled(7, [80, 82]),
        ],
      }),
      isNull,
    );
  });
  test('result reference survives serialization without altering original score; mismatched ID blocked', () {
    final a = sampleAttempt(sameExam: true);
    final before = jsonEncode(a.toJson());
    expect(PracticeGrade.forAttempt(a)!.estimated, isFalse);
    expect(a.result!.grade, isNull);
    expect(jsonEncode(a.toJson()), before);
    final restored = ScoringAttempt.fromJson(
      jsonDecode(before) as Map<String, dynamic>,
    );
    expect(
      PracticeGrade.forAttempt(restored)!.label,
      PracticeGrade.forAttempt(a)!.label,
    );
    expect(PracticeGrade.forAttempt(sampleAttempt(mismatch: true)), isNull);
  });
  test('official English/history use every exact boundary and Korean history 38 is grade2', () {
    final source = jsonDecode(
      File('data/mock_expansion/grade_policy_20261206/policies.json')
          .readAsStringSync(),
    ) as Map;
    final rows = (source['policies'] as List)
        .whereType<Map<dynamic, dynamic>>()
        .where(
          (p) =>
              p['evidence_tier'] == 'A' &&
              ['영어', '한국사'].contains(p['subject_label']),
        );
    expect(rows, isNotEmpty);
    for (final p in rows) {
      final minima = p['minimum_scores'] as List;
      final c = <String, dynamic>{
        'evidence_tier': 'A',
        'grade_count': p['grade_count'],
        'bands': minima.take(minima.length - 1).map((v) => [v, v]).toList(),
        'method': 'official_absolute',
        'revision': p['policy_id'],
      };
      for (var i = 0; i < minima.length - 1; i++) {
        final n = minima[i] as num;
        expect(
          PracticeGrade.fromCurve(n, p['max_score'] as num, c)!.label,
          '${i + 1}등급',
        );
        expect(
          PracticeGrade.fromCurve(n - .001, p['max_score'] as num, c)!.best,
          i + 2,
        );
      }
      expect(PracticeGrade.fromCurve(0, p['max_score'] as num, c)!.best, 9);
      if (p['subject_label'] == '한국사') {
        expect(PracticeGrade.fromCurve(38, 50, c)!.label, '2등급');
      }
      if (p['subject_label'] == '영어') {
        expect(PracticeGrade.fromCurve(87, 100, c)!.label, '2등급');
        expect(PracticeGrade.fromCurve(90, 100, c)!.label, '1등급');
      }
    }
  });
  test('2025 high1 March integrated absolute differs from June relative; no subject-name transfer', () {
    final source = jsonDecode(
      File('data/mock_expansion/grade_policy_20261206/policies.json')
          .readAsStringSync(),
    ) as Map;
    final rows = (source['policies'] as List)
        .whereType<Map<dynamic, dynamic>>()
        .where(
          (p) =>
              p['execution_year'] == 2025 &&
              p['grade_level'] == 1 &&
              ['사회', '과학'].contains(p['subject_label']),
        );
    for (final subject in ['사회', '과학']) {
      final march = rows.singleWhere(
        (p) => p['month'] == 3 && p['subject_label'] == subject,
      );
      final june = rows.singleWhere(
        (p) => p['month'] == 6 && p['subject_label'] == subject,
      );
      expect(march['evidence_tier'], 'A');
      expect(march['grade_count'], 9);
      expect(june['evaluation_method'], 'relative');
      expect(june['minimum_scores'], isNull);
      expect(june['exam_subject_id'], isNot(march['exam_subject_id']));
    }
  });
  test('five grade and fractional boundaries supported only when explicit, not inferred', () {
    final c = <String, dynamic>{
      'evidence_tier': 'B',
      'grade_count': 5,
      'bands': [
        [45.5, 45.5],
        [35, 35],
        [25, 25],
        [15, 15],
      ],
      'method': 'official_raw',
      'revision': 'synthetic-5-grade',
    };
    expect(PracticeGrade.fromCurve(45.5, 50, c)!.label, '1등급');
    expect(PracticeGrade.fromCurve(45.499, 50, c)!.label, '2등급');
    expect(PracticeGrade.fromCurve(0, 50, c)!.label, '5등급');
    expect(PracticeGrade.fromCurve(20, 50, {...c, 'grade_count': 9}), isNull);
    expect(PracticeGrade.fromCurve(45.4999, 50, c), isNull);
    expect(PracticeGrade.fromCurve(double.nan, 50, c), isNull);
    for (var count = 2; count <= 9; count++) {
      final declared = {
        ...c,
        'grade_count': count,
        'bands': List.generate(count - 1, (i) => <num>[50 - i * 5, 50 - i * 5]),
      };
      expect(PracticeGrade.fromCurve(0, 50, declared)!.gradeCount, count);
      expect(PracticeGrade.fromCurve(0, 50, declared)!.best, count);
    }
    expect(PracticeGrade.fromCurve(20, 50, {...c, 'grade_count': 10}), isNull);
  });
  test(
    'resolver A then B then existing C then D; malformed A never falls through',
    () {
      final key = <String, dynamic>{
        'exam_subject_id': 'synthetic-subject',
        'variant': '공통',
        'key_version': 1,
        'max_score': 100,
        'question_count': 20,
      };
      final a = MockScoringAvailability.fromJson({
        'exam_subject_id': 'synthetic-subject',
        'paper_variant': '공통',
        'answer_key_version_id': 'synthetic-key',
        'answer_key_version': 1,
        'question_count': 20,
        'max_score': 100,
        'grade_status': 'unavailable',
        'scoring_version': 'mixed-v2',
        'verification_status': 'READY',
        'availability': 'scoring_available',
      });
      Map<String, dynamic> curve(String tier, num first) => {
        'evidence_tier': tier,
        'grade_count': 9,
        'bands': [
          [first, first],
          [70, 70],
          [60, 60],
          [50, 50],
          [40, 40],
          [30, 30],
          [20, 20],
          [10, 10],
        ],
        'method': tier,
        'revision': 'synthetic-$tier',
      };
      final old = {
        'keys': {
          'synthetic-key': {...key, 'curve': 'c'},
        },
        'curves': {'c': curve('C', 82)},
      };
      PracticeGrade? resolve(
        List<Map<String, dynamic>> policies, {
        Map<dynamic, dynamic>? references,
      }) => PracticeGrade.resolve(
        availability: a,
        raw: 85,
        maximum: 100,
        answerCount: 20,
        policyData: {
          'keys': {
            'synthetic-key': {...key, 'policies': policies},
          },
        },
        referenceData: references ?? old,
      );
      expect(
        resolve([curve('D', 80), curve('B', 90), curve('A', 80)])!.label,
        '1등급',
      );
      expect(resolve([curve('D', 80), curve('B', 90)])!.label, '2등급');
      expect(resolve([curve('D', 80)])!.label, '예상 1등급');
      expect(
        resolve(
          [curve('D', 80)],
          references: {
            'keys': <String, dynamic>{},
            'curves': <String, dynamic>{},
          },
        )!.label,
        '추정 1등급',
      );
      expect(
        resolve([
          {...curve('A', 80), 'bands': <List<num>>[]},
        ]),
        isNull,
      );
      expect(resolve([curve('A', 80), curve('A', 80)]), isNull);
    },
  );
  test('all compiled policy keys are exact identity/version/count matches and preserve DB provenance', () {
    final policyKeys = practiceGradePolicyData['keys'] as Map;
    expect(policyKeys, isNotEmpty);
    var dCount = 0;
    for (final e in policyKeys.entries) {
      final key = e.value as Map;
      final ajson = <String, dynamic>{
        'exam_subject_id': key['exam_subject_id'],
        'paper_variant': key['variant'],
        'answer_key_version_id': e.key,
        'answer_key_version': key['key_version'],
        'question_count': key['question_count'],
        'max_score': key['max_score'],
        'grade_status': 'unavailable',
        'scoring_version': 'mixed-v2',
        'verification_status': 'READY',
        'availability': 'scoring_available',
      };
      PracticeGrade? run(Map<String, dynamic> availability) =>
          PracticeGrade.resolve(
            availability: MockScoringAvailability.fromJson(availability),
            raw: 0,
            maximum: key['max_score'] as num,
            answerCount: key['question_count'] as int,
          );
      final g = run(ajson)!;
      expect(g.best, g.gradeCount);
      expect(g.provenance['scope'], isNotEmpty);
      if (g.evidenceTier == 'D') {
        dCount++;
        expect(g.label, '추정 9등급');
        expect((g.provenance['confidence'] as Map)['not_probability'], true);
      }
      for (final patch in <Map<String, dynamic>>[
        {'answer_key_version': 999},
        {'exam_subject_id': 'wrong'},
        {'paper_variant': 'wrong'},
        {'max_score': 999},
        {'question_count': 99},
        {'answer_key_version_id': 'unknown'},
      ]) {
        expect(run({...ajson, ...patch}), isNull);
      }
    }
    // All three historical D candidates now have verified same-exam C data.
    // The model evidence remains in the payload, but must not override C.
    expect(dCount, 0);
    final fallbackCount = policyKeys.values.where((key) =>
      (key['policies'] as List).any((p) => p['evidence_tier'] == 'D')).length;
    expect(fallbackCount, 3);
  });
  test('isolated DB policy projection boundary cases equal native guest resolver', () {
    final fixture = jsonDecode(
      File(
        'supabase/candidates/grade_policy_20261206/flutter_parity_fixture.json',
      ).readAsStringSync(),
    ) as Map;
    expect(
      fixture['source_payload_sha256'],
      practiceGradePolicyData['source_sha256'],
    );
    final additional = jsonDecode(
      File(
        practiceGradePolicyData['additional_fixture_file'] as String,
      ).readAsStringSync(),
    ) as Map;
    expect(
      additional['source_payload_sha256'],
      practiceGradePolicyData['additional_source_sha256'],
    );
    final cases = <dynamic>[
      ...fixture['cases'] as List,
      ...additional['cases'] as List,
    ];
    expect(cases, isNotEmpty);
    final seen = <String>{};
    for (final c in cases.whereType<Map<dynamic, dynamic>>()) {
      final scope = c['scope'] as Map;
      final expected = c['expected'] as Map;
      final availability = MockScoringAvailability.fromJson({
        'exam_subject_id': scope['exam_subject_id'],
        'paper_variant': scope['paper_variant'],
        'answer_key_version_id': c['key_id'],
        'answer_key_version': c['key_version'],
        'question_count': c['question_count'],
        'max_score': scope['max_score'],
        'grade_status': 'unavailable',
        'scoring_version': 'mixed-v3-decimal',
        'verification_status': 'READY',
        'availability': 'scoring_available',
      });
      final grade = PracticeGrade.resolve(
        availability: availability,
        raw: num.parse(c['score'] as String),
        maximum: scope['max_score'] as num,
        answerCount: c['question_count'] as int,
      );
      final context = '${c['key_id']} raw=${c['score']}';
      expect(grade, isNotNull, reason: context);
      expect(grade!.evidenceTier, expected['evidence_tier'], reason: context);
      expect(grade.best, expected['grade_best'], reason: context);
      expect(grade.worst, expected['grade_worst'], reason: context);
      expect(grade.gradeCount, expected['grade_count'], reason: context);
      expect(
        grade.official,
        expected['grade_kind'] == 'confirmed',
        reason: context,
      );
      seen.add(c['key_id'] as String);
    }
    expect(seen, (practiceGradePolicyData['keys'] as Map).keys.toSet());
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'other-exam reference excluded from new result banner at $scale',
      (t) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ScoringResultView(attempt: sampleAttempt(), guest: true),
              ),
            ),
          ),
        );
        expect(find.text('추정 1등급'), findsNothing);
        expect(find.text('등급 산출 준비 중'), findsOneWidget);
        expect(find.text('유사 시험 원점수 기준'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}
