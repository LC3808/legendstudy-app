import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/scoring/scoring_repository.dart';

import 'study_repository_test.dart' show config;

void main() {
  // SQL-produced fixtures, not invented results. No network or account writes.
  for (final batch in [
    'march',
    'ebs',
    'chem',
    'items',
    'tamgu',
    'recovery',
    'g3repair',
    'scope14',
    'choice10',
    'foreign63',
    'shared25',
    'existing97',
    'new84',
    'choice25extra',
    'gradepending15',
  ]) {
    test('existing native history consumes $batch SQL results', () async {
      final fixture = jsonDecode(
        File(
          'supabase/candidates/app90_${batch == 'gradepending15' ? 'answers' : 'cutoffs'}_${batch}_20261206/flutter_result_fixture.json',
        ).readAsStringSync(),
      ) as Map;
      for (final item in fixture['results'] as List) {
        final summary = Map<String, dynamic>.from(item['summary'] as Map);
        final detail = Map<String, dynamic>.from(item['detail'] as Map);
        final repo = SupabaseScoringRepository(
          config,
          MockClient((request) async {
            expect(
              request.url.path,
              anyOf(
                endsWith('/list_own_mock_results'),
                endsWith('/fetch_own_mock_attempt'),
              ),
            );
            return http.Response(
              jsonEncode(
                request.url.path.endsWith('/list_own_mock_results')
                    ? [summary]
                    : detail,
              ),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
          owner: detail['user_id'] as String,
          token: 'isolated-fixture',
        );
        final record = (await repo.results(
          MockResultQuery(attemptId: summary['attempt_id'] as String),
        )).single;
        final result = await repo.resultDetail(record);
        expect(record.keyId, summary['answer_key_version_id']);
        expect(record.variant, summary['paper_variant']);
        expect(record.rawScore, detail['raw_score']);
        expect(result.result!.rawScore, record.rawScore);
        expect(record.actualGrade, isNull);
        expect(record.best, summary['grade_best']);
        expect(record.worst, summary['grade_worst']);
        if (batch == 'gradepending15') {
          expect(record.gradeKind, 'unavailable');
          expect(record.best, isNull);
          expect(record.worst, isNull);
          expect(record.basis['evidence_tier'], 'E');
        } else {
          expect(record.cutoffDescription, contains('1등급:'));
        }
        expect(
          record.gradeLabel.startsWith('예상'),
          record.gradeKind == 'estimated',
        );
        if (batch == 'choice10') {
          expect(record.variant, contains(' · 공통'));
          final lower = record.basis['lower_bounds'] as List;
          final upper = record.basis['upper_bounds'] as List;
          expect(
            List.generate(
              lower.length,
              (i) => lower[i] != upper[i],
            ).contains(true),
            isTrue,
          );
        }
      }
    });
  }
}
