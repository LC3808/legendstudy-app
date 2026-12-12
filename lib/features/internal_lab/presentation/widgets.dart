// Shared 내신 LAB presentation helpers. Light & Refined only; status is always
// carried by text/label, never color alone.

import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../domain/models.dart';

/// Visible marker that preview data is example-only (검수용). Shown on every
/// 내신 LAB preview screen so fixture numbers are never read as real grades.
class PreviewExampleBanner extends StatelessWidget {
  const PreviewExampleBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppTokens.space16),
    padding: const EdgeInsets.symmetric(
      horizontal: AppTokens.space12,
      vertical: AppTokens.space8,
    ),
    decoration: BoxDecoration(
      color: AppTokens.primarySoft,
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      border: Border.all(color: AppTokens.cardBorder),
    ),
    child: Row(
      children: [
        const Icon(Icons.science_outlined, size: AppTokens.iconDense),
        const SizedBox(width: AppTokens.space8),
        Expanded(
          child: Text(
            '예시 데이터 · 검수용 미리보기예요. 실제 성적이 아니에요.',
            style: AppTokens.caption.copyWith(color: AppTokens.primaryInk),
          ),
        ),
      ],
    ),
  );
}

/// Formats a rank average from `grade_analysis` exactly as returned (half_up_2),
/// never recomputed. Null average renders as a status word, not 0.
String formatRankAverage(GradeMetric m) {
  final avg = m.average;
  if (avg == null) {
    if (m.eligibleCount == 0) return '입력 필요';
    return '확인 필요';
  }
  final text = avg.toStringAsFixed(2);
  return '$text등급';
}

/// A calm metric row: group label + average + supporting counts. Incomplete
/// metrics are labelled, not hidden, and never shown as 0.
class MetricTile extends StatelessWidget {
  const MetricTile({required this.metric, this.schemeLabel, super.key});
  final GradeMetric metric;
  final String? schemeLabel;

  @override
  Widget build(BuildContext context) {
    final parts = <String>[
      '반영 ${metric.eligibleCount}과목',
      '가중합 ${metric.weightSum.toStringAsFixed(metric.weightSum % 1 == 0 ? 0 : 1)}',
    ];
    if (metric.missingCount > 0) parts.add('확인 필요 ${metric.missingCount}');
    if (metric.notTakenCount > 0) parts.add('미수강 ${metric.notTakenCount}');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(metric.groupKey, style: AppTokens.cardTitle),
                const SizedBox(height: 2),
                Text(parts.join(' · '), style: AppTokens.caption),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRankAverage(metric),
                style: AppTokens.sectionTitle.copyWith(
                  color: metric.average == null
                      ? AppTokens.textSecondary
                      : AppTokens.textPrimary,
                ),
              ),
              if (!metric.complete)
                Text('부분 집계', style: AppTokens.caption)
              else
                Text(
                  '가중평균 · 반올림 2자리',
                  style: AppTokens.caption,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A shared async "service not ready" state for when the backend repository is
/// unavailable (production/no-backend), distinct from an ordinary empty state.
class InternalLabUnavailable extends StatelessWidget {
  const InternalLabUnavailable({required this.error, super.key});
  final Object error;
  @override
  Widget build(BuildContext context) {
    final message = error is BackendUnavailable
        ? (error as BackendUnavailable).message
        : '성적 정보를 불러오지 못했어요.';
    return EmptyState(message);
  }
}
