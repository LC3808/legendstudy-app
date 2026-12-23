import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../internal_grades/lab_presentation.dart';
import 'admission_history_graphs.dart';

/// Compact server DTO shares route/source metadata without changing reported values.
Map<String, dynamic> expandAdmissionHistory(Map<String, dynamic> data) {
  if (data['schema_version'] != 2 && data['schema_version'] != 3) return data;
  final routes = data['routes'] as List;
  final sources = data['sources'] as List;
  final units = data['metric_units'] as Map;
  final records = <Map<String, dynamic>>[];
  for (final raw in data['metric_rows'] as List) {
    final r = raw as List;
    final route = routes[r[0] as int] as Map;
    final source = sources[r[4] as int] as Map;
    records.add({
      'route_id': route['id'],
      if (data['schema_version'] == 3)
        'comparison_contract':
            (data['comparison_contracts'] as List)[r[9] as int],
      'route': route,
      'metric_key': r[1],
      'value': r[2],
      'value_status': r[3],
      'source_id': source['id'],
      'source_url': source['url'],
      'source_sha256': source['source_sha256'],
      'unit': units[r[1]],
      'locator': {
        'section': r[5],
        'table_index': r[6],
        'row_index': r[7],
        'column_index': r[8],
        if (r.length > 10 && r[10] != null) 'pdf_page': r[10],
      },
    });
  }
  return {'records': records, 'sources': sources};
}

/// Public university aggregates only. Never receives the user's grade snapshot.
class AdmissionHistoryPage extends StatefulWidget {
  const AdmissionHistoryPage({
    super.key,
    required this.history,
    required this.title,
  });
  final Map<String, dynamic> history;
  final String title;
  @override
  State<AdmissionHistoryPage> createState() => _AdmissionHistoryState();
}

