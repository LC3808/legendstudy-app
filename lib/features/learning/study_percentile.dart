import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'learning_repository.dart';

class StudyPercentile {
  const StudyPercentile(this.status, this.asOf, this.topPercent);
  final String status, asOf;
  final int? topPercent;

  factory StudyPercentile.parse(Object? raw, {String period = 'all'}) {
    final r = object(raw);
    final status = string(r['status']);
    final asOf = string(r['as_of']);
    if (r['version'] != 'study-percentile-v1' ||
        r['source'] != 'completed_synced_sessions' ||
        r['method'] != 'ceil_tie_upper_bound' ||
        !{'ready', 'no_records', 'insufficient_sample'}.contains(status) ||
        DateTime.tryParse(asOf) == null ||
        integer(r['minimum_sample']) != 20 ||
        !const {'all', 'week'}.contains(period) ||
        r['period'] != period) {
      throw const LearningFailure();
    }
    final percent = nullableInteger(r['top_percent']);
    if (status == 'ready') {
      final population = integer(r['population']);
      final rank = integer(r['rank']);
      final ties = integer(r['tie_count']);
      if (population < integer(r['minimum_sample']) ||
          rank < 1 ||
          ties < 1 ||
          rank + ties - 1 > population ||
          percent == null ||
          percent < 1 ||
          percent > 100) {
        throw const LearningFailure();
      }
    } else if (percent != null ||
        r['population'] != null ||
        r['rank'] != null ||
        r['tie_count'] != null) {
      throw const LearningFailure();
    }
    return StudyPercentile(status, asOf, percent);
  }
}

final studyPercentileProvider = FutureProvider.autoDispose
    .family<StudyPercentile, String>(
      (ref, period) async => StudyPercentile.parse(
        await ref.watch(learningRpcProvider)('my_study_percentile', {
          'p_period': period,
        }),
        period: period,
      ),
      retry: (_, _) => null,
    );

class StudyPercentileCard extends ConsumerStatefulWidget {
  const StudyPercentileCard({this.home = false, super.key});
  final bool home;
  @override
  ConsumerState<StudyPercentileCard> createState() => _PercentileState();
}

class _PercentileState extends ConsumerState<StudyPercentileCard> {
  String period = 'all';
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 4,
      children: [
        Text('개인 공부 순위', style: theme.textTheme.titleSmall),
        if (!widget.home)
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: period,
              style: theme.textTheme.bodyMedium,
              items: const [
                DropdownMenuItem(value: 'all', child: Text('전체 기간')),
                DropdownMenuItem(value: 'week', child: Text('이번 주')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => period = v);
              },
            ),
          ),
        StudyPercentileValue(
          period: widget.home ? 'all' : period,
          style: theme.textTheme.titleMedium,
        ),
      ],
    );
  }
}

class StudyPercentileValue extends ConsumerWidget {
  const StudyPercentileValue({
    required this.period,
    required this.style,
    super.key,
  });
  final String period;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = studyPercentileProvider(period);
    return ref
        .watch(provider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const Text('순위 확인 중…'),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('순위 다시 확인'),
          ),
          data: (p) => switch (p.status) {
            'ready' => Text(
              '상위 ${p.topPercent}%',
              style: style?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            'no_records' => const Text('공부 기록을 시작해 보세요.'),
            _ => const Text('집계 중'),
          },
        );
  }
}
