import '../../core/theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'badge_catalog.dart';
import 'badge_data.dart';
import 'badge_view.dart';
import 'badge_theme.dart';

const badgeCategoryLabels = {
  BadgeCategory.start: '시작',
  BadgeCategory.total: '누적 공부 시간',
  BadgeCategory.streak: '연속 학습',
  BadgeCategory.day: '일간 학습',
  BadgeCategory.month: '월간 학습',
  BadgeCategory.essay: '논술',
};

// Presentation copy only; Catalog and grant thresholds are unchanged.
String badgeConditionLabel(BadgeDefinition b, {bool detailed = false}) {
  if (b.id == 'start_first') {
    return detailed ? '첫 공부를 5분 이상 완료하면 획득해요.' : '첫 공부 완료';
  }
  if (b.id == 'start_hour' || b.category == BadgeCategory.total) {
    return '누적 ${b.value}시간';
  }
  if (b.category == BadgeCategory.streak) {
    return detailed
        ? '${b.value}일 연속으로 매일 총 30분 이상 공부하면 획득해요.'
        : '${b.value}일 연속 학습';
  }
  if (b.category == BadgeCategory.day) {
    return detailed
        ? '한국 시간 기준 하루에 총 ${b.value}시간 공부하면 획득해요.'
        : '하루 ${b.value}시간';
  }
  if (b.category == BadgeCategory.month) {
    return detailed
        ? '한국 시간 기준 한 달에 총 ${b.value}시간 공부하면 획득해요.'
        : '월간 ${b.value}시간';
  }
  if (b.id == 'essay_first') return '첫 논술 첨삭 완료';
  if (b.id == 'essay_revision') {
    return detailed ? '이전 첨삭 결과에 연결된 답안을 다시 작성하고 재첨삭을 완료하면 획득해요.' : '논술 재첨삭 완료';
  }
  return '준비 중';
}

/// Owns only the achievement surface; surrounding app theme is unchanged.
class BadgeExperiencePage extends StatelessWidget {
  const BadgeExperiencePage({super.key});
  @override
  Widget build(BuildContext context) => Theme(
    data: BadgeExperienceTheme.dark,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: BadgeExperienceTheme.systemUi,
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: BadgeExperienceTheme.background,
          appBar: AppBar(
            title: const Text('나의 배지'),
            leading: BackButton(
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  context.go('/home');
                }
              },
            ),
            systemOverlayStyle: BadgeExperienceTheme.systemUi,
          ),
          body: const SafeArea(top: false, child: BadgeCollectionPage()),
        ),
      ),
    ),
  );
}

int badgeGridColumns(double width, double scale) {
  if (scale >= 2 || width < 280) return 1;
  if (scale > 1.3 || width < 320) return 2;
  if (width >= 1000) return 6;
  if (width >= 600) return 4;
  return 3;
}

