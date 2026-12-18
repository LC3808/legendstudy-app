import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_repository.dart';

import 'study_repository_test.dart' show config;

import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';

import 'mock_result_history_test.dart' show resultRow;

Map<String, dynamic> question(int n, num points) => {
  'question_number': n,
  'points': points,
  'question_id': 'q$n',
  'answer_type': 'multiple_choice',
  'accepted_answers': [1],
  'all_credit': false,
};

void main() {
  test(
    'decimal arithmetic is exact and never rounds unsupported precision',
    () {
      expect(sumScores([0.1, 0.2]), 0.3);
      expect(sumScores(List.filled(1000, 0.001)), 1);
      expect(scoreText(100.0), '100');
      expect(scoreText(38.5), '38.5');
      for (final bad in [0.0001, double.nan, double.infinity, 0.1 + 0.2]) {
        expect(() => scoreUnits(bad), throwsFormatException);
      }
      expect(() => integralScore(1.5), throwsFormatException);
    },
  );
  test('mixed-v3 fractional correct, wrong, blank, partial and round trip', () {
    final questions = [question(1, 1.5), question(2, 2.5), question(3, 2)];
    for (final entry in <(List<int?>, num)>[
      ([1, 1, 1], 6),
      ([2, 2, 2], 0),
      ([null, null, null], 0),
      ([1, 2, 1], 3.5),
    ]) {
      final score = scoreMixed(
        questions,
        entry.$1,
        scoringVersion: 'mixed-v3-decimal',
      );
      expect(score.rawScore, entry.$2);
      expect(score.maxScore, 6);
      expect(
        ScoreResult.fromJson(
          jsonDecode(jsonEncode(score.toJson())) as Map<String, dynamic>,
        ).rawScore,
        entry.$2,
      );
    }
    expect(() => scoreMixed(questions, [1, 1, 1]), throwsFormatException);
  });
  test('fractional grade boundary is compared without truncation', () {
    final q = [question(1, 1.5), question(2, 2.5), question(3, 2)];
    final result = scoreMixed(
      q,
      [1, 2, 1],
      scoringVersion: 'mixed-v3-decimal',
      minimumScores: [5.5, 5, 4.5, 4, 3.5, 3, 2.5, 2, 0],
      certainty: 'estimated',
    );
    expect(result.rawScore, 3.5);
    expect(result.grade, 5);
  });
  test('legacy integral payload stays integral', () {
    final score = scoreMixed([question(1, 2), question(2, 3)], [1, 1]);
    expect(score.toJson()['raw_score'], isA<int>());
    expect(score.toJson()['max_score'], isA<int>());
    expect(scoreText(score.rawScore), '5');
  });
  test('record labels distinguish official, external, internal and issued', () {
    for (final method in ['official_absolute', 'official_raw']) {
      final r = MockResultRecord.fromJson({
        ...resultRow(),
        'grade_kind': 'confirmed',
        'grade_basis': {'method': method},
      });
      expect(r.gradeLabel, '2등급');
    }
    expect(
      MockResultRecord.fromJson({
        ...resultRow(),
        'grade_basis': {'method': 'external_estimate'},
      }).gradeLabel,
      '예상 2등급',
    );
    final j = {
      ...resultRow(),
      'grade_basis': {
        'method': 'internal_estimate',
        'model_version': 'test-v1',
        'confidence': 'low',
      },
    };
    expect(MockResultRecord.fromJson(j).gradeLabel, '추정 2등급');
    expect(
      MockResultRecord.fromJson({...j, 'actual_grade': 3}).gradeLabel,
      '실제 3등급',
    );
    expect(
      MockResultRecord.fromJson(resultRow(grade: null)).gradeLabel,
      '등급 산출 준비 중',
    );
    expect(MockResultRecord.fromJson(resultRow()).variantLabel, '');
  });
  test('five-grade transport remains five grades, no conversion', () {
    final j = {
      ...resultRow(),
      'grade_best': 5,
      'grade_worst': 5,
      'grade_basis': {
        'grade_count': 5,
        'minimum_scores': [90, 80, 70, 60, 0],
      },
    };
    expect(MockResultRecord.fromJson(j).gradeLabel, '예상 5등급');
    expect(
      () => MockResultRecord.fromJson({...j, 'grade_worst': 6}),
      throwsFormatException,
    );
    expect(
      () => MockResultRecord.fromJson({
        ...j,
        'grade_basis': {
          'grade_count': 5,
          'minimum_scores': [90, 80, 70, 60, 50, 40, 30, 20, 0],
        },
      }),
      throwsFormatException,
    );
  });
  for (final enabled in [false, true]) {
    test(
      'availability version opt-in $enabled preserves old app contract',
      () async {
        final repo = SupabaseScoringRepository(
          config,
          MockClient((request) async {
            expect(
              request.url.path,
              endsWith(
                enabled
                    ? '/mock_exam_scoring_availability_v3'
                    : '/mock_exam_scoring_availability',
              ),
            );
            return http.Response('[]', 200);
          }),
          decimalScoring: enabled,
        );
        expect(await repo.availablePapers(), isEmpty);
      },
    );
  }
  test(
    'v3 decimal draft survives app restart with numeric answers unchanged',
    () {
      final a = MockScoringAvailability.fromJson({
        'exam_subject_id': 'subject',
        'paper_variant': 'common',
        'answer_key_version_id': 'decimal-v1',
        'answer_key_version': 1,
        'question_count': 3,
        'max_score': 6,
        'grade_status': 'unavailable',
        'scoring_version': 'mixed-v3-decimal',
        'verification_status': 'READY',
        'availability': 'scoring_available',
      });
      final draft = AnswerDraft(
        a,
        [
          AnswerEntryQuestion(1, 1.5),
          AnswerEntryQuestion(2, 2.5, answerType: 'numeric'),
          AnswerEntryQuestion(3, 2),
        ],
        [1, 999, null],
      );
      final restored = AnswerDraft.fromJson(
        jsonDecode(jsonEncode(draft.toJson())) as Map<String, dynamic>,
      );
      expect(restored.answers, [1, 999, null]);
      expect(restored.questions.map((q) => q.points), [1.5, 2.5, 2]);
      expect(restored.availability.maxScore, 6);
    },
  );
}
