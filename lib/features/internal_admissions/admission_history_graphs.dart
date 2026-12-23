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
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('비교 자료 없음'),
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
  if (![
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

class AdmissionPublishedTrend extends StatelessWidget {
  const AdmissionPublishedTrend({
    super.key,
    required this.points,
    required this.unit,
    this.label,
  });
  final List<LabGradePoint> points;
  final String unit;
  final String? label;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: LabSpace.section),
      Text('연도별 공개값', style: LabText.card),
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