class BadgeCollectionPage extends ConsumerWidget {
  const BadgeCollectionPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      return _BadgeFailure(
        onRetry: controller.refresh,
        kind: controller.failureKind,
      );
    }
    if (feed == null || !feed.enabled) {
      return const Center(child: Text('배지 컬렉션을 준비하고 있어요.'));
    }
    final total = feed.eligible.length;
    final count = feed.earned.length;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            '획득 $count / $total · ${total == 0 ? 0 : (count / total * 100).round()}%',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            '공부할수록 빛나는 나의 성장',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 12),
          if (total > 0)
            Semantics(
              label: '전체 달성률 ${(count / total * 100).round()}퍼센트',
              child: LinearProgressIndicator(
                value: count / total,
                minHeight: 3,
              ),
            ),
          if (controller.cached)
            _BadgeFailure(
              onRetry: controller.refresh,
              cached: true,
              kind: controller.failureKind,
            ),
          if (controller.loading) const LinearProgressIndicator(),
          if (controller.ackFailed)
            const Text('확인 상태를 저장하지 못했어요. 다시 확인을 눌러 주세요.'),
          for (final celebration in feed.studentCelebrations)
            BadgeCelebrationBanner(
              celebration: celebration,
              feed: feed,
              onAcknowledge: () => controller.acknowledge(celebration.id),
            ),
          for (final category in BadgeCategory.values)
            if (feed.eligible.any(
              (b) => b.definition.category == category,
            )) ...[
              const SizedBox(height: 24),
              Text(
                badgeCategoryLabels[category]!,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = badgeGridColumns(
                    constraints.maxWidth,
                    MediaQuery.textScalerOf(context).scale(14) / 14,
                  );
                  return Wrap(
                    spacing: 12,
                    runSpacing: 18,
                    children: [
                      for (final badge in feed.eligible.where(
                        (b) => b.definition.category == category,
                      ))
                        SizedBox(
                          width:
                              (constraints.maxWidth - (columns - 1) * 12) /
                              columns,
                          child: _BadgeTile(badge: badge, peers: feed.items),
                        ),
                    ],
                  );
                },
              ),
            ],
          if (feed.items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('표시할 배지가 아직 없어요.'),
            ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.peers});
  final UserBadge badge;
  final List<UserBadge> peers;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: BadgeExperienceTheme.background,
      builder: (_) => BadgeDetail(badge: badge, peers: peers),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          BadgeView(
            badge: badge.definition,
            state: badgeVisualState(badge),
            progress: badge.progress ?? 0,
            size: constraints.maxWidth.clamp(56, 160),
          ),
          const SizedBox(height: 6),
          Text(
            badge.definition.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Text(
            badgeConditionLabel(badge.definition),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

UserBadge? nextBadgeGoal(UserBadge badge, List<UserBadge> peers) {
  if (badge.hold || badge.threshold == null) return null;
  final candidates =
      peers
          .where(
            (b) =>
                !b.hold &&
                !b.revoked &&
                b.definition.category == badge.definition.category &&
                b.metricUnit == badge.metricUnit &&
                b.threshold != null &&
                b.threshold! > badge.threshold!,
          )
          .toList()
        ..sort((a, b) => a.threshold!.compareTo(b.threshold!));
  return candidates.firstOrNull;
}

BadgeVisualState badgeVisualState(UserBadge badge) => badge.hold
    ? BadgeVisualState.hold
    : badge.earned
    ? BadgeVisualState.earned
    : (badge.progress ?? 0) > 0 && !badge.revoked
    ? BadgeVisualState.progress
    : BadgeVisualState.locked;

class BadgeDetail extends StatelessWidget {
  const BadgeDetail({super.key, required this.badge, this.peers = const []});
  final UserBadge badge;
  final List<UserBadge> peers;
  @override
  Widget build(BuildContext context) => Theme(
    data: BadgeExperienceTheme.dark,
    child: Material(
      color: BadgeExperienceTheme.background,
      child: Builder(
        builder: (context) => SingleChildScrollView(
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
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: PrecisionMedalPainter(
                      badge.definition,
                      badgeVisualState(badge),
                      0,
                      1,
                    ).lightColor,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Text(
                  badgeConditionLabel(badge.definition, detailed: true),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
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
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: LinearProgressIndicator(
                        value: badge.progress,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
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
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w400),
                    ),
                    if (badge.awardedAt != null)
                      Text(
                        '배지 등록일 ${_kst(badge.awardedAt!)}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.w400),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '현재 진행률이 줄어도 정상 획득 이력은 유지돼요.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else if (!badge.revoked &&
                      badge.value != null &&
                      badge.threshold != null)
                    Text(
                      '이 배지 달성까지 ${_metric((badge.threshold! - badge.value!).clamp(0, double.infinity))}',
                    ),
                  if (nextBadgeGoal(badge, peers) case final next?) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: BadgeExperienceTheme.divider,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '다음 목표 · ${next.definition.name}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            badgeConditionLabel(next.definition),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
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
    // A mixed batch cannot be acknowledged without also acknowledging hidden
    // university awards. Preserve it until that collection is approved.
    if (!widget.feed.studentCelebrations.any(
      (c) => c.id == widget.celebration.id,
    )) {
      return const SizedBox.shrink();
    }
    final count = rows.length;
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.celebration.source == 'backfill'
                ? '이전 학습 기록으로 배지 $count개를 인정받았어요.'
                : '새 배지 $count개를 획득했어요!',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final row in rows)
                BadgeView(
                  badge: row.definition,
                  state: BadgeVisualState.newlyEarned,
                  size: 72,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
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
          ),
        ],
      ),
    );
  }
}

class _BadgeFailure extends StatelessWidget {
  const _BadgeFailure({required this.onRetry, this.cached = false, this.kind});
  final BadgeFailureKind? kind;
  final Future<void> Function() onRetry;
  final bool cached;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        Text(
          cached
              ? '이전 배지 정보를 표시하고 있어요. 최신 정보를 불러오지 못했어요.'
              : switch (kind) {
                  BadgeFailureKind.unavailable => '배지 서비스를 아직 사용할 수 없어요.',
                  BadgeFailureKind.timeout => '배지 응답이 지연되고 있어요.',
                  BadgeFailureKind.invalidResponse => '배지 정보를 확인하지 못했어요.',
                  _ => '배지를 불러오지 못했어요.',
                },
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
        const SizedBox(height: 4),
        Row(
          children: [
            BadgeView(
              badge: badge.definition,
              state: badgeVisualState(badge),
              progress: badge.progress ?? 0,
              size: 40,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                earned.isNotEmpty
                    ? badge.definition.name
                    : '다음 목표 · ${badge.definition.name}',
                style: AppTokens.secondary,
              ),
            ),
            TextButton(
              onPressed: () => context.push('/badges'),
              child: const Text('배지 보기'),
            ),
          ],
        ),
      ],
    );
  }
}

