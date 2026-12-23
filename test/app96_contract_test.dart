import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/analysis_evidence.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/trends/study_execution.dart';

void main() {
  test('32 metric contract and actual study trace', () {
    const input = [('a', '1'), ('b', null)];
    final all = metricDefinitions.keys
        .map((m) => observe(m, 1, 'sample', input))
        .toList();
    expect(all, hasLength(32));
    expect(
      all.where((x) => x.state == AnalysisState.withheld).map((e) => e.metric),
      ['M9', 'X4'],
    );
    expect(all.where((x) => x.value != null), hasLength(30));
    expect(
      observe('M9', 1, 'sample', input, verifiedClassification: true).value,
      isNull,
    );
    expect(
      observe(
        'M9',
        1,
        'sample',
        input.take(1),
        verifiedClassification: true,
      ).value,
      1,
    );
    expect(observe('M6', 0, 'sample', input).value, 0);
    expect(
      observe('G5', 1, 'sample', input.take(1), comparison: true).value,
      isNull,
    );
    expect(
      () => observe('G5', double.nan, 'sample', input),
      throwsFormatException,
    );
    final f = jsonDecode(
      File('test/fixtures/study_execution_v1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final study = StudyExecution.from(
      (f['rows'] as List)
          .cast<Map<String, dynamic>>()
          .map(StudyRecord.fromJson)
          .toList(),
      DateTime.parse(f['asOf'] as String).millisecondsSinceEpoch,
    );
    expect(study.evidence.last.value, 48);
    const path = String.fromEnvironment('APP96_EVIDENCE_OUTPUT');
    if (path.isNotEmpty) {
      File(path).writeAsStringSync(jsonEncode([...all, ...study.evidence]));
    }
  });
}
