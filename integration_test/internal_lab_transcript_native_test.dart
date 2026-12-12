import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:legendstudy_app/features/internal_grades/device_transcript_ocr.dart';
import 'package:legendstudy_app/features/internal_grades/transcript_table.dart';

/// Only the checked-in synthetic-table.png may be supplied. No backend, account,
/// camera permission, original persistence, paid AI or mocked OCR channel.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const fixture = String.fromEnvironment('INTERNAL_LAB_OCR_FIXTURE_B64');
  testWidgets(
    'native geometry OCR extracts the synthetic Korean transcript',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('합성 성적표 기기 OCR 검증'))),
        ),
      );
      final pages = await DeviceTranscriptGeometryReader().readPages([
        base64Decode(fixture),
      ]);
      expect(pages, hasLength(1));
      final page = pages.single;
      expect(page.engineVersion, isNotEmpty);
      expect(page.engineVersion.contains('synthetic'), false);
      expect(page.width, 1600);
      expect(page.height, 1000);
      expect(page.cells, isNotEmpty);
      expect(page.cells.every((c) => c.region.valid), true);
      final table = const TranscriptTableParser().parse(
        page.cells,
        scheme: 'rank9',
      );
      expect(table.rows, hasLength(3));
      final expected = <String, Map<String, Object>>{
        '국어': {
          'credits': 3,
          'raw_score': 85,
          'mean': 70.2,
          'stddev': 10.5,
          'achievement': 'B',
          'enrollment_count': 120,
          'rank_grade': 2,
        },
        '수학': {
          'credits': 4,
          'raw_score': 91,
          'mean': 68.4,
          'stddev': 15.2,
          'achievement': 'A',
          'enrollment_count': 120,
          'rank_grade': 1,
        },
        '영어': {
          'credits': 3,
          'raw_score': 78,
          'mean': 65.7,
          'stddev': 11.1,
          'achievement': 'C',
          'enrollment_count': 118,
          'rank_grade': 3,
        },
      };
      var matched = 0;
      final missing = <String>[];
      final corrected = <TranscriptTableRow>[];
      for (final entry in expected.entries) {
        final row = table.rows.singleWhere(
          (r) => r.fields['subject_name']?.value == entry.key,
        );
        expect(row.fields['subject_group']?.value, entry.key);
        matched += 2;
        for (final field in entry.value.entries) {
          final actual = row.fields[field.key]?.value;
          final id = '${entry.key}/${field.key}';
          if (actual == null) {
            // Observed ML Kit omissions are measured, not filled or advertised
            // as accurate. Unexpected additional misses still fail this test.
            expect({'영어/credits', '영어/achievement'}, contains(id));
            expect(row.unresolved, contains('REVIEW:BLANK_CELL:${field.key}'));
            expect(() => row.toGradeValues(confirmed: true), throwsStateError);
            missing.add(id);
          } else {
            expect(actual, field.value, reason: id);
            matched++;
          }
        }
        expect(() => row.toGradeValues(confirmed: false), throwsStateError);
        corrected.add(
          row.withEdits(
            entry.key == '영어' ? {'credits': '3', 'achievement': 'C'} : {},
            sourceConfirmed: true,
          ),
        );
      }
      expect(matched + missing.length, 27);
      expect(calculateTranscriptMean(corrected, scheme: 'rank9').average, 1.9);
      binding.reportData = {
        'fixture': 'synthetic-table.png',
        'real_student_data': false,
        'engine': page.engineVersion,
        'width': page.width,
        'height': page.height,
        'observed_cells': page.cells.length,
        'parsed_rows': table.rows.length,
        'expected_source_cells': 27,
        'matched_source_cells': matched,
        'missing_fields': missing,
        'coverage': matched / 27,
        'full_automatic_accuracy': missing.isEmpty,
        'weighted_mean_after_explicit_synthetic_user_correction': 1.9,
        'user_confirmation_still_required': true,
        'scope': 'single synthetic raster fixture; not general OCR accuracy or camera E2E',
      };
      debugPrint('SYNTHETIC_OCR_METRICS:${jsonEncode(binding.reportData)}');
    },
    skip: fixture.isEmpty,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