class _AdmissionHistoryState extends State<AdmissionHistoryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        UsageActions.recordLab(context, AnalyticsEvents.admissionHistoryView);
      }
    });
  }

  late final Map<String, dynamic> history = expandAdmissionHistory(
    widget.history,
  );
  int? year;
  String? phase;
  String? selectionType;
  String? track;

  String phaseLabel(Map<dynamic, dynamic> route) => switch (route['phase']) {
    '수시' => '수시',
    '정시' => '정시',
    _ => '모집시기 미확인',
  };
  String typeLabel(Map<dynamic, dynamic> route) =>
      switch (route['selection_type']) {
        '종합' || '학생부종합' => '학생부종합',
        '교과' || '학생부교과' => '학생부교과',
        '논술' => '논술',
        '실기·실적' => '실기·실적',
        '수능' => '수능',
        _ => '유형 미확인',
      };

  Widget filter(
    String label,
    String? value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$value-${options.join("|")}'),
    initialValue: value ?? '',
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      const DropdownMenuItem(value: '', child: Text('전체')),
      for (final option in options)
        DropdownMenuItem(
          value: option,
          child: Text(option, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => onChanged(v == '' ? null : v),
  );
  String? unit;
  List<Map<String, dynamic>> get records => [
    for (final r in history['records'] as List? ?? [])
      Map<String, dynamic>.from(r as Map),
  ];
  static const labels = {
    'recruitment_places': '모집 인원',
    'applicant_count': '지원 인원',
    'csat_percentile_cut_50': '수능 백분위 50%',
    'csat_percentile_minimum': '수능 백분위 최저',
    'csat_standard_score_cut_50': '수능 표준점수 50%',
    'csat_standard_score_minimum': '수능 표준점수 최저',
    'competition_ratio': '경쟁률',
    'supplementary_last_rank': '최종 충원합격 순위',
    'school_grade_cut_50': '등록자 교과등급 50%',
    'school_grade_cut_70': '등록자 교과등급 70%',
    'school_grade_cut_90': '등록자 교과등급 90%',
    'converted_score_cut_50': '등록자 환산점수 50%',
    'converted_score_cut_70': '등록자 환산점수 70%',
    'conversion_maximum': '환산 만점',
    'school_grade_mean': '등록자 평균 등급',
  };
  String name(Map<String, dynamic> r) =>
      ((r['comparison_contract'] as Map?)?['metric_label'] ??
              labels[r['metric_key']] ??
              r['metric_key'])
          .toString();
  @override
  Widget build(BuildContext context) {
    final rows = records;
    final years =
        rows
            .map((r) => (r['route'] as Map)['admission_year'] as int)
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));
    final selectedYear = year ?? (years.isEmpty ? null : years.first);
    final annual = rows
        .where((r) => (r['route'] as Map)['admission_year'] == selectedYear)
        .toList();
    List<String> options(
      List<Map<String, dynamic>> data,
      String Function(Map<dynamic, dynamic>) label,
    ) => (data.map((r) => label(r['route'] as Map)).toSet().toList()..sort());
    final phases = options(annual, phaseLabel);
    final byPhase = annual
        .where((r) => phase == null || phaseLabel(r['route'] as Map) == phase)
        .toList();
    final types = options(byPhase, typeLabel);
    final byType = byPhase
        .where(
          (r) =>
              selectionType == null ||
              typeLabel(r['route'] as Map) == selectionType,
        )
        .toList();
    final tracks = options(byType, (r) => r['track'] as String);
    final matching = byType
        .where((r) => track == null || (r['route'] as Map)['track'] == track)
        .toList();
    final units =
        matching
            .map((r) => (r['route'] as Map)['unit'] as String)
            .toSet()
            .toList()
          ..sort();
    final selectedUnit = units.contains(unit)
        ? unit
        : (units.isEmpty ? null : units.first);
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final r in matching.where(
      (r) => (r['route'] as Map)['unit'] == selectedUnit,
    )) {
      groups.putIfAbsent(r['route_id'] as String, () => []).add(r);
    }
    const metricOrder = {
      'recruitment_places': 0,
      'competition_ratio': 1,
      'school_grade_cut_50': 2,
      'school_grade_cut_70': 3,
      'converted_score_cut_50': 2,
      'converted_score_cut_70': 3,
    };
    for (final group in groups.values) {
      group.sort(
        (a, b) => (metricOrder[a['metric_key']] ?? 9).compareTo(
          metricOrder[b['metric_key']] ?? 9,
        ),
      );
    }
    final sources = {
      for (final s in history['sources'] as List? ?? []) (s as Map)['id']: s,
    };
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('공개 입결', maxLines: 2, softWrap: true)),
        body: ListView(
          padding: const EdgeInsets.all(LabSpace.page),
          children: [
            Text(widget.title, style: LabText.section),
            const SizedBox(height: LabSpace.gap),
            Row(
              children: [
                Chip(
                  label: Text(
                    '공식 입결',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppTokens.analysisOfficial),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: '입결 안내',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => showLabDetails(
                    context,
                    '입결 안내',
                    const Text(
                      '발표 당시의 전형·모집단위와 지표 기준입니다. 현재 성적과의 직접 비교나 합격 확률을 의미하지 않습니다. 특별전형 지원자격은 대학별 요강을 확인하세요. 충원합격 순위는 충원 인원이 아닙니다.',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: LabSpace.section),
            if (years.isEmpty) const Text('아직 원문 연도와 모집단위가 확인된 입결 자료가 없어요.'),
            if (years.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                initialValue: selectedYear,
                decoration: const InputDecoration(labelText: '입학 학년도'),
                items: [
                  for (final y in years)
                    DropdownMenuItem(value: y, child: Text('$y학년도')),
                ],
                onChanged: (v) => setState(() {
                  year = v;
                  phase = selectionType = track = unit = null;
                }),
              ),
              const SizedBox(height: LabSpace.field),
              ExpansionTile(
                key: const ValueKey('admission-route-filters'),
                tilePadding: EdgeInsets.zero,
                title: Text(
                  track ?? selectionType ?? phase ?? '전체 전형',
                  style: LabText.card,
                ),
                subtitle: const Text('모집시기 · 전형 유형 · 세부 전형'),
                children: [
                  filter(
                    '모집시기',
                    phase,
                    phases,
                    (v) => setState(() {
                      phase = v;
                      selectionType = track = unit = null;
                    }),
                  ),
                  const SizedBox(height: LabSpace.field),
                  filter(
                    '전형 유형',
                    selectionType,
                    types,
                    (v) => setState(() {
                      selectionType = v;
                      track = unit = null;
                    }),
                  ),
                  const SizedBox(height: LabSpace.field),
                  filter(
                    '세부 전형',
                    track,
                    tracks,
                    (v) => setState(() {
                      track = v;
                      unit = null;
                    }),
                  ),
                  const SizedBox(height: LabSpace.field),
                ],
              ),
              const SizedBox(height: LabSpace.field),
              if (units.isNotEmpty)
                DropdownButtonFormField<String>(
                  key: ValueKey(
                    '$selectedYear-$phase-$selectionType-$track-$selectedUnit',
                  ),
                  initialValue: selectedUnit,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '모집단위'),
                  items: [
                    for (final u in units)
                      DropdownMenuItem(
                        value: u,
                        child: Text(
                          u,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => unit = v),
                ),
              const SizedBox(height: LabSpace.section),
              const SizedBox(height: LabSpace.gap),
              if (groups.isEmpty) const Text('이 조건의 확인된 공개 자료가 없어요.'),
              for (final group in groups.values) ...[
                LabSurface(
                  emphasized: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$selectedUnit', style: LabText.section),
                      const SizedBox(height: 4),
                      Text(
                        (group.first['route'] as Map)['track'] as String,
                        style: LabText.card,
                      ),
                      for (final regime in ['rank5', 'rank9'])
                        if (group.any(
                          (r) =>
                              (r['comparison_contract']
                                  as Map?)?['grade_regime'] ==
                              regime,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              regime == 'rank5' ? '5등급제' : '9등급제',
                              style: AppTokens.caption,
                            ),
                          ),
                      const SizedBox(height: LabSpace.gap),
                      LayoutBuilder(
                        builder: (context, bounds) => Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            for (final r in group)
                              SizedBox(
                                width:
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        21
                                    ? bounds.maxWidth
                                    : (bounds.maxWidth - 16) / 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name(r), style: AppTokens.caption),
                                    if (r['comparison_contract'] case {
                                      'basis': String basis,
                                    })
                                      Text(basis, style: AppTokens.caption),
                                    Text(
                                      r['value'] == null
                                          ? '—'
                                          : '${r['value']}${r['unit']}',
                                      style:
                                          [
                                            'recruitment_places',
                                            'competition_ratio',
                                            'school_grade_cut_50',
                                            'school_grade_cut_70',
                                            'converted_score_cut_50',
                                            'converted_score_cut_70',
                                          ].contains(r['metric_key'])
                                          ? LabText.section.copyWith(
                                              color: AppTokens.primaryInk,
                                            )
                                          : AppTokens.cardTitle,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      PublishedBreakdown(rows: group, history: rows),
                      TextButton.icon(
                        icon: const Icon(Icons.source_outlined),
                        label: const Text('원문과 지표 기준'),
                        onPressed: () => showLabDetails(
                          context,
                          '공개 자료 근거',
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '공식 자료의 공개 집계값이에요. 지표마다 모집·지원·등록자 등 대상이 다르며, 비공개·해석 불가인 값은 숫자 0으로 바꾸지 않았어요. 정확한 비교 기준이 모두 확인되지 않아 현재 성적과 직접 비교하지 않아요.',
                              ),
                              Text(
                                '모집시기: ${(group.first['route'] as Map)['phase']} · 전형 유형: ${(group.first['route'] as Map)['selection_type']}',
                              ),
                              const SizedBox(height: LabSpace.gap),
                              Text(
                                '${sources[group.first['source_id']]?['title'] ?? sources[group.first['source_id']]?['university_name'] ?? '공식 공개 자료'}',
                              ),
                              if (sources[group
                                          .first['source_id']]?['source_author'] !=
                                      null ||
                                  sources[group
                                          .first['source_id']]?['institution'] !=
                                      null)
                                Text(
                                  '${sources[group.first['source_id']]?['source_author'] ?? sources[group.first['source_id']]?['institution']}',
                                ),
                              if (sources[group
                                      .first['source_id']]?['content_kind'] !=
                                  null)
                                Text(
                                  '자료 형식: ${sources[group.first['source_id']]?['content_kind']}',
                                ),
                              if (sources[group
                                      .first['source_id']]?['portal_year'] !=
                                  null)
                                Text(
                                  '${sources[group.first['source_id']]?['portal_year']}학년도 정보 페이지',
                                ),
                              Text(
                                '원문 SHA-256\n${group.first['source_sha256']}',
                              ),
                              for (final r in group)
                                Text(
                                  '${name(r)} · ${(r['comparison_contract'] as Map?)?['basis'] ?? ""} · ${(r['locator'] as Map)['pdf_page'] != null ? 'PDF ${(r['locator'] as Map)['pdf_page']}쪽 · ' : ''}표 ${(r['locator'] as Map)['table_index']}, 행 ${(r['locator'] as Map)['row_index']}, 열 ${(r['locator'] as Map)['column_index']} ${(r['locator'] as Map)['pdf_page'] == null
                                      ? '(0부터)'
                                      : (r['locator'] as Map)['section'] == 'PDF text line'
                                      ? '(추출 줄 기준)'
                                      : '(1부터)'}',
                                ),
                              TextButton(
                                onPressed: () {
                                  final url = Uri.tryParse(
                                    '${sources[group.first['source_id']]?['url']}',
                                  );
                                  if (url != null && url.scheme == 'https') {
                                    launchUrl(
                                      url,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  }
                                },
                                child: const Text('공식 원문 열기'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: LabSpace.gap),
              ],
              if (groups.isNotEmpty)
                AdmissionHistoryGraphs(
                  records: rows,
                  selected: groups.values.expand((g) => g).toList(),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
