// E/F. 성적 분석 — 교과별 평균과 학기별 변화 추이. 5등급과 9등급은 별도 요약으로
// 분리한다(단일 평균으로 섞지 않음). 모든 수치는 grade_analysis 응답(Metric)만
// 사용하고, 미확보/부분 집계는 0이 아니라 상태로 표시한다.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../application/providers.dart';
import '../domain/models.dart';
import '../domain/scheme.dart';
import '../internal_lab.dart';
import 'widgets.dart';

class GradeAnalysisPage extends ConsumerWidget {
  const GradeAnalysisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = ref.watch(gradeAnalysisProvider);
    final schemes = ref.watch(internalLabSchemesProvider);
    final trend = ref.watch(semesterTrendProvider);

    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        SectionHeader('성적 분석', topPadding: 0),
        analysis.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (data) {
            if (data.metrics.isEmpty) {
              return _emptyAnalysis(context);
            }
            final schemeList = schemes.asData?.value ?? const <GradeScheme>[];
            final bySchemeId = <String, List<GradeMetric>>{};
            for (final m in data.metrics) {
              bySchemeId.putIfAbsent(m.schemeRevisionId, () => []).add(m);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in bySchemeId.entries) ...[
                  _SchemeAnalysisCard(
                    schemeLabel: _label(schemeList, entry.key),
                    metrics: entry.value,
                  ),
                  const SizedBox(height: AppTokens.space12),
                ],
                if (data.limitations.isNotEmpty) _limitations(data.limitations),
              ],
            );
          },
        ),
        const SectionHeader('학기별 변화 추이'),
        trend.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (points) => points.isEmpty
              ? const EmptyState('학기 성적을 입력하면 변화 추이를 볼 수 있어요.')
              : _TrendCard(points: points, schemeList: schemes.asData?.value ?? const []),
        ),
      ],
    );
  }

  String _label(List<GradeScheme> schemes, String id) {
    for (final s in schemes) {
      if (s.revisionId == id) return s.label;
    }
    return '등급';
  }

  Widget _emptyAnalysis(BuildContext context) => LsCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('분석할 성적이 아직 없어요.', style: AppTokens.cardTitle),
        const SizedBox(height: AppTokens.space8),
        Text('성적을 입력하면 전체·교과별 평균을 계산해 드려요.', style: AppTokens.secondary),
        const SizedBox(height: AppTokens.space12),
        OutlinedButton(
          onPressed: () => context.push('/lab/school-record/grades/edit'),
          child: const Text('성적 입력하기'),
        ),
      ],
    ),
  );

  Widget _limitations(List<String> items) => LsCard(
    level: LsSurfaceLevel.nested,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('참고', style: AppTokens.caption.copyWith(color: AppTokens.textPrimary)),
        const SizedBox(height: 4),
        for (final l in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('· $l', style: AppTokens.secondary),
          ),
      ],
    ),
  );
}

class _SchemeAnalysisCard extends StatelessWidget {
  const _SchemeAnalysisCard({required this.schemeLabel, required this.metrics});
  final String schemeLabel;
  final List<GradeMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final overall = metrics.where((m) => m.groupKey == '전체').toList();
    final groups = metrics.where((m) => m.groupKey != '전체').toList();
    return LsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('$schemeLabel 요약', style: AppTokens.cardTitle),
            ],
          ),
          const SizedBox(height: 4),
          if (overall.isNotEmpty)
            MetricTile(metric: overall.first, schemeLabel: schemeLabel),
          if (groups.isNotEmpty) ...[
            const Divider(),
            Text('교과별', style: AppTokens.caption.copyWith(color: AppTokens.textPrimary)),
            for (final g in groups) MetricTile(metric: g, schemeLabel: schemeLabel),
          ],
        ],
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.points, required this.schemeList});
  final List<SemesterTrendPoint> points;
  final List<GradeScheme> schemeList;

  @override
  Widget build(BuildContext context) {
    // Group the trend by scheme so a 5등급 line is never joined to a 9등급 line.
    final byScheme = <String, List<SemesterTrendPoint>>{};
    for (final p in points) {
      byScheme.putIfAbsent(p.metric.schemeRevisionId, () => []).add(p);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in byScheme.entries) ...[
          LsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${_label(entry.key)} 학기별 전체 평균', style: AppTokens.cardTitle),
                const SizedBox(height: AppTokens.space8),
                for (final p in entry.value) _trendRow(p),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space12),
        ],
      ],
    );
  }

  String _label(String id) {
    for (final s in schemeList) {
      if (s.revisionId == id) return s.label;
    }
    return '등급';
  }

  Widget _trendRow(SemesterTrendPoint p) {
    final avg = p.metric.average;
    // Rank: lower average is better. A simple labelled bar; width ∝ (max−avg).
    final fraction = avg == null ? 0.0 : ((6 - avg) / 5).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              '${p.context.grade}-${p.context.semester}',
              style: AppTokens.secondary,
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: AppTokens.primarySoft,
                color: AppTokens.primaryInk,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          SizedBox(
            width: 72,
            child: Text(
              formatRankAverage(p.metric),
              textAlign: TextAlign.end,
              style: AppTokens.cardTitle.copyWith(
                color: avg == null ? AppTokens.textSecondary : AppTokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
