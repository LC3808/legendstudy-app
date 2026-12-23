import 'home_insight.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../internal_grades/grade_pages.dart';
import '../../internal_grades/learning_insights_page.dart';
import '../presentation/home_components.dart';
import '../../../core/theme/app_theme.dart';

final homeGradesProvider = FutureProvider.autoDispose((ref) {
  final repo = ref.watch(internalGradeRepositoryProvider);
  return repo.metrics();
});

class HomeGrades extends ConsumerWidget {
  const HomeGrades({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final owner = auth.asData?.value.userId;
    final caps = owner == null ? null : ref.watch(internalCapabilitiesProvider);
    final enabled = caps?.asData?.value['grades'] == true;
    final metrics = enabled ? ref.watch(homeGradesProvider) : null;
    return HomeSection(
      title: '나의 내신',
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await context.push('/lab/school-record');
            if (context.mounted) ref.invalidate(homeGradesProvider);
          },
          title:
              auth.isLoading ||
                  caps?.isLoading == true ||
                  metrics?.isLoading == true
              ? const LinearProgressIndicator()
              : auth.hasError ||
                    caps?.hasError == true ||
                    metrics?.hasError == true
              ? const Text('내신 LAB에서 성적을 확인해 주세요.')
              : owner == null
              ? const Text('로그인하고 내신 성적을 등록해 보세요.')
              : !enabled
              ? const Text('내신 LAB 준비 중')
              : GradeSnapshot(
                  metrics!.requireValue,
                  onInsights:
                      const bool.fromEnvironment('APP96_QA') &&
                          caps?.asData?.value['personal_insights'] == true
                      ? () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => Consumer(
                                builder: (context, ref, _) {
                                  final owner = ref
                                      .watch(authStateProvider)
                                      .asData
                                      ?.value
                                      .userId;
                                  if (owner == null) {
                                    return const SizedBox.shrink();
                                  }
                                  return LearningInsightsPage(
                                    key: ValueKey(owner),
                                    repository: ref.watch(
                                      internalGradeRepositoryProvider,
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                          if (context.mounted) {
                            ref.invalidate(homeGradesProvider);
                          }
                        }
                      : null,
                ),
        ),
      ),
    );
  }
}

class GradeSnapshot extends StatelessWidget {
  const GradeSnapshot(this.metrics, {super.key, this.onInsights});
  final VoidCallback? onInsights;
  final List<Map<String, dynamic>> metrics;

  @override
  Widget build(BuildContext context) {
    final rows = metrics.where(
      (r) =>
          r['group'] == 'overall' &&
          const ['rank5', 'rank9'].contains(r['scheme']),
    );
    if (rows.isEmpty) {
      return Text(
        metrics.isEmpty ? '내신 LAB에서 첫 성적을 등록해 보세요.' : '석차등급을 입력하면 평균을 볼 수 있어요.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in rows) ...[
          if (row != rows.first) const Divider(),
          if (const bool.fromEnvironment('APP96_QA')) ...[
            _GradeHeadline(row),
            TermMiniChart(
              metrics,
              row['scheme'] as String,
              key: ValueKey(row['scheme']),
            ),
            if (onInsights != null && row == rows.first)
              TextButton.icon(
                onPressed: onInsights,
                icon: const Icon(Icons.insights, size: 18),
                label: const Text('나의 학습 분석'),
              ),
          ] else ...[
            Text(
              gradeSchemeLabel(row['scheme']),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            Text(
              '누적 평균 ${grade(row['average'])}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (row['latest_term'] case final Map<String, dynamic> term)
              Text(
                '${term['academic_year']}학년도 ${term['semester']}학기 평균 ${grade(term['average'])}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            if (row['change'] case final num delta)
              Text(
                delta == 0
                    ? '이전 학기와 같아요'
                    : '이전 학기보다 ${delta.abs().toStringAsFixed(2)}등급 ${delta < 0 ? "개선" : "악화"}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ],
      ],
    );
  }

  String grade(Object? value) =>
      value is num && value > 0 ? '${value.toStringAsFixed(2)}등급' : '산출 전';
}

class _GradeHeadline extends StatelessWidget {
  const _GradeHeadline(this.row);
  final Map<String, dynamic> row;
  @override
  Widget build(BuildContext context) {
    final current = row['latest_term'], previous = row['prior_term'];
    final delta = row['change'];
    final scale = row['scheme'] == 'rank5' ? 5 : 9;
    bool valid(Object? v) => v is num && v.isFinite && v >= 1 && v <= scale;
    int? order(dynamic term) =>
        term is Map &&
            term['academic_year'] is int &&
            [1, 2].contains(term['semester'])
        ? (term['academic_year'] as int) * 2 + (term['semester'] as int)
        : null;
    final recent =
        order(current) != null &&
        current['missing_count'] == 0 &&
        valid(current['average']);
    final compare =
        recent &&
        delta is num &&
        delta.isFinite &&
        order(previous) != null &&
        order(previous)! + 1 == order(current) &&
        previous['missing_count'] == 0 &&
        valid(previous['average']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$scale등급제 · 누적 평균 ${valid(row["average"]) ? '${(row["average"] as num).toStringAsFixed(2)}등급' : "산출 전"}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (recent)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                '최근 ${(current["average"] as num).toStringAsFixed(2)}등급',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (compare)
                Text(
                  delta == 0
                      ? '직전 학기와 같아요'
                      : '${(previous["average"] as num).toStringAsFixed(2)} → ${(current["average"] as num).toStringAsFixed(2)} · ${delta.abs().toStringAsFixed(2)}등급 ${delta < 0 ? "개선" : "악화"}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: delta > 0
                        ? AppTokens.analysisDecline
                        : AppTokens.analysisImprovement,
                  ),
                ),
            ],
          )
        else
          const Text('최근 학기 성적을 확인해 주세요.'),
      ],
    );
  }
}
