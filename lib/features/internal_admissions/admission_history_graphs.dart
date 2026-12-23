import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../internal_grades/lab_presentation.dart';
import 'admission_charts.dart';

/// Only same-source/table/year population counts or explicitly verified score
/// contracts may share a comparison. Missing/conflicting cells remain absent.
List<Map<String, dynamic>> comparableAdmissionRows(
  List<Map<String, dynamic>> records,
  Map<String, dynamic> anchor,
) {
  final route = anchor['route'] as Map;
  final loc = anchor['locator'] as Map;
  final metric = anchor['metric_key'];
  if (!['recruitment_places', 'competition_ratio'].contains(metric)) return [];
  return records.where((r) {
    final other = r['route'] as Map;
    final location = r['locator'] as Map;
    final value = double.tryParse('${r['value']}');
    return r['metric_key'] == metric &&
        r['unit'] == anchor['unit'] &&
        r['value_status'] == 'reported' &&
        value != null &&
        value.isFinite &&
        value >= 0 &&
        other['university_id'] == route['university_id'] &&
        other['campus'] == route['campus'] &&
        other['admission_year'] == route['admission_year'] &&
        r['source_id'] == anchor['source_id'] &&
        location['section'] == loc['section'] &&
        location['table_index'] == loc['table_index'];
  }).toList();
}

class AdmissionHistoryGraphs extends StatefulWidget {
  const AdmissionHistoryGraphs({
    super.key,
    required this.records,
    required this.selected,
  });
  final List<Map<String, dynamic>> records, selected;
  @override
  State<AdmissionHistoryGraphs> createState() => _AdmissionHistoryGraphsState();
}

class _AdmissionHistoryGraphsState extends State<AdmissionHistoryGraphs> {
  String metric = 'competition_ratio';
  bool departments = true;
  @override
  Widget build(BuildContext context) {
    final available = widget.selected
        .map((r) => r['metric_key'])
        .where(
          (key) =>
              const ['competition_ratio', 'recruitment_places'].contains(key),
        )
        .toSet();
    if (available.isEmpty) return const SizedBox.shrink();
    final activeMetric = available.contains(metric) ? metric : available.first;
    final chipStyle = Theme.of(context).textTheme.bodyMedium!
        .merge(AppTokens.secondary);
    final anchors = widget.selected
        .where((r) => r['metric_key'] == activeMetric)
        .toList();
    if (anchors.isEmpty) return const SizedBox.shrink();
    final anchor = anchors.first;
    final route = anchor['route'] as Map;
    final series = admissionPublishedSeries(widget.records, anchor);
    final rows = comparableAdmissionRows(widget.records, anchor).where((r) {
      final candidate = r['route'] as Map;
      return departments
          ? candidate['track'] == route['track']
          : candidate['unit'] == route['unit'];
    }).toList();
    // Ambiguous duplicate routes are not silently summed or averaged.
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final label = '${(r['route'] as Map)[departments ? 'unit' : 'track']}';
      grouped.putIfAbsent(label, () => []).add(r);
    }
    final unique = grouped.entries.where((e) => e.value.length == 1).toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final shown = unique.take(8).toList();
    final maximum = shown.fold<double>(1, (v, e) {
      final n = double.parse('${e.value.single['value']}');
      return n > v ? n : v;
    });
    return Padding(
      padding: const EdgeInsets.only(bottom: LabSpace.section),
      child: LabSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('공개 지표 비교', style: LabText.card),
            const SizedBox(height: LabSpace.gap),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in [
                  ('competition_ratio', '경쟁률'),
                  ('recruitment_places', '모집인원'),
                ])
                  ChoiceChip(
                    label: Text(item.$2, style: chipStyle),
                    selected: activeMetric == item.$1,
                    onSelected: available.contains(item.$1)
                        ? (_) => setState(() => metric = item.$1)
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: LabSpace.button),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text('전형별', style: chipStyle),
                  selected: !departments,
                  onSelected: (_) => setState(() => departments = false),
                ),
                ChoiceChip(
                  label: Text('학과별', style: chipStyle),
                  selected: departments,
                  onSelected: (_) => setState(() => departments = true),
                ),
              ],
            ),
            const SizedBox(height: LabSpace.caption),
            Text(
              '${route['admission_year']}학년도 · ${departments ? route['track'] : route['unit']}',
              style: AppTokens.caption,
            ),
            if (shown.length < 2)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '같은 학년도에 비교할 다른 ${departments ? "학과" : "전형"} 자료가 없어요.',
                ),
              )
            else
              for (final entry in shown)
                Padding(
                  padding: const EdgeInsets.only(top: LabSpace.gap),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(entry.key, style: AppTokens.secondary),
                      Text(
                        '${entry.value.single['value']} ${anchor['unit']}',
                        style: LabText.card,
                      ),
                      AdmissionImprovementBar(
                        value: double.parse('${entry.value.single['value']}'),
                        maximum: maximum,
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: LabSpace.gap),
            Text(
              '동일 원문 표의 공개값${unique.length > 8 ? ' · 가나다순 8개 표시' : ''} · 미공개 값 제외',
              style: AppTokens.caption,
            ),
            if (series.isNotEmpty)
              if (anchor['comparison_contract'] case {
                'series_note': String note,
              })
                Text(note, style: AppTokens.caption),
            if (series.isNotEmpty)
              AdmissionPublishedTrend(
                points: series,
                onYear: (y) => _yearDetail(context, widget.records, anchor, y),
                unit: '${anchor['unit']}',
                label:
                    '${route['unit']} · ${route['track']} · ${activeMetric == 'competition_ratio' ? '경쟁률' : '모집인원'}',
              ),
          ],
        ),
      ),
    );
  }
}

