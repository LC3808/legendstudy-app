import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_draft.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';

TranscriptCell cell(
  String text,
  double x,
  double y, {
  int page = 0,
  double? confidence,
}) => TranscriptCell(
  text: text,
  region: TranscriptRegion(
    page: page,
    left: x - .035,
    right: x + .035,
    top: y - .012,
    bottom: y + .012,
  ),
  confidence: confidence,
);
List<TranscriptCell> headers({int page = 0, double y = .1}) => [
  cell('교과', .1, y, page: page),
  cell('과목', .3, y, page: page),
  cell('이수단위', .5, y, page: page),
  cell('석차등급', .7, y, page: page),
  cell('성취도', .9, y, page: page),
];
List<TranscriptCell> course(
  String group,
  String name,
  String weight,
  String rank, {
  int page = 0,
  double y = .2,
  String achievement = 'A',
}) => [
  cell(group, .1, y, page: page),
  cell(name, .3, y, page: page),
  cell(weight, .5, y, page: page),
  cell(rank, .7, y, page: page),
  cell(achievement, .9, y, page: page),
];
void main() {
  const parser = TranscriptTableParser();
  test(
    'actual Android synthetic OCR omissions require review and remain null',
    () {
      final observed = jsonDecode(
        File('test/fixtures/transcript_ocr/android-mlkit-observed.json')
            .readAsStringSync(),
      ) as Map;
      final cells = (observed['cells'] as List)
          .map(
            (c) => TranscriptCell(
              text: c['text'] as String,
              region: TranscriptRegion(
                page: 0,
                left: (c['left'] as num).toDouble(),
                top: (c['top'] as num).toDouble(),
                right: (c['right'] as num).toDouble(),
                bottom: (c['bottom'] as num).toDouble(),
              ),
            ),
          )
          .toList();
      final table = parser.parse(cells, scheme: 'rank9');
      final english = table.rows.singleWhere(
        (r) => r.fields['subject_name']?.value == '영어',
      );
      expect(english.fields['credits']?.value, isNull);
      expect(english.fields['achievement']?.value, isNull);
      expect(
        english.unresolved,
        containsAll([
          'REVIEW:BLANK_CELL:credits',
          'REVIEW:BLANK_CELL:achievement',
        ]),
      );
      expect(() => english.toGradeValues(confirmed: true), throwsStateError);
      final corrected = english.withEdits({
        'credits': '3',
        'achievement': 'C',
      }, sourceConfirmed: true);
      final verified = [
        for (final row in table.rows) identical(row, english) ? corrected : row,
      ];
      expect(calculateTranscriptMean(verified, scheme: 'rank9').average, 1.9);
    },
  );
  test('geometry headers independent of token order; blanks remain null', () {
    final cells = [
      ...headers(),
      ...course('국어', '문학', '3.5', '2'),
      ...course('수학', '수학Ⅰ', '', '', y: .3),
    ];
    final p = parser.parse(cells.reversed.toList(), scheme: 'rank9');
    expect(p.rows.length, 2);
    expect(p.rows[0].fields['units']!.value, 3.5);
    expect(p.rows[1].fields['rank_grade']!.state, TranscriptValueState.blank);
    expect(() => p.rows[0].toGradeValues(confirmed: false), throwsStateError);
    expect(p.rows[0].toGradeValues(confirmed: true)['subject_name'], '문학');
    expect(p.rows[1].unresolved, contains('REVIEW:BLANK_CELL:units'));
    expect(() => p.rows[1].toGradeValues(confirmed: true), throwsStateError);
    expect(
      p.rows[1]
          .withEdits({}, sourceConfirmed: true)
          .toGradeValues(confirmed: true)['units'],
      null,
    );
  });
  test(
    'repeated headers across pages; continuation requires original review',
    () {
      final p = parser.parse([
        ...headers(),
        ...course('국어', '문학', '3', '2'),
        ...headers(page: 1),
        ...course('영어', '영어Ⅰ', '2', '3', page: 1),
        ...course('수학', '수학Ⅰ', '4', '1', page: 2),
      ], scheme: 'rank9');
      expect(p.rows.length, 3);
      expect(p.rows[1].unresolved, isEmpty);
      expect(p.rows[2].unresolved, contains('REVIEW:CONTINUATION_HEADER'));
      expect(() => p.rows[2].toGradeValues(confirmed: true), throwsStateError);
      expect(
        p.rows[2].withEdits({}, sourceConfirmed: true).unresolved,
        isEmpty,
      );
    },
  );
  test('OCR letter, dash, compound numeric cell require actual edits', () {
    final p = parser.parse([
      ...headers(),
      ...course('수학', '수학', 'O', '-', achievement: 'A/B'),
    ], scheme: 'rank5');
    final r = p.rows.single;
    expect(r.unresolved, contains('AMBIGUOUS:units'));
    expect(r.withEdits({}, sourceConfirmed: true).unresolved, isNotEmpty);
    final fixed = r.withEdits({
      'units': '3',
      'rank_grade': '2',
      'achievement': 'A',
    }, sourceConfirmed: true);
    expect(fixed.toGradeValues(confirmed: true)['rank_grade'], 2);
    expect(() => r.withEdits({'invented': '3'}), throwsFormatException);
  });
  test('5 and 9 grade numeric bounds and achievement only', () {
    final five = parser
        .parse([...headers(), ...course('영어', '영어', '2', '6')], scheme: 'rank5')
        .rows
        .single;
    expect(five.unresolved, contains('AMBIGUOUS:rank_grade'));
    final nine = parser
        .parse([...headers(), ...course('영어', '영어', '2', '9')], scheme: 'rank9')
        .rows
        .single;
    expect(nine.unresolved, isEmpty);
    final achievement = parser
        .parse([
          ...headers(),
          ...course('영어', '영어', '2', '', achievement: 'A'),
        ], scheme: 'achievement')
        .rows
        .single;
    expect(achievement.unresolved, isEmpty);
    expect(achievement.toGradeValues(confirmed: true)['rank_grade'], null);
  });
  test('not taken never becomes numeric zero and cannot save as course', () {
    final r = parser
        .parse([
          ...headers(),
          ...course('영어', '미수강', '', '', achievement: ''),
        ], scheme: 'rank9')
        .rows
        .single;
    expect(r.notTaken, isTrue);
    expect(r.fields['units']!.value, null);
    expect(() => r.toGradeValues(confirmed: true), throwsStateError);
    final explicitlyCorrected = r.withEdits(
      {'subject_name': '영어Ⅰ', 'units': '2', 'rank_grade': '3'},
      notTaken: false,
      sourceConfirmed: true,
    );
    expect(explicitlyCorrected.toGradeValues(confirmed: true)['rank_grade'], 3);
  });
  test(
    'low confidence and duplicate cell require review; no geometric guesses',
    () {
      final p = parser.parse([
        ...headers(),
        ...course('수학', '수학', '2', '3'),
        cell('추가', .3, .2, confidence: .2),
      ], scheme: 'rank9');
      expect(p.rows.single.unresolved, contains('REVIEW:LOW_CONFIDENCE'));
      expect(
        p.rows.single.unresolved,
        contains('REVIEW:MULTIPLE_CELLS:subject_name'),
      );
    },
  );
  test(
    'reported group means are not per-course grades or verified without basis',
    () {
      final p = parser.parse([
        ...headers(),
        ...course('국어', '문학', '7', '1'),
        ...course('수학', '수학', '1', '2', y: .3),
        ...course('', '국영수 평균', '', '1.13', y: .4, achievement: ''),
      ], scheme: 'rank9');
      expect(p.rows.length, 2);
      expect(p.reportedMeans.length, 1);
      expect(p.reportedMeans.single.subjectGroups, {'국어', '영어', '수학'});
      final unresolved = compareTranscriptMeans(
        p.rows,
        p.reportedMeans,
        scheme: 'rank9',
      ).single;
      expect(unresolved.recalculated, 1.13);
      expect(unresolved.status, 'unresolved_basis');
      final confirmed = ReportedTranscriptMean(
        label: '국영수 평균',
        scheme: 'rank9',
        subjectGroups: {'국어', '영어', '수학'},
        average: 1.13,
        source: [],
        method: 'weighted_rank_v1',
        scope: 'selected_rows',
      );
      expect(
        compareTranscriptMeans(p.rows, [
          confirmed,
        ], scheme: 'rank9').single.status,
        'match',
      );
      final mismatch = ReportedTranscriptMean(
        label: '국수 평균',
        scheme: 'rank9',
        subjectGroups: {'국어', '수학'},
        average: 2,
        source: [],
        method: 'weighted_rank_v1',
        scope: 'selected_rows',
      );
      expect(
        compareTranscriptMeans(p.rows, [
          mismatch,
        ], scheme: 'rank9').single.status,
        'different',
      );
    },
  );
  test('means never mix scales, unknown/blank weights block validation', () {
    final nine = parser.parse([
      ...headers(),
      ...course('수학', '수학', '1', '9'),
    ], scheme: 'rank9').rows;
    final five = parser.parse([
      ...headers(),
      ...course('수학', '수학', '1', '1'),
      ...course('수학', '미입력', '', '2', y: .3),
    ], scheme: 'rank5').rows;
    final m = ReportedTranscriptMean(
      label: '수학 평균',
      scheme: 'rank5',
      subjectGroups: {'수학'},
      average: 1,
      source: [],
      method: 'weighted_rank_v1',
      scope: 'selected_rows',
    );
    final comparison = compareTranscriptMeans(
      [...nine, ...five],
      [m],
      scheme: 'rank5',
    ).single;
    expect(comparison.recalculated, 1);
    expect(comparison.missingCount, 1);
    expect(comparison.status, 'unresolved_basis');
  });
  test('invalid geometry is flagged; no rows created from missing headers', () {
    final p = parser.parse([
      const TranscriptCell(
        text: '2',
        region: TranscriptRegion(
          page: 0,
          left: -.1,
          top: 0,
          right: 1,
          bottom: 1,
        ),
      ),
    ], scheme: 'rank5');
    expect(p.issues, contains('INVALID_GEOMETRY'));
    expect(p.canConfirm, isFalse);
  });

  test('actual macOS Vision boxes from synthetic printed table parse three rows', () {
    // Observed macOS Vision output, 2026-12-12; synthetic printed fixture only.
    // This is a regression snapshot, not an iOS/Android/student accuracy claim.
    final observed = jsonDecode(
      r'''[{"bottom":0.09999999999999998,"confidence":0.5,"confidenceScope":"line","left":0.01598837173262308,"right":0.04750000036040018,"text":"합성","top":0.06000000000000005},{"bottom":0.09999999999999998,"confidence":0.5,"confidenceScope":"line","left":0.050625,"right":0.10375,"text":"성적표","top":0.06000000000000005},{"bottom":0.09999999999999998,"confidence":0.5,"confidenceScope":"line","left":0.12875,"right":0.16625,"text":"실제","top":0.06000000000000005},{"bottom":0.09999999999999998,"confidence":0.5,"confidenceScope":"line","left":0.169375,"right":0.206875,"text":"학생","top":0.06000000000000005},{"bottom":0.09999999999999998,"confidence":0.5,"confidenceScope":"line","left":0.21,"right":0.244375,"text":"자료","top":0.06000000000000005},{"bottom":0.09999999999999998,"confidence":0.5,"confidenceScope":"line","left":0.24749999954924476,"right":0.2921511597894181,"text":"아님","top":0.06000000000000005},{"bottom":0.24,"confidence":1,"confidenceScope":"line","left":0.017441861153353708,"right":0.055232557774294866,"text":"교과","top":0.20199999999999996},{"bottom":0.24,"confidence":0.30000001192092896,"confidenceScope":"line","left":0.12209302370502559,"right":0.16133720819904415,"text":"과목","top":0.20199999999999996},{"bottom":0.24,"confidence":1,"confidenceScope":"line","left":0.22965116321933357,"right":0.2659883719671974,"text":"학점","top":0.20199999999999996},{"bottom":0.24,"confidence":0.30000001192092896,"confidenceScope":"line","left":0.33430232641199686,"right":0.3909883701513157,"text":"원점수","top":0.20199999999999996},{"bottom":0.37906976690335614,"confidence":1,"confidenceScope":"line","left":0.017441860577178055,"right":0.053779069325041826,"text":"국어","top":0.34186046590848307},{"bottom":0.37906976667683856,"confidence":1,"confidenceScope":"line","left":0.12354651242457926,"right":0.16133720904552043,"text":"국어","top":0.3418604656819655},{"bottom":0.37441860465116283,"confidence":1,"confidenceScope":"line","left":0.22965116299418603,"right":0.24273255808139535,"text":"3","top":0.3465116284651162},{"bottom":0.379069767042287,"confidence":1,"confidenceScope":"line","left":0.334302325688639,"right":0.36191860481385263,"text":"85","top":0.34186046604741405},{"bottom":0.519,"confidence":0.5,"confidenceScope":"line","left":0.017441861180808482,"right":0.05523255780174965,"text":"수학","top":0.481},{"bottom":0.519,"confidence":1,"confidenceScope":"line","left":0.12209302370502559,"right":0.16133720819904415,"text":"수학","top":0.481},{"bottom":0.5162790697674419,"confidence":1,"confidenceScope":"line","left":0.22965116297757476,"right":0.24563953484219264,"text":"4","top":0.4837209306976744},{"bottom":0.519,"confidence":0.30000001192092896,"confidenceScope":"line","left":0.33284883695144357,"right":0.3604651160766572,"text":"91","top":0.481},{"bottom":0.6581395340116484,"confidence":1,"confidenceScope":"line","left":0.017441860766571993,"right":0.05377906951443576,"text":"영어","top":0.6209302330167753},{"bottom":0.6581395343346458,"confidence":1,"confidenceScope":"line","left":0.12354651172345182,"right":0.1598837204713156,"text":"영어","top":0.6209302333397727},{"bottom":0.6534883713372094,"confidence":1,"confidenceScope":"line","left":0.2296511628997093,"right":0.24273255792151166,"text":"3","top":0.6232558139534884},{"bottom":0.656,"confidence":1,"confidenceScope":"line","left":0.3343023251733505,"right":0.36046511642548673,"text":"78","top":0.623},{"bottom":0.24,"confidence":1,"confidenceScope":"line","left":0.44186046581479377,"right":0.4796511624357349,"text":"평균","top":0.20199999999999996},{"bottom":0.3860465121158334,"confidence":1,"confidenceScope":"line","left":0.4389534889829132,"right":0.4854651152265045,"text":"70.2","top":0.3369999995120736},{"bottom":0.5260000001714094,"confidence":1,"confidenceScope":"line","left":0.4404069778999559,"right":0.4869186041435472,"text":"68.4","top":0.4767441865727766},{"bottom":0.663,"confidence":1,"confidenceScope":"line","left":0.44040697657908395,"right":0.48401162707652046,"text":"65.7","top":0.616},{"bottom":0.24,"confidence":0.30000001192092896,"confidenceScope":"line","left":0.5458333392234103,"right":0.6117187495322481,"text":"표준편차","top":0.19300000000000006},{"bottom":0.24,"confidence":0.30000001192092896,"confidenceScope":"line","left":0.6410937497222222,"right":0.7124999997222222,"text":"성취도","top":0.19300000000000006},{"bottom":0.384,"confidence":1,"confidenceScope":"line","left":0.543604649981531,"right":0.5886627907362307,"text":"10.5","top":0.33699999999999997},{"bottom":0.3744186041085271,"confidence":1,"confidenceScope":"line","left":0.6482558141230619,"right":0.6715116276889534,"text":"B","top":0.3418604651162791},{"bottom":0.5232558137760607,"confidence":1,"confidenceScope":"line","left":0.545058139672927,"right":0.5857558144242089,"text":"15.2","top":0.47900000017742783},{"bottom":0.5186046511627908,"confidence":1,"confidenceScope":"line","left":0.6482558142684108,"right":0.6773255812257751,"text":"A","top":0.4813953494573644},{"bottom":0.663,"confidence":0.30000001192092896,"confidenceScope":"line","left":0.5450581400686237,"right":0.5813953488164875,"text":"11.1","top":0.616},{"bottom":0.6534883716666667,"confidence":0.5,"confidenceScope":"line","left":0.6555232561531007,"right":0.6758720930232558,"text":"C","top":0.6232558140310077},{"bottom":0.24,"confidence":1,"confidenceScope":"line","left":0.7616279088539097,"right":0.8328488360923741,"text":"수강자수","top":0.20199999999999996},{"bottom":0.37906976609490173,"confidence":1,"confidenceScope":"line","left":0.7572674419750061,"right":0.7936046507228699,"text":"120","top":0.3395348845031049},{"bottom":0.521,"confidence":1,"confidenceScope":"line","left":0.7558139539789052,"right":0.7936046505998463,"text":"120","top":0.479},{"bottom":0.6581395343346459,"confidence":1,"confidenceScope":"line","left":0.7558139533224284,"right":0.7906976741972147,"text":"118","top":0.6209302333397728},{"bottom":0.23970733874626493,"confidence":1,"confidenceScope":"line","left":0.8662453976919818,"right":0.9404406467726397,"text":"석차등급","top":0.2021531261760745},{"bottom":0.37441860465116283,"confidence":1,"confidenceScope":"line","left":0.8677325583430232,"right":0.8808139534302325,"text":"2","top":0.3465116284651162},{"bottom":0.5139534879069768,"confidence":1,"confidenceScope":"line","left":0.8662790700944768,"right":0.8793604651162791,"text":"1","top":0.4837209305232557},{"bottom":0.6534883715348837,"confidence":1,"confidenceScope":"line","left":0.8677325581976745,"right":0.8808139532848839,"text":"3","top":0.6255813953488372}]''',
    ) as List;
    final cells = observed.map((item) {
      final c = item as Map;
      return TranscriptCell(
        text: c['text'] as String,
        confidence: (c['confidence'] as num?)?.toDouble(),
        region: TranscriptRegion(
          page: 0,
          left: (c['left'] as num).toDouble(),
          top: (c['top'] as num).toDouble(),
          right: (c['right'] as num).toDouble(),
          bottom: (c['bottom'] as num).toDouble(),
        ),
      );
    }).toList();
    final parsed = parser.parse(cells, scheme: 'rank9');
    expect(parsed.rows.length, 3);
    final expected = [
      ['국어', 3, 85, 70.2, 10.5, 'B', 120, 2],
      ['수학', 4, 91, 68.4, 15.2, 'A', 120, 1],
      ['영어', 3, 78, 65.7, 11.1, 'C', 118, 3],
    ];
    const keys = [
      'subject_name',
      'credits',
      'raw_score',
      'mean',
      'stddev',
      'achievement',
      'enrollment_count',
      'rank_grade',
    ];
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < keys.length; j++) {
        expect(
          parsed.rows[i].fields[keys[j]]?.value,
          expected[i][j],
          reason: 'row $i ${keys[j]}',
        );
      }
    }
    expect(parsed.rows.first.unresolved, contains('REVIEW:HEADER_CONFIDENCE'));
    final reviewed = parsed.rows
        .map((r) => r.withEdits({}, sourceConfirmed: true))
        .toList();
    final average = calculateTranscriptMean(
      reviewed,
      scheme: 'rank9',
      subjectGroups: {'국어', '영어', '수학'},
    );
    expect(average.average, 1.9);
    expect(average.eligibleCount, 3);
  });
  test('per-row scheme correction never converts achievements into rank', () {
    final row = parser
        .parse([...headers(), ...course('국어', '문학', '2', '3')], scheme: 'rank9')
        .rows
        .single;
    final changed = row.withScheme('achievement');
    expect(changed.unresolved, contains('AMBIGUOUS:rank_grade'));
    final cleared = changed.withEdits({'rank_grade': ''});
    expect(cleared.toGradeValues(confirmed: true)['rank_grade'], null);
    expect(
      calculateTranscriptMean([cleared], scheme: 'achievement').average,
      null,
    );
  });

  test(
    'combined score and achievement columns preserve the exact source cell',
    () {
      final h = [
        cell('과목', .1, .1),
        cell('학점', .3, .1),
        cell('원점수/과목평균(표준편차)', .5, .1),
        cell('성취도(수강자수)', .7, .1),
        cell('석차등급', .9, .1),
      ];
      final source = cell('85 / 70.2 (10.5)', .5, .2);
      final p = parser.parse([
        ...h,
        cell('국어', .1, .2),
        cell('3', .3, .2),
        source,
        cell('B(120)', .7, .2),
        cell('2', .9, .2),
      ], scheme: 'rank9');
      final r = p.rows.single;
      expect(r.unresolved, isEmpty);
      expect(r.fields['raw_score']!.value, 85);
      expect(r.fields['mean']!.value, 70.2);
      expect(r.fields['stddev']!.value, 10.5);
      expect(r.fields['enrollment_count']!.value, 120);
      expect(r.fields['achievement']!.value, 'B');
      expect(identical(r.fields['mean']!.source.single, source), isTrue);
      expect(r.fields['stddev']!.source.single.text, '85 / 70.2 (10.5)');
      final bad = parser
          .parse([
            ...h,
            cell('국어', .1, .2),
            cell('3', .3, .2),
            cell('85/70.2(?)', .5, .2),
            cell('B(O)', .7, .2),
            cell('2', .9, .2),
          ], scheme: 'rank9')
          .rows
          .single;
      expect(bad.unresolved, contains('AMBIGUOUS:stddev'));
      expect(bad.unresolved, contains('AMBIGUOUS:enrollment_count'));
    },
  );
  test('two-line combined headers recognized only by exact grammar', () {
    final h = [
      cell('과목', .1, .1),
      cell('학점', .3, .1),
      cell('원점수/과목평균', .5, .1),
      cell('성취도', .7, .1),
      cell('석차등급', .9, .1),
      cell('(표준편차)', .5, .13),
      cell('(수강자수)', .7, .13),
    ];
    final p = parser.parse([
      ...h,
      cell('수학', .1, .22),
      cell('4', .3, .22),
      cell('91/68.4(15.2)', .5, .22),
      cell('A(120)', .7, .22),
      cell('1', .9, .22),
    ], scheme: 'rank9');
    expect(p.rows.length, 1);
    expect(p.rows.single.fields['mean']!.value, 68.4);
    expect(p.rows.single.fields['enrollment_count']!.value, 120);
    expect(p.rows.single.unresolved, isEmpty);
  });
  test(
    'split horizontal header tokens combine without merging unrelated columns',
    () {
      final p = parser.parse([
        cell('과목', .1, .1),
        cell('학점', .3, .1),
        cell('원점수/', .44, .1),
        cell('과목평균', .5, .1),
        cell('(표준편차)', .56, .1),
        cell('석차등급', .9, .1),
        cell('영어', .1, .2),
        cell('2', .3, .2),
        cell('78/65.7(11.1)', .5, .2),
        cell('3', .9, .2),
      ], scheme: 'rank9');
      expect(p.rows.single.fields['stddev']!.value, 11.1);
      expect(p.rows.single.unresolved, isEmpty);
    },
  );
  test('unknown header and extra numeric column cannot silently confirm', () {
    final p = parser.parse([
      ...headers(),
      cell('알수없는수치', .6, .1),
      ...course('국어', '문학', '3', '2'),
      cell('17', .6, .2),
    ], scheme: 'rank9');
    final r = p.rows.single;
    final key = r.fields.keys.singleWhere((k) => k.startsWith('unmapped:'));
    expect(r.unresolved, contains('UNMAPPED_COLUMN:$key'));
    expect(
      () =>
          r.withEdits({}, sourceConfirmed: true).toGradeValues(confirmed: true),
      throwsStateError,
    );
    final excluded = r.withEdits(
      {},
      excludedColumns: {key},
      sourceConfirmed: true,
    );
    expect(excluded.toGradeValues(confirmed: true)['rank_grade'], 2);
    final mapped = r.withEdits(
      {},
      columnMappings: {key: 'mean'},
      sourceConfirmed: true,
    );
    expect(mapped.toGradeValues(confirmed: true)['mean'], 17);
  });
  test('duplicate rows and wrapped subject fragments require explicit source review', () {
    final duplicated = parser.parse([
      ...headers(),
      ...course('국어', '문학', '3', '2'),
      ...course('국어', '문학', '3', '2', y: .3),
    ], scheme: 'rank9');
    expect(duplicated.rows.last.unresolved, contains('REVIEW:DUPLICATE_ROW'));
    expect(
      () => duplicated.rows.last.toGradeValues(confirmed: true),
      throwsStateError,
    );
    final wrapped = parser.parse([
      ...headers(),
      ...course('영어', '영어 독해', '3', '2'),
      cell('와 작문', .3, .23),
    ], scheme: 'rank9');
    expect(
      wrapped.rows.first.unresolved,
      contains('REVIEW:POSSIBLE_WRAPPED_SUBJECT'),
    );
    expect(
      wrapped.rows.last.unresolved,
      contains('REVIEW:EMPTY_RESULT_OR_WRAPPED_SUBJECT'),
    );
  });
  test('all-row reported average needs explicit all_selected_rows scope', () {
    final rows = parser.parse([
      ...headers(),
      ...course('국어', '문학', '3', '2'),
    ], scheme: 'rank9').rows;
    final unknown = ReportedTranscriptMean(
      label: '기재 평균',
      scheme: 'rank9',
      subjectGroups: {},
      average: 2,
      source: [],
      method: 'weighted_rank_v1',
    );
    final explicit = ReportedTranscriptMean(
      label: '전체 평균',
      scheme: 'rank9',
      subjectGroups: {},
      average: 2,
      source: [],
      method: 'weighted_rank_v1',
      scope: 'all_selected_rows',
    );
    expect(
      compareTranscriptMeans(rows, [unknown], scheme: 'rank9').single.status,
      'unresolved_basis',
    );
    expect(
      compareTranscriptMeans(rows, [explicit], scheme: 'rank9').single.status,
      'match',
    );
  });

  test('actual composite Vision31 fixture preserves every course field', () {
    final observed = jsonDecode(
      File('test/fixtures/transcript_ocr/composite-vision-observed.json')
          .readAsStringSync(),
    ) as Map;
    expect(observed['actual_ocr'], isTrue);
    expect(observed['synthetic'], isTrue);
    final cells = (observed['cells'] as List).map((item) {
      final c = item as Map;
      return TranscriptCell(
        text: c['text'] as String,
        confidence: (c['confidence'] as num?)?.toDouble(),
        region: TranscriptRegion(
          page: 0,
          left: (c['left'] as num).toDouble(),
          top: (c['top'] as num).toDouble(),
          right: (c['right'] as num).toDouble(),
          bottom: (c['bottom'] as num).toDouble(),
        ),
      );
    }).toList();
    expect(cells.length, 31);
    final parsed = parser.parse(cells, scheme: 'rank9');
    expect(parsed.rows.length, 3);
    final expected = [
      ['국어', 3, 85, 70.2, 10.5, 'B', 120, 2],
      ['수학', 4, 91, 68.4, 15.2, 'A', 120, 1],
      ['영어', 3, 78, 65.7, 11.1, 'C', 118, 3],
    ];
    const keys = [
      'subject_name',
      'credits',
      'raw_score',
      'mean',
      'stddev',
      'achievement',
      'enrollment_count',
      'rank_grade',
    ];
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < keys.length; j++) {
        expect(
          parsed.rows[i].fields[keys[j]]?.value,
          expected[i][j],
          reason: 'observed composite row $i ${keys[j]}',
        );
      }
    }
    expect(
      parsed.rows.first.fields['mean']!.source.single.text,
      '85/70.2(10.5)',
    );
    expect(
      parsed.rows.first.fields['enrollment_count']!.source.single.text,
      'B(120)',
    );
    final reviewed = parsed.rows
        .map((r) => r.withEdits({}, sourceConfirmed: true))
        .toList();
    expect(calculateTranscriptMean(reviewed, scheme: 'rank9').average, 1.9);
  });
  test('unreviewed row blocks reported mean match even when partial mean coincides', () {
    final valid = parser
        .parse([...headers(), ...course('국어', '문학', '3', '2')], scheme: 'rank9')
        .rows
        .single;
    final pending = TranscriptTableRow(
      scheme: valid.scheme,
      fields: valid.fields,
      source: valid.source,
      issues: ['REVIEW:LOW_CONFIDENCE'],
    );
    final reported = ReportedTranscriptMean(
      label: '전체 평균',
      scheme: 'rank9',
      subjectGroups: {},
      average: 2,
      source: [],
      method: 'weighted_rank_v1',
      scope: 'all_selected_rows',
    );
    final comparison = compareTranscriptMeans(
      [valid, pending],
      [reported],
      scheme: 'rank9',
    ).single;
    expect(comparison.recalculated, 2);
    expect(comparison.eligibleCount, 1);
    expect(comparison.missingCount, 1);
    expect(comparison.status, 'unresolved_basis');
    final reviewed = pending.withEdits({}, sourceConfirmed: true);
    expect(
      compareTranscriptMeans(
        [valid, reviewed],
        [reported],
        scheme: 'rank9',
      ).single.status,
      'match',
    );
  });
}
