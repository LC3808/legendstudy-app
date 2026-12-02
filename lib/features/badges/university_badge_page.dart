import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../credits/essay_beta_credit.dart';
import '../essay/source_catalog_page.dart';
import '../essay/shared_history_page.dart';
import '../essay/math_gateway.dart';
import 'badge_data.dart';
import 'badge_theme.dart';
import 'university_badge_data.dart';
import 'university_badge_view.dart';

class UniversityCollectionPage extends ConsumerWidget {
  const UniversityCollectionPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(badgesReleaseProvider)) {
      return const Center(child: Text('대학 컬렉션을 준비하고 있어요.'));
    }
    final controller = ref.watch(badgeControllerProvider);
    if (controller.owner == null) {
      return const Center(child: Text('로그인 후 나의 대학 배지를 확인할 수 있어요.'));
    }
    if (controller.feed == null && controller.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.feed == null && controller.failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('대학 배지를 불러오지 못했어요.'),
            TextButton(
              onPressed: controller.refresh,
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }
    final feed = controller.feed?.universities;
    if (feed == null || !feed.enabled) {
      return const Center(child: Text('대학 컬렉션을 준비하고 있어요.'));
    }
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '획득 ${feed.earned.length} / ${feed.items.length}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text('한 편의 답안으로 시작하는 나의 대학 컬렉션'),
          const SizedBox(height: 12),
          if (feed.items.isNotEmpty)
            LinearProgressIndicator(
              value: feed.earned.length / feed.items.length,
              minHeight: 3,
            ),
          if (controller.cached)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('이전 정보를 표시하고 있어요. 최신 정보를 불러오지 못했어요.'),
            ),
          if (feed.items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('현재 공개된 대학 배지가 없습니다.'),
            ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 600
                  ? 4
                  : MediaQuery.textScalerOf(context).scale(14) > 21
                  ? 2
                  : 3;
              final width = (c.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 24,
                children: [
                  for (final b in feed.items)
                    SizedBox(
                      width: width,
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => UniversityBadgeDetail(
                              badge: b,
                              owner: controller.owner!,
                            ),
                          ),
                        ),
                        child: Column(
                          children: [
                            UniversityBadgeView(
                              sourceId: b.sourceId,
                              name: b.name,
                              earned: b.earned,
                              size: width,
                            ),
                            Text(b.name, textAlign: TextAlign.center),
                            const SizedBox(height: 4),
                            const Text(
                              '첫 논술 첨삭 완료',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xffa7b3bf),
                              ),
                            ),
                          ],
                        ),
                      ),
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

class UniversityBadgeDetail extends ConsumerWidget {
  const UniversityBadgeDetail({
    super.key,
    required this.badge,
    required this.owner,
  });
  final UniversityBadge badge;
  final String owner;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(badgeControllerProvider);
    if (current.owner != owner) {
      return const Scaffold(
        body: Center(child: Text('계정이 변경됐어요. 나의 배지에서 다시 열어 주세요.')),
      );
    }
    final available = ref.watch(publicServiceUniversitiesProvider(owner));
    return Theme(
      data: BadgeExperienceTheme.dark,
      child: Scaffold(
        appBar: AppBar(title: Text(badge.name)),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: UniversityBadgeView(
                sourceId: badge.sourceId,
                name: badge.name,
                earned: badge.earned,
                size: 240,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              badge.name,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              badge.earned
                  ? '획득 완료'
                  : badge.state == 'revoked'
                  ? '획득 취소'
                  : '미획득',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              '해당 대학의 유효한 논술 첨삭을 처음 완료하면 획득해요. 무료·유료, WEB·APP 모두 같은 기준으로 인정해요.',
            ),
            if (badge.earned)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  badge.achievedAt == null
                      ? '과거 기록으로 인정됐어요. 정확한 최초 달성일은 확인되지 않았어요.'
                      : '달성일 ${badge.achievedAt!.toUtc().add(const Duration(hours: 9)).toIso8601String().substring(0, 10)}',
                ),
              ),
            const SizedBox(height: 16),
            Text('이 대학의 유효 첨삭 완료 ${badge.completedCount}건'),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SharedEssayHistoryPage(),
                ),
              ),
              child: const Text('전체 논술 학습 기록 보기'),
            ),
            const SizedBox(height: 24),
            available.when(
              data: (ids) => ids.contains(badge.universityId)
                  ? FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EssayBetaCreditEntry(
                            child: SourceCatalogPage(
                              initialUniversity: badge.sourceId,
                            ),
                          ),
                        ),
                      ),
                      child: Text(
                        '${badge.name.replaceAll('대학교', '대')} 논술 도전하기',
                      ),
                    )
                  : const Text('이 대학의 논술 서비스는 현재 준비 중이에요.'),
              error: (_, __) => TextButton(
                onPressed: () =>
                    ref.invalidate(publicServiceUniversitiesProvider(owner)),
                child: const Text('논술 서비스 상태 다시 확인'),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      ),
    );
  }
}