/// Exact published names only: a descriptive history, never a cross-year
/// eligibility/equivalence claim. Unknown years break the plotted line.
List<LabGradePoint> admissionPublishedSeries(
  List<Map<String, dynamic>> rows,
  Map<String, dynamic> anchor,
) {
  final a = anchor['route'] as Map;
  final extra = [
    'effective_competition_ratio',
    'minimum_met_rate',
  ].contains(anchor['metric_key']);
  if (extra) {
    final c = anchor['comparison_contract'];
    if (c is! Map ||
        c['official_series_id'] is! String ||
        c['basis'] is! String) {
      return [];
    }
  } else if (![
    'competition_ratio',
    'recruitment_places',
  ].contains(anchor['metric_key'])) {
    return [];
  }
  final strict = anchor.containsKey('comparison_contract');
  if (strict &&
      [
        anchor['unit'],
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
      ].any((v) => v is! String || v.trim().isEmpty)) {
    return [];
  }
  final contract = anchor['comparison_contract'];
  final seriesId = contract is Map ? contract['official_series_id'] : null;
  final byYear = <int, List<double?>>{};
  for (final row in rows) {
    final r = row['route'] as Map;
    if (row['metric_key'] != anchor['metric_key'] ||
        row['unit'] != anchor['unit'] ||
        [
          'university_id',
          'campus',
          'unit',
          'track',
          'applicant_scope',
          'phase',
          'selection_type',
        ].any((k) => r[k] != a[k])) {
      continue;
    }
    final value = double.tryParse('${row['value']}');
    final other = row['comparison_contract'];
    if (extra &&
        (other is! Map ||
            contract is! Map ||
            other['basis'] != contract['basis'] ||
            row['metric_key'] == 'minimum_met_rate' && (value ?? 101) > 100)) {
      return [];
    }
    if ((contract is Map && contract.containsKey('official_series_id')) ||
        (other is Map && other.containsKey('official_series_id'))) {
      if (seriesId is! String ||
          seriesId.trim().isEmpty ||
          other is! Map ||
          other['official_series_id'] != seriesId) {
        return [];
      }
    }
    if (strict &&
        (row['source_url'] is! String ||
            (row['source_url'] as String).trim().isEmpty ||
            row['value_status'] != 'reported' ||
            r['admission_year'] is! int ||
            (r['admission_year'] as int) < 1 ||
            (r['admission_year'] as int) > 9999 ||
            byYear.containsKey(r['admission_year']) ||
            value == null ||
            !value.isFinite ||
            !RegExp(r'^\d+(?:\.\d+)?$').hasMatch('${row['value']}') ||
            (row['metric_key'] == 'recruitment_places' &&
                (value > 9007199254740991 || value != value.truncate())))) {
      return [];
    }
    byYear
        .putIfAbsent(r['admission_year'] as int, () => [])
        .add(
          row['value_status'] == 'reported' &&
                  value != null &&
                  value.isFinite &&
                  value >= 0
              ? value
              : null,
        );
  }
  if (byYear.length < 2) return [];
  final years = byYear.keys.toList()..sort();
  return [
    for (var y = years.first; y <= years.last; y++)
      LabGradePoint('$y', byYear[y]?.length == 1 ? byYear[y]!.single : null, y),
  ];
}

