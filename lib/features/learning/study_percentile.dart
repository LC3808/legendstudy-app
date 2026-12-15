import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'learning_repository.dart';

class StudyPercentile {
  const StudyPercentile(this.status, this.asOf, this.topPercent);
  final String status, asOf;
  final int? topPercent;

  factory StudyPercentile.parse(Object? raw) {
    final r = object(raw);
    final status = string(r['status']);
    final asOf = string(r['as_of']);
    if (r['version'] != 'study-percentile-v1' ||
        r['source'] != 'completed_synced_sessions' ||
        r['method'] != 'ceil_tie_upper_bound' ||
        !{'ready', 'no_records', 'insufficient_sample'}.contains(status) ||
        DateTime.tryParse(asOf) == null ||
        integer(r['minimum_sample']) != 20 ||
        r['period'] != 'week') {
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

final studyPercentileProvider = FutureProvider.autoDispose<StudyPercentile>(
  (ref) async => StudyPercentile.parse(
    await ref.watch(learningRpcProvider)('my_study_percentile', {
      'p_period': 'week',
    }),
  ),
  retry: (_, _) => null,
);

class StudyPercentileCard extends ConsumerWidget {
  const StudyPercentileCard({required this.week, this.home = false, super.key});
  final int week;
  final bool home;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const empty = Text('이번 주 공부를 시작해 보세요.');
    const hidden = SizedBox.shrink();
    if (week == 0) return home ? hidden : empty;
    final theme = Theme.of(context);
    return ref
        .watch(studyPercentileProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => home ? hidden : const Text('이번 주 순위 확인 중…'),
          error: (e, _) {
            if (home || e is PostgrestException && e.code == 'PGRST202') {
              return hidden;
            }
            return TextButton(
              onPressed: () => ref.invalidate(studyPercentileProvider),
              child: const Text('순위 다시 확인'),
            );
          },
          data: (p) {
            if (p.status == 'no_records') return home ? hidden : empty;
            if (p.status == 'insufficient_sample') {
              return home ? hidden : const Text('공부 기록이 더 모이면 순위를 알려드릴게요.');
            }
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  home ? '이번 주  ${learningDuration(week)}' : '이번 주 공부 순위',
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  '상위 ${p.topPercent}%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            );
          },
        );
  }
}
