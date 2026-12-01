import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'badge_catalog.dart';
import 'badge_data.dart';
import 'badge_view.dart';

const badgeCategoryLabels = {
  BadgeCategory.start: '시작',
  BadgeCategory.total: '누적 공부 시간',
  BadgeCategory.streak: '연속 학습',
  BadgeCategory.day: '일간 학습',
  BadgeCategory.month: '월간 학습',
  BadgeCategory.essay: '논술',
};

class BadgeCollectionPage extends ConsumerStatefulWidget {
  const BadgeCollectionPage({super.key});
  @override
  ConsumerState<BadgeCollectionPage> createState() =>
      _BadgeCollectionPageState();
}

class _BadgeCollectionPageState extends ConsumerState<BadgeCollectionPage> {
  BadgeCategory? category;
  @override
  Widget build(BuildContext context) {
    if (!ref.watch(badgesReleaseProvider)) {
      return const Center(child: Text('배지 컬렉션을 준비하고 있어요.'));
    }
    final controller = ref.watch(badgeControllerProvider);
    if (controller.owner == null) {
      return const Center(child: Text('로그인 후 나의 배지를 확인할 수 있어요.'));
    }
    final feed = controller.feed;
    if (feed == null && controller.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (feed == null && controller.failed) {
      return _BadgeFailure(onRetry: controller.refresh);
    }
    if (feed == null || !feed.enabled) {
      return const Center(child: Text('배지 컬렉션을 준비하고 있어요.'));
    }
    final selected = feed.items
        .where((b) => category == null || b.definition.category == category)
        .toList();
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '공부할수록 빛나는 나의 성장',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            '획득 ${feed.earned.length} / ${feed.eligible.length}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (feed.items.any((b) => b.hold))
            const Text('준비 중인 배지는 전체 획득 목표에서 제외돼요.'),
          if (controller.cached)
            _BadgeFailure(onRetry: controller.refresh, cached: true),
          if (controller.loading) const LinearProgressIndicator(),
          if (controller.ackFailed)
            const Text('확인 상태를 저장하지 못했어요. 다시 확인을 눌러 주세요.'),
          for (final celebration in feed.celebrations)
            BadgeCelebrationBanner(
              celebration: celebration,
              feed: feed,
              onAcknowledge: () => controller.acknowledge(celebration.id),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('전체'),
                selected: category == null,
                onSelected: (_) => setState(() => category = null),
              ),
              for (final entry in badgeCategoryLabels.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: category == entry.key,
                  onSelected: (_) => setState(() => category = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (selected.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('이 분류의 배지가 아직 없어요.'),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 640
                  ? 3
                  : width >= 300
                  ? 2
                  : 1;
              return Wrap(
                spacing: 12,
                runSpacing: 20,
                children: [
                  for (final badge in selected)
                    SizedBox(
                      width: (width - (columns - 1) * 12) / columns,
                      child: _BadgeTile(badge: badge),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});
  final UserBadge badge;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BadgeDetail(badge: badge),
    ),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          BadgeView(
            badge: badge.definition,
            state: badgeVisualState(badge),
            progress: badge.progress ?? 0,
            size: 128,
          ),
          Text(
            badge.definition.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(
            badge.hold
                ? '준비 중'
                : badge.revoked
                ? '획득 무효화'
                : badge.earned
                ? '획득 완료'
                : badge.progress == null
                ? '갱신 대기'
                : '미획득',
            textAlign: TextAlign.center,
          ),
          if (!badge.hold &&
              !badge.earned &&
              !badge.revoked &&
              badge.progress != null) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(value: badge.progress),
            Text('${(badge.progress! * 100).round()}%'),
          ],
        ],
      ),
    ),
  );
}

BadgeVisualState badgeVisualState(UserBadge badge) => badge.hold
    ? BadgeVisualState.hold
    : badge.earned
    ? BadgeVisualState.earned
    : (badge.progress ?? 0) > 0 && !badge.revoked
    ? BadgeVisualState.progress
    : BadgeVisualState.locked;

class BadgeDetail extends StatelessWidget {
  const BadgeDetail({super.key, required this.badge});
  final UserBadge badge;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: '닫기',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
          Center(
            child: BadgeView(
              badge: badge.definition,
              state: badgeVisualState(badge),
              progress: badge.progress ?? 0,
              size: 220,
            ),
          ),
          Text(
            badge.definition.name,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          Text(
            badge.definition.grade.name.toUpperCase(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Text(badge.hold ? '획득 조건을 준비 중이에요.' : badge.definition.condition),
          if (!badge.hold) ...[
            const SizedBox(height: 12),
            Text(
              badge.earned
                  ? '획득 완료'
                  : badge.revoked
                  ? '획득 무효화'
                  : badge.progress == null
                  ? '진행률 갱신 대기'
                  : '현재 진행률 ${(badge.progress! * 100).round()}%',
            ),
            if (!badge.revoked && badge.progress != null)
              LinearProgressIndicator(value: badge.progress),
            if (badge.value != null && badge.threshold != null)
              Text(
                '현재 ${_metric(badge.value!)} / 목표 ${_metric(badge.threshold!)}',
              ),
            if (badge.value == null && badge.threshold != null)
              Text('현재 기록 갱신 대기 / 목표 ${_metric(badge.threshold!)}'),
            if (badge.earned) ...[
              const SizedBox(height: 12),
              Text(
                badge.achievedAt == null
                    ? '과거 기록으로 인정됐어요. 정확한 최초 달성일은 확인되지 않았어요.'
                    : '달성일 ${_kst(badge.achievedAt!)}',
              ),
              if (badge.awardedAt != null)
                Text('배지 등록일 ${_kst(badge.awardedAt!)}'),
              const Text('현재 진행률이 줄어도 정상 획득 이력은 유지돼요.'),
            ] else if (!badge.revoked &&
                badge.value != null &&
                badge.threshold != null)
              Text(
                '다음 목표까지 ${_metric((badge.threshold! - badge.value!).clamp(0, double.infinity))}',
              ),
          ],
        ],
      ),
    ),
  );
  String _metric(double n) {
    if (badge.metricUnit == 'days') {
      return '${n.round()}일';
    }
    if (badge.metricUnit == 'count') {
      return '${n.round()}건';
    }
    return '${(n / 3600).toStringAsFixed(n % 3600 == 0 ? 0 : 1)}시간';
  }
}