void _yearDetail(
  BuildContext context,
  List<Map<String, dynamic>> rows,
  Map<String, dynamic> anchor,
  String year,
) {
  final a = anchor['route'] as Map;
  final matches = rows.where((r) {
    final other = r['route'] as Map;
    return r['metric_key'] == anchor['metric_key'] &&
        r['unit'] == anchor['unit'] &&
        '${other['admission_year']}' == year &&
        [
          'university_id',
          'campus',
          'unit',
          'track',
          'applicant_scope',
          'phase',
          'selection_type',
        ].every((k) => other[k] == a[k]);
  }).toList();
  if (matches.length != 1) return;
  final r = matches.single;
  final l = r['locator'] as Map;
  final c = r['comparison_contract'] as Map?;
  showLabDetails(
    context,
    '$year학년도 · ${a['unit']}',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${a["track"]} · ${r["value"]} ${r["unit"]}'),
        if (c?['basis'] is String) Text('${c?["basis"]}'),
        Text(
          '${r["source_id"]} · ${l["pdf_page"] == null ? l["section"] : "PDF ${l["pdf_page"]}쪽"} · 표 ${l["table_index"]} · ${l["section"] == "PDF text line" ? "추출 줄" : "행"} ${l["row_index"]} · 열 ${l["column_index"]}',
        ),
        SelectableText('${r["source_url"]}'),
      ],
    ),
  );
}

class AdmissionPublishedTrend extends StatelessWidget {
  const AdmissionPublishedTrend({
    super.key,
    required this.points,
    required this.unit,
    this.label,
    this.onYear,
  });
  final List<LabGradePoint> points;
  final String unit;
  final String? label;
  final ValueChanged<String>? onYear;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: LabSpace.section),
      Text('연도별 입시 결과', style: LabText.card),
      if (label != null) ...[
        const SizedBox(height: LabSpace.caption),
        Text(label!, style: AppTokens.secondary),
      ],
      const SizedBox(height: LabSpace.gap),
      ExcludeSemantics(
        child: SizedBox(
          height: 100,
          child: CustomPaint(painter: _PublishedLine(points)),
        ),
      ),
      Wrap(
        spacing: 20,
        runSpacing: 12,
        children: [
          for (final p in points)
            if (p.value != null && onYear != null)
              TextButton(
                onPressed: () => onYear!(p.label),
                child: Text('${p.label}  ${p.value} $unit'),
              )
            else
              Text(
                '${p.label}  ${p.value == null ? '—' : '${p.value} $unit'}',
                style: AppTokens.secondary,
              ),
        ],
      ),
      const SizedBox(height: LabSpace.caption),
      const Text('학년도별 공개값 · — 미확인', style: AppTokens.caption),
    ],
  );
}

class _PublishedLine extends CustomPainter {
  _PublishedLine(this.points);
  final List<LabGradePoint> points;
  @override
  void paint(Canvas canvas, Size size) {
    final maximum = points.fold<double>(
      1,
      (m, p) => p.value != null && p.value! > m ? p.value! : m,
    );
    final paint = Paint()
      ..color = AppTokens.primary
      ..strokeWidth = 2.5;
    Offset? previous;
    for (var i = 0; i < points.length; i++) {
      final value = points[i].value;
      if (value == null) {
        previous = null;
        continue;
      }
      final at = Offset(
        size.width * (i + .5) / points.length,
        10 + (size.height - 20) * (1 - value / maximum),
      );
      if (previous != null) canvas.drawLine(previous, at, paint);
      canvas.drawCircle(at, 4.5, paint);
      previous = at;
    }
  }

  @override
  bool shouldRepaint(covariant _PublishedLine oldDelegate) =>
      oldDelegate.points != points;
}

const _breakdowns = {
  '모집인원': ['recruitment_places'],
  '평균등급 · 합격자': ['accepted_grade_mean'],
  '영어 평균등급': ['english_grade_mean'],
  '학생부 등급 컷 · 최종등록자': [
    'school_grade_cut_50',
    'school_grade_cut_70',
    'school_grade_cut_90',
  ],
  '경쟁률': ['competition_ratio', 'effective_competition_ratio'],
  '수능최저 충족률': ['minimum_met_rate'],
  '충원비율': ['supplementary_ratio'],
  '수학 선택과목 · 최종등록자 전체': [
    'statistics_share',
    'calculus_share',
    'geometry_share',
  ],
  '탐구 선택과목 · 최종등록자 전체': ['social_share', 'science_share', 'mixed_share'],
  '영역별 백분위 · 최종등록자 상위 80%': [
    'korean_percentile_mean',
    'math_percentile_mean',
    'inquiry_percentile_mean',
    'combined_percentile_mean',
  ],
  '환산점수 · 최종등록자': ['converted_score_cut_50', 'converted_score_cut_70'],
};