class BadgeHeaderIcon extends ConsumerWidget {
  const BadgeHeaderIcon({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(badgesReleaseProvider)) return const SizedBox.shrink();
    final state = ref.watch(badgeControllerProvider), feed = state.feed;
    if (state.owner == null || feed?.enabled != true) {
      return const SizedBox.shrink();
    }
    final isNew = feed!.studentCelebrations.isNotEmpty;
    return IconButton(
      tooltip: isNew ? '나의 배지 · 새로운 획득' : '나의 배지',
      onPressed: () => context.push('/badges'),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.workspace_premium_outlined),
          if (isNew)
            const Positioned(
              right: -2,
              top: -2,
              child: DecoratedBox(
                key: ValueKey('badge-new-dot'),
                decoration: BoxDecoration(
                  color: BadgeExperienceTheme.accent,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(width: 7, height: 7),
              ),
            ),
        ],
      ),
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
    final earned = feed!.earned.toList()
      ..sort(
        (a, b) => (b.awardedAt ?? DateTime(1970)).compareTo(
          a.awardedAt ?? DateTime(1970),
        ),
      );
    final first = feed.eligible.where((b) => !b.revoked).firstOrNull;
    return Theme(
      data: Theme.of(context),
      child: Builder(
        builder: (context) => Material(
          color: AppTokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            side: const BorderSide(color: AppTokens.groupBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/badges'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '나의 배지',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const Text('전체보기', style: AppTokens.caption),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '획득 ${earned.length} / ${feed.eligible.length}',
                    style: AppTokens.cardTitle,
                  ),
                  if (feed.studentCelebrations.isNotEmpty)
                    const Text('새로 획득한 배지가 있어요.'),
                  if (earned.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) => Wrap(
                        spacing: 8,
                        children: [
                          for (final badge in earned.take(4))
                            BadgeView(
                              badge: badge.definition,
                              state: BadgeVisualState.earned,
                              lightSurface: true,
                              size: ((constraints.maxWidth - 24) / 4).clamp(
                                40,
                                80,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ] else if (first != null) ...[
                    const SizedBox(height: 12),
                    Text('첫 목표 · ${first.definition.condition}'),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    '공부할수록 빛나는 나의 성장',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