String _kst(DateTime date) {
  final d = date.toUtc().add(const Duration(hours: 9));
  return '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';
}

class BadgeCelebrationBanner extends StatefulWidget {
  const BadgeCelebrationBanner({
    super.key,
    required this.celebration,
    required this.feed,
    required this.onAcknowledge,
  });
  final BadgeCelebration celebration;
  final BadgeFeed feed;
  final Future<bool> Function() onAcknowledge;
  @override
  State<BadgeCelebrationBanner> createState() => _BadgeCelebrationBannerState();
}

class _BadgeCelebrationBannerState extends State<BadgeCelebrationBanner> {
  bool saving = false;
  @override
  Widget build(BuildContext context) {
    final rows = widget.feed.items
        .where(
          (b) =>
              widget.celebration.badgeKeys.contains(b.definition.id) &&
              b.earned,
        )
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.celebration.source == 'backfill'
                ? '이전 학습 기록으로 배지 ${rows.length}개를 인정받았어요.'
                : '새 배지 ${rows.length}개를 획득했어요!',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Wrap(
            children: [
              for (final row in rows)
                BadgeView(
                  badge: row.definition,
                  state: BadgeVisualState.newlyEarned,
                  size: 72,
                ),
            ],
          ),
          TextButton(
            onPressed: saving
                ? null
                : () async {
                    setState(() => saving = true);
                    try {
                      await widget.onAcknowledge();
                    } finally {
                      if (mounted) setState(() => saving = false);
                    }
                  },
            child: Text(saving ? '저장 중…' : '확인'),
          ),
        ],
      ),
    );
  }
}

class _BadgeFailure extends StatelessWidget {
  const _BadgeFailure({required this.onRetry, this.cached = false});
  final Future<void> Function() onRetry;
  final bool cached;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        Text(
          cached ? '이전 배지 정보를 표시하고 있어요. 최신 정보를 불러오지 못했어요.' : '배지를 불러오지 못했어요.',
        ),
        TextButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

/// Hidden behind both release and server gates. Existing home choice controls
/// the enclosing study card; this adds no persisted card ID or default choice.
class HomeBadgeSummary extends ConsumerWidget {
  const HomeBadgeSummary({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(badgesReleaseProvider)) return const SizedBox.shrink();
    final state = ref.watch(badgeControllerProvider),
        feed = ref.watch(badgeControllerProvider).feed;
    if (state.owner == null ||
        feed?.enabled != true ||
        feed!.items.isEmpty ||
        state.failed) {
      return const SizedBox.shrink();
    }
    final earned = feed.earned.toList()
      ..sort(
        (a, b) => (b.awardedAt ?? DateTime(1970)).compareTo(
          a.awardedAt ?? DateTime(1970),
        ),
      );
    final next =
        feed.eligible
            .where((b) => !b.earned && !b.revoked && b.progress != null)
            .toList()
          ..sort((a, b) => (b.progress ?? 0).compareTo(a.progress ?? 0));
    if (earned.isEmpty && next.isEmpty) return const SizedBox.shrink();
    final badge = earned.isNotEmpty ? earned.first : next.first;
    return Column(
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            BadgeView(
              badge: badge.definition,
              state: badgeVisualState(badge),
              progress: badge.progress ?? 0,
              size: 56,
            ),
            Expanded(
              child: Text(
                earned.isNotEmpty
                    ? '최근 획득 · ${badge.definition.name}'
                    : '다음 목표 · ${badge.definition.name}',
              ),
            ),
            TextButton(
              onPressed: () => context.push('/my/badges'),
              child: const Text('배지 보기'),
            ),
          ],
        ),
      ],
    );
  }
}

class MyBadgeEntry extends ConsumerWidget {
  const MyBadgeEntry({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(badgesReleaseProvider)) return const SizedBox.shrink();
    final state = ref.watch(badgeControllerProvider), feed = state.feed;
    if (state.owner == null || feed?.enabled != true) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: const Icon(Icons.workspace_premium_outlined),
      title: const Text('나의 배지'),
      subtitle: Text('획득 ${feed!.earned.length} / ${feed.eligible.length}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/my/badges'),
    );
  }
}