/// One route per card. Preserve the published denominator even when shares
/// round to a total other than 100. Never plot an unreported cell as zero.
class PublishedBreakdown extends StatelessWidget {
  const PublishedBreakdown({
    super.key,
    required this.rows,
    required this.history,
  });
  final List<Map<String, dynamic>> rows, history;

  @override
  Widget build(BuildContext context) {
    final entries = <Widget>[];
    for (final group in _breakdowns.entries) {
      final matching = <Map<String, dynamic>>[];
      for (final k in group.value) {
        final cells = rows.where((r) => r['metric_key'] == k).toList();
        if (cells.length != 1) continue;
        final r = cells.single;
        final c = r['comparison_contract'];
        final v = double.tryParse('${r["value"]}');
        if (c is! Map ||
            c['basis'] is! String ||
            c['metric_label'] is! String ||
            r['value_status'] != 'reported' ||
            v == null ||
            !v.isFinite ||
            v < 0 ||
            (r['unit'] == '%' && k != 'supplementary_ratio' && v > 100) ||
            (r['unit'] == '등급' &&
                (v < 1 || v > (c['grade_regime'] == 'rank5' ? 5 : 9))) ||
            (r['unit'] == '백분위' && v > 100)) {
          continue;
        }
        matching.add(r);
      }
      if (matching.isEmpty) continue;
      final scale = matching.fold<double>(
        ['%', '백분위'].contains(matching.first['unit']) ? 100 : 1,
        (s, r) {
          final n = double.parse('${r["value"]}');
          return n > s ? n : s;
        },
      );
      entries.add(Text(group.key, style: LabText.card));
      if (matching.first['unit'] == '등급') {
        entries.add(
          const Text(
            '막대 길이는 발표 등급 숫자입니다. 등급제와 성적 산출 대상을 확인하세요.',
            style: AppTokens.caption,
          ),
        );
      }
      if (group.key.contains('선택과목')) {
        entries.add(
          const Text('응시 분포이며 과목별 합격 유불리를 뜻하지 않습니다.', style: AppTokens.caption),
        );
      }
      for (final r in matching) {
        final c = r['comparison_contract'] as Map;
        final label = r['metric_key'] == 'competition_ratio'
            ? '명목 경쟁률'
            : c['metric_label'];
        final detail = '$label  ${r["value"]} ${r["unit"]}';
        final loc = r['locator'] as Map;
        final route = r['route'] as Map;
        entries.add(
          TextButton(
            onPressed: () => showLabDetails(
              context,
              detail,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${route["admission_year"]}학년도 · ${route["unit"]} · ${route["track"]}',
                  ),
                  Text('${c["basis"]}'),
                  Text(
                    '${r["source_id"]} · PDF ${loc["pdf_page"]}쪽 · 표 ${loc["table_index"]} · ${loc["section"] == "PDF text line" ? "추출 줄" : "행"} ${loc["row_index"]} · 열 ${loc["column_index"]}',
                  ),
                  SelectableText('${r["source_url"]}'),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(detail),
                Text(
                  [
                    '${c["basis"]}',
                    if (r['unit'] == '등급')
                      (c['grade_regime'] == 'rank9'
                          ? '9등급제'
                          : c['grade_regime'] == 'rank5'
                          ? '5등급제'
                          : '등급제 미확인'),
                  ].join(' · '),
                  style: AppTokens.caption,
                ),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: double.parse('${r["value"]}') / scale,
                  ),
                ),
              ],
            ),
          ),
        );
        if ([
          'effective_competition_ratio',
          'minimum_met_rate',
        ].contains(r['metric_key'])) {
          final points = admissionPublishedSeries(history, r);
          if (points.isNotEmpty) {
            entries.add(
              AdmissionPublishedTrend(
                points: points,
                onYear: (y) => _yearDetail(context, history, r, y),
                unit: '${r["unit"]}',
                label: '$label · ${c["series_note"] ?? ""}',
              ),
            );
          }
        }
      }
    }
    if (entries.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('공식 지표 그래프'),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: entries,
    );
  }
}
