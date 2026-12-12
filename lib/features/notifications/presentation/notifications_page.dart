import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../notices/notices.dart';
import '../application/notification_center_controller.dart';
import '../domain/notification_models.dart';

enum NotificationCenterFilter { all, service, personal }

/// One Native inbox, two independently paginated server sources. Service
/// announcements remain visible when private notifications are unavailable.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});
  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  NotificationCenterFilter filter = NotificationCenterFilter.all;
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(notificationCenterProvider);
    final controller = ref.read(notificationCenterProvider.notifier);
    final service = filter != NotificationCenterFilter.personal;
    final personal = filter != NotificationCenterFilter.service;
    final entries =
        <({Notice? notice, UserNotification? item})>[
          if (service)
            for (final n in data.notices.items) (notice: n, item: null),
          if (personal)
            for (final n in data.personal.items) (notice: null, item: n),
        ]..sort((a, b) {
          final pin =
              (b.notice?.pinned == true ? 1 : 0) -
              (a.notice?.pinned == true ? 1 : 0);
          if (pin != 0) return pin;
          DateTime date(({Notice? notice, UserNotification? item}) n) =>
              n.notice != null
              ? DateTime.tryParse(
                      n.notice!.publishedAt ?? n.notice!.updatedAt,
                    ) ??
                    DateTime(1970)
              : n.item!.createdAt ?? DateTime(1970);
          final byTime = date(b).compareTo(date(a));
          if (byTime != 0) return byTime;
          String id(({Notice? notice, UserNotification? item}) n) =>
              n.notice != null
              ? 'notice:${n.notice!.id}'
              : 'personal:${n.item!.id}';
          return id(a).compareTo(id(b));
        });
    final loading =
        (service && data.notices.loading) ||
        (personal && data.personal.loading);
    final error =
        (service && data.notices.error != null) ||
        (personal && data.personal.error != null);
    final allFailed =
        (!service || data.notices.error != null) &&
        (!personal || data.personal.error != null);
    final empty =
        entries.isEmpty &&
        !loading &&
        !error &&
        !data.authPending &&
        (!service || data.notices.loaded) &&
        (!personal || data.personal.loaded || data.signedOut);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final f in NotificationCenterFilter.values)
                    ChoiceChip(
                      key: ValueKey('filter-${f.name}'),
                      selected: filter == f,
                      labelStyle: Theme.of(context).textTheme.bodyMedium,
                      label: Text(switch (f) {
                        NotificationCenterFilter.all => '전체',
                        NotificationCenterFilter.service => '서비스 소식',
                        NotificationCenterFilter.personal => '나의 알림',
                      }),
                      onSelected: (_) => setState(() => filter = f),
                    ),
                ],
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () => context.push('/notices'),
                    child: const Text('공지사항'),
                  ),
                  const Spacer(),
                  if (personal &&
                      data.owner != null &&
                      data.personal.unread > 0)
                    Flexible(
                      child: TextButton(
                        onPressed: data.readBusy || data.personal.loading
                            ? null
                            : controller.markAllPersonalRead,
                        child: const Text('나의 알림 모두 읽음'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                controller.refresh(notices: service, personal: personal),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (data.authPending)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (allFailed && !data.authPending && entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('알림센터를 불러오지 못했습니다.', style: AppTokens.body),
                  ),
                if (service)
                  _SourceStatus(
                    name: '서비스 소식',
                    source: data.notices,
                    retry: () => controller.loadNotices(),
                  ),
                if (personal && !data.authPending && data.signedOut)
                  const _Info(text: '로그인하면 나의 알림을 확인할 수 있어요.'),
                if (personal && !data.signedOut)
                  _SourceStatus(
                    name: '나의 알림',
                    source: data.personal,
                    retry: () => controller.loadPersonal(),
                  ),
                if (data.readError)
                  const _Info(text: '읽음 상태를 저장하지 못했습니다. 다시 선택해 주세요.'),
                if (empty &&
                    !(filter == NotificationCenterFilter.personal &&
                        data.signedOut))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.notifications_none,
                          size: 40,
                          color: AppTokens.textTertiary,
                        ),
                        const SizedBox(height: 12),
                        Text(switch (filter) {
                          NotificationCenterFilter.all => '새로운 알림이 없습니다.',
                          NotificationCenterFilter.service =>
                            '게시된 서비스 소식이 없습니다.',
                          NotificationCenterFilter.personal => '새로운 알림이 없습니다.',
                        }, style: AppTokens.body),
                        const SizedBox(height: 8),
                        const Text(
                          '새로운 소식이 도착하면\n이곳에서 확인할 수 있어요.',
                          style: AppTokens.secondary,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                for (final e in entries)
                  if (e.notice != null)
                    _CenterTile(
                      key: ValueKey('notice:${e.notice!.id}'),
                      title: e.notice!.title,
                      body: noticePreview(e.notice!.content),
                      category:
                          noticeCategories[e.notice!.category] ?? '서비스 소식',
                      unread: data.owner != null && !e.notice!.read,
                      pinned: e.notice!.pinned,
                      created: DateTime.tryParse(
                        e.notice!.publishedAt ?? e.notice!.updatedAt,
                      ),
                      icon: Icons.campaign_outlined,
                      onTap: () async {
                        await context.push('/notices/${e.notice!.id}');
                        if (mounted) {
                          await ref
                              .read(notificationCenterProvider.notifier)
                              .loadNotices();
                        }
                      },
                    )
                  else
                    _CenterTile(
                      key: ValueKey('personal:${e.item!.id}'),
                      title: e.item!.title,
                      body: e.item!.body,
                      category: notificationCategory(e.item!.type),
                      unread: !e.item!.isRead,
                      created: e.item!.createdAt,
                      icon: e.item!.target == NotificationTarget.badge
                          ? Icons.workspace_premium_outlined
                          : Icons.notifications_none,
                      navigable: e.item!.route != null,
                      onTap: () async {
                        final owner = data.owner;
                        await ref
                            .read(notificationCenterProvider.notifier)
                            .markPersonalRead(e.item!.id);
                        if (!context.mounted ||
                            ref.read(notificationCenterProvider).owner !=
                                owner) {
                          return;
                        }
                        final route = e.item!.route;
                        if (route != null) {
                          if (e.item!.target == NotificationTarget.badge ||
                              e.item!.target == NotificationTarget.mealPost) {
                            context.push(route);
                          } else {
                            context.go(route);
                          }
                        }
                      },
                    ),
                if (service && data.notices.hasMore)
                  OutlinedButton(
                    onPressed: data.notices.loading
                        ? null
                        : () => controller.loadNotices(more: true),
                    child: const Text('서비스 소식 더 보기'),
                  ),
                if (personal && data.personal.hasMore)
                  OutlinedButton(
                    onPressed: data.personal.loading
                        ? null
                        : () => controller.loadPersonal(more: true),
                    child: const Text('나의 알림 더 보기'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SourceStatus<T> extends StatelessWidget {
  const _SourceStatus({
    required this.name,
    required this.source,
    required this.retry,
  });
  final String name;
  final CenterSource<T> source;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) {
    if (source.loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text('$name 확인 중…', style: AppTokens.secondary)),
          ],
        ),
      );
    }
    if (source.error == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTokens.primarySoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$name을 불러오지 못했습니다.', style: AppTokens.body),
          if (source.cached)
            Text(
              '이전 내용을 표시하고 있어요. 마지막 확인 ${_date(source.lastSuccess)}',
              style: AppTokens.secondary,
            ),
          TextButton(
            key: ValueKey('retry-$name'),
            onPressed: retry,
            child: Text('$name 다시 시도'),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(text, style: AppTokens.secondary),
  );
}

class _CenterTile extends StatelessWidget {
  const _CenterTile({
    super.key,
    required this.title,
    required this.body,
    required this.category,
    required this.unread,
    required this.created,
    required this.icon,
    required this.onTap,
    this.pinned = false,
    this.navigable = true,
  });
  final String title, body, category;
  final bool unread, pinned, navigable;
  final DateTime? created;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: unread ? '읽지 않음' : '읽음',
    button: true,
    child: Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: unread ? AppTokens.primarySoft : AppTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: const BorderSide(color: AppTokens.groupBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: AppTokens.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(child: Text(category, style: AppTokens.caption)),
                  if (pinned)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text('고정', style: AppTokens.caption),
                    ),
                  if (unread)
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppTokens.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title.isEmpty ? '알림' : title,
                style: AppTokens.body.copyWith(
                  fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTokens.secondary,
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(_date(created), style: AppTokens.caption),
                  ),
                  if (navigable) const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String noticePreview(String content) => content
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m.group(1)!)
    .replaceAll(RegExp(r'^\s*#{1,6}\s*', multiLine: true), '')
    .replaceAll(RegExp(r'[*_`]+'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
String notificationCategory(String type) => switch (type) {
  'meal_comment' || 'meal_like' || 'meal_school' => '급식 자랑',
  'badge_earned' => '배지 획득',
  'study_achievement' => '학습 성취',
  'material_published' => '신규 학습자료',
  'admissions_schedule' => '입시 일정',
  'essay_evaluation_complete' || 'math_evaluation_complete' => '논술 LAB',
  _ => '나의 알림',
};
String _date(DateTime? d) {
  if (d == null) return '';
  final k = d.toUtc().add(const Duration(hours: 9));
  return '${k.year}.${k.month.toString().padLeft(2, '0')}.${k.day.toString().padLeft(2, '0')}';
}
