import '../analytics/usage_actions.dart';
import '../analytics/admin_analytics_providers.dart';
import '../analytics/domain/analytics_events.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../shared/dismiss_keyboard.dart';
import '../personal/personal_providers.dart';
import '../profile/nickname_validation.dart';
import '../school/school_providers.dart';
import 'meal_repository.dart';
import 'meal_profile_sheet.dart';
import '../notifications/application/notification_center_controller.dart';
import 'meal_notification_settings.dart';
import '../../core/theme/app_theme.dart';
import 'like_controller.dart';
import 'like_state.dart';

const mealReportReasons = <String, String>{
  'privacy': '얼굴·개인정보 노출',
  'abuse': '욕설·괴롭힘',
  'unrelated': '급식과 무관한 내용',
  'sexual': '부적절한 사진',
  'spam': '광고·도배',
  'other': '기타',
};

const _mealRules = Padding(
  padding: EdgeInsets.only(bottom: 8),
  child: Text('이용 규칙 · 얼굴·개인정보, 욕설·괴롭힘, 광고·성적 내용은 금지돼요. 닉네임과 학교명이 공개돼요.'),
);
void mealSnack(BuildContext context, Object e) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mealError(e))));
Future<bool> mealReady(
  BuildContext context,
  WidgetRef ref, {
  bool agree = false,
  VoidCallback? showRules,
}) async {
  if (ref.read(authStateProvider).value?.userId == null) {
    await context.push('/auth');
    return false;
  }
  final owner = ref.read(authStateProvider).value?.userId;
  final profile = await ref.read(currentProfileProvider.future);
  if (!context.mounted || ref.read(authStateProvider).value?.userId != owner) {
    return false;
  }
  if (needsPublicNickname(profile?.displayName) ||
      profile?.neisOfficeCode?.isNotEmpty != true ||
      profile?.neisSchoolCode?.isNotEmpty != true) {
    if (!await showMealProfileSetup(context, profile) || !context.mounted) {
      return false;
    }
  }
  if (!context.mounted || ref.read(authStateProvider).value?.userId != owner) {
    return false;
  }
  final api = ref.read(mealCommunityApiProvider);
  final policy = await api.call('policy') as Map;
  if (!context.mounted || ref.read(authStateProvider).value?.userId != owner) {
    return false;
  }
  if (policy['accepted'] != true) {
    if (showRules == null) {
      return true; // Draft only. No media leaves the device.
    }
    if (!agree) {
      showRules();
      return false;
    }
    await api.call('accept');
  }
  await api.prepare();
  return context.mounted;
}

String mealTime(dynamic value, {DateTime? now}) {
  final date = DateTime.tryParse('$value');
  if (date == null) return '';
  final elapsed = (now ?? DateTime.now()).toUtc().difference(date.toUtc());
  if (elapsed.inSeconds < 60) return '방금 전';
  if (elapsed.inMinutes < 60) return '${elapsed.inMinutes}분 전';
  if (elapsed.inHours < 24) return '${elapsed.inHours}시간 전';
  if (elapsed.inDays < 7) return '${elapsed.inDays}일 전';
  final local = date.toUtc().add(const Duration(hours: 9));
  return '${local.year}.${local.month}.${local.day}';
}

final mealMenuShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(16),
  side: const BorderSide(color: AppTokens.groupBorder),
);

class MealAvatar extends StatelessWidget {
  const MealAvatar(this.name, {this.size = 36, super.key});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: AppTokens.primarySoft,
    child: Text(
      name.isEmpty ? '급' : name.characters.first,
      style: TextStyle(
        fontSize: size * .4,
        fontWeight: FontWeight.w700,
        color: AppTokens.primaryInk,
      ),
    ),
  );
}

class MealPhotoViewer extends StatefulWidget {
  const MealPhotoViewer({
    required this.images,
    required this.initialPage,
    required this.moderation,
    super.key,
  });
  final List<dynamic> images;
  final int initialPage;
  final bool moderation;
  @override
  State<MealPhotoViewer> createState() => _MealPhotoViewerState();
}

class _MealPhotoViewerState extends State<MealPhotoViewer> {
  late final controller = PageController(initialPage: widget.initialPage);
  late int page = widget.initialPage;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text('사진 ${page + 1}/${widget.images.length}'),
    ),
    body: PageView.builder(
      controller: controller,
      onPageChanged: (value) => setState(() => page = value),
      itemCount: widget.images.length,
      itemBuilder: (_, i) => InteractiveViewer(
        minScale: 1,
        maxScale: 4,
        child: Center(
          child: MealPhoto(
            '${widget.images[i]['id']}',
            feed: false,
            fit: BoxFit.contain,
            moderation: widget.moderation,
          ),
        ),
      ),
    ),
  );
}

class MealGallery extends StatefulWidget {
  const MealGallery({
    required this.images,
    required this.feed,
    required this.moderation,
    this.onTap,
    super.key,
  });
  final List<dynamic> images;
  final bool feed, moderation;
  final VoidCallback? onTap;
  @override
  State<MealGallery> createState() => _MealGalleryState();
}

class _MealGalleryState extends State<MealGallery> {
  int page = 0;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: widget.images.length,
            onPageChanged: (value) => setState(() => page = value),
            itemBuilder: (_, index) => GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MealPhotoViewer(
                    images: widget.images,
                    initialPage: index,
                    moderation: widget.moderation,
                  ),
                ),
              ),
              child: MealPhoto(
                '${widget.images[index]['id']}',
                feed: widget.feed,
                moderation: widget.moderation,
              ),
            ),
          ),
          if (widget.images.length > 1)
            Positioned(
              right: 12,
              top: 12,
              child: Semantics(
                label: '사진 ${page + 1}/${widget.images.length}',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTokens.groupBorder),
                  ),
                  child: Text(
                    '${page + 1} / ${widget.images.length}',
                    style: AppTokens.caption,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class MealPhotoEditor extends StatelessWidget {
  const MealPhotoEditor({
    required this.child,
    required this.onDelete,
    this.onReplace,
    required this.enabled,
    super.key,
  });
  final Widget child;
  final VoidCallback onDelete;
  final VoidCallback? onReplace;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Stack(
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
        Positioned(
          right: 8,
          top: 8,
          child: Material(
            color: AppTokens.surface,
            shape: mealMenuShape,
            child: PopupMenuButton<String>(
              tooltip: '사진 관리',
              enabled: enabled,
              color: AppTokens.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 3,
              shadowColor: const Color(0x2417233B),
              shape: mealMenuShape,
              onSelected: (action) =>
                  action == 'replace' ? onReplace?.call() : onDelete(),
              itemBuilder: (_) => [
                if (onReplace != null)
                  const PopupMenuItem(value: 'replace', child: Text('사진 교체')),
                const PopupMenuItem(value: 'delete', child: Text('사진 삭제')),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class MealPhoto extends ConsumerWidget {
  const MealPhoto(
    this.id, {
    this.feed = true,
    this.fit = BoxFit.cover,
    this.moderation = false,
    super.key,
  });
  final String id;
  final bool feed;
  final BoxFit fit;
  final bool moderation;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(mealImageProvider((id: id, feed: feed, moderation: moderation)))
      .when(
        skipLoadingOnRefresh: false,
        data: (bytes) => Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: false,
          frameBuilder: (_, child, frame, synchronous) =>
              frame != null || synchronous
              ? child
              : const Center(
                  child: Icon(
                    Icons.image_outlined,
                    color: AppTokens.textSecondary,
                    semanticLabel: '사진 불러오는 중',
                  ),
                ),
        ),
        loading: () => const AspectRatio(
          aspectRatio: 4 / 3,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => SizedBox(
          height: 180,
          child: Center(
            child: TextButton.icon(
              onPressed: () => ref.invalidate(
                mealImageProvider((id: id, feed: feed, moderation: moderation)),
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('사진 다시 보기'),
            ),
          ),
        ),
      );
}

class MealLike extends StatefulWidget {
  const MealLike({
    super.key,
    required this.liked,
    required this.count,
    required this.change,
    this.userId,
  });
  final String? userId;
  final bool liked;
  final int count;
  final Future<dynamic> Function(bool) change;
  @override
  State<MealLike> createState() => _MealLikeState();
}

class _MealLikeState extends State<MealLike> {
  late LikeState confirmed;
  late final LikeController controller;
  @override
  void initState() {
    super.initState();
    confirmed = LikeState(liked: widget.liked, likeCount: widget.count);
    controller = LikeController(
      userId: widget.userId,
      initial: confirmed,
      load: () async => confirmed,
      write: (liked) async {
        final result = await widget.change(liked);
        if (mounted &&
            liked &&
            !confirmed.liked &&
            result is Map &&
            result['liked'] == true) {
          UsageActions.record(context, AnalyticsEvents.mealLike);
        }
        confirmed = result is Map && result['likes'] is num
            ? LikeState(
                liked: result['liked'] == true,
                likeCount: (result['likes'] as num).toInt(),
              )
            : LikeState(liked: liked, likeCount: controller.state.likeCount);
      },
      onChanged: () {},
    );
  }

  @override
  void didUpdateWidget(covariant MealLike old) {
    super.didUpdateWidget(old);
    if (old.liked != widget.liked || old.count != widget.count) {
      controller.sync(LikeState(liked: widget.liked, likeCount: widget.count));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => TextButton.icon(
      onPressed: controller.state.inFlight
          ? null
          : () async {
              try {
                await controller.toggle();
              } catch (e) {
                if (context.mounted) mealSnack(context, e);
              }
            },
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: Icon(
          controller.state.liked ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(controller.state.liked),
          color: controller.state.liked ? Colors.redAccent : null,
        ),
      ),
      label: Text('${controller.state.likeCount}'),
    ),
  );
}

class MealPostCard extends ConsumerWidget {
  const MealPostCard(
    this.post, {
    this.detail = false,
    this.moderation = false,
    this.onTap,
    this.onMenu,
    super.key,
  });
  final MealJson post;
  final bool detail, moderation;
  final VoidCallback? onTap;
  final ValueChanged<String>? onMenu;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    decoration: BoxDecoration(
      color: AppTokens.surface,
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      border: Border.all(color: AppTokens.groupBorder),
      boxShadow: AppTokens.shadowSm,
    ),
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 10),
            child: Row(
              children: [
                MealAvatar('${post['nickname']}'),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${post['nickname']}',
                          style: AppTokens.cardTitle.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${post['school_name']} · ${mealTime(post['created_at'])}',
                          style: AppTokens.caption.copyWith(
                            color: AppTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (post['state'] == 'hidden')
                  const Padding(padding: EdgeInsets.all(8), child: Text('숨김')),
                if (onMenu != null)
                  PopupMenuButton<String>(
                    tooltip: '게시글 더보기',
                    icon: const Icon(Icons.more_horiz),
                    color: AppTokens.surface,
                    shape: mealMenuShape,
                    elevation: 3,
                    onSelected: onMenu,
                    itemBuilder: (_) => post['mine'] == true
                        ? const [
                            PopupMenuItem(value: 'edit', child: Text('수정')),
                            PopupMenuItem(value: 'delete', child: Text('삭제')),
                          ]
                        : const [
                            PopupMenuItem(value: 'report', child: Text('신고')),
                            PopupMenuItem(
                              value: 'block',
                              child: Text('사용자 차단'),
                            ),
                          ],
                  ),
              ],
            ),
          ),
          if ((post['images'] as List).isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: MealGallery(
                key: ValueKey(
                  '${post['id']}-${(post['images'] as List).map((e) => e['id']).join(',')}',
                ),
                images: post['images'] as List,
                feed: !detail,
                moderation: moderation,
                onTap: onTap,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                MealLike(
                  userId: ref.watch(authStateProvider).value?.userId,
                  key: ValueKey(
                    'post-${post['id']}-${ref.watch(authStateProvider).value?.userId}',
                  ),
                  liked: post['liked'] == true,
                  count: (post['likes'] as num).toInt(),
                  change: (value) => ref.read(mealCommunityApiProvider).call(
                    'like',
                    {'id': post['id'], 'value': value},
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.chat_bubble_outline, size: 22),
                  label: Text('${post['comments']}'),
                ),
              ],
            ),
          ),
          if ('${post['body']}'.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              child: InkWell(
                onTap: onTap,
                child: Text(
                  '${post['body']}',
                  style: Theme.of(context).textTheme.bodyMedium!
                      .copyWith(height: 1.5),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class MealFeedPage extends ConsumerStatefulWidget {
  const MealFeedPage({this.initialScope = 'all', super.key});
  final String initialScope;
  @override
  ConsumerState<MealFeedPage> createState() => _MealFeedState();
}

class _MealFeedState extends ConsumerState<MealFeedPage> {
  late String scope = widget.initialScope;
  String sort = 'newest';
  List<MealJson> posts = [];
  bool loading = true, more = true;
  Object? error;
  int generation = 0;
  final scroll = ScrollController();
  bool schoolMissing = false;
  String? promptedOwner;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.hasClients &&
          scroll.position.extentAfter < 400 &&
          !loading &&
          more &&
          posts.isNotEmpty) {
        load();
      }
    });
    Future.microtask(() => load(reset: true));
    WidgetsBinding.instance.addPostFrameCallback((_) => welcomeSchool());
  }

  Future<bool> setupSchool() async {
    final owner = ref.read(authStateProvider).value?.userId;
    if (owner == null) {
      await context.push('/auth');
      return false;
    }
    try {
      final profile = await ref.read(currentProfileProvider.future);
      if (!mounted || ref.read(authStateProvider).value?.userId != owner) {
        return false;
      }
      final saved = await showMealProfileSetup(
        context,
        profile,
        requireNickname: false,
      );
      if (!mounted || ref.read(authStateProvider).value?.userId != owner) {
        return false;
      }
      if (saved) await load(reset: true);
      return saved;
    } catch (e) {
      if (mounted) mealSnack(context, e);
      return false;
    }
  }

  Future<void> welcomeSchool() async {
    try {
      final auth = await ref.read(authStateProvider.future);
      final owner = auth.userId;
      if (!mounted || owner == null || promptedOwner == owner) return;
      promptedOwner = owner;
      final profile = await ref.read(currentProfileProvider.future);
      if (!mounted ||
          ref.read(authStateProvider).value?.userId != owner ||
          (profile?.neisOfficeCode?.isNotEmpty == true &&
              profile?.neisSchoolCode?.isNotEmpty == true)) {
        return;
      }
      final result = await ref.read(mealCommunityApiProvider).call(
        'notification_settings',
        {'claim_school_prompt': true},
      ) as Map;
      if (!mounted ||
          ref.read(authStateProvider).value?.userId != owner ||
          result['show_school_prompt'] != true) {
        return;
      }
      final setup = await showModalBottomSheet<bool>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (c) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: AppTokens.primarySoft,
                  child: Icon(
                    Icons.school_outlined,
                    size: 32,
                    color: AppTokens.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '우리 학교를 등록해 보세요!',
                  textAlign: TextAlign.center,
                  style: Theme.of(c).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  '매일 우리 학교 급식을 확인하고\n친구들의 급식 사진도 구경해요.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('학교 설정하기'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('나중에 하기'),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || ref.read(authStateProvider).value?.userId != owner) {
        return;
      }
      if (setup == true) await setupSchool();
    } catch (_) {
      // Optional guidance must never block reading the national feed.
    }
  }

  Future<void> load({bool reset = false, bool preserve = false}) async {
    if (!mounted) return;
    final g = ++generation;
    if (reset && !preserve) posts = [];
    setState(() {
      loading = true;
      error = null;
    });
    try {
      schoolMissing = false;
      if (scope == 'school') {
        final profile = await ref.read(currentProfileProvider.future);
        if (!mounted || g != generation) return;
        schoolMissing =
            profile?.neisOfficeCode?.isNotEmpty != true ||
            profile?.neisSchoolCode?.isNotEmpty != true;
        if (schoolMissing) {
          setState(() {
            posts = [];
            more = false;
          });
          return;
        }
      }
      final data = await ref.read(mealCommunityApiProvider).call('feed', {
        'scope': scope,
        'sort': sort,
        'offset': reset ? 0 : posts.length,
      }) as List;
      if (!mounted || g != generation) return;
      setState(() {
        if (reset) posts = [];
        final known = posts.map((p) => p['id']).toSet();
        posts.addAll(
          data
              .map((e) => Map<String, dynamic>.from(e as Map))
              .where((p) => known.add(p['id'])),
        );
        more = data.length == 20;
      });
    } catch (e) {
      if (mounted && g == generation) setState(() => error = e);
    } finally {
      if (mounted && g == generation) setState(() => loading = false);
    }
  }

  Future<void> openPost(MealJson post) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MealDetailPage(id: post['id'] as String),
      ),
    );
    if (!mounted) return;
    try {
      final fresh = await ref.read(mealCommunityApiProvider).call('detail', {
        'id': post['id'],
      });
      if (!mounted) return;
      setState(() {
        final index = posts.indexWhere((p) => p['id'] == post['id']);
        if (index >= 0) posts[index] = Map<String, dynamic>.from(fresh as Map);
      });
    } catch (e) {
      if (mounted && e.toString().contains('NOT_FOUND')) {
        setState(() => posts.removeWhere((p) => p['id'] == post['id']));
      }
    }
  }

  Future<void> postMenu(MealJson post, String action) async {
    try {
      if (action == 'edit') {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => MealComposePage(post: post)),
        );
      } else if (action == 'report') {
        await mealReport(context, ref, post['id'] as String);
        return;
      } else if (action == 'block') {
        await mealSetBlock(ref, post['author_id'] as String, true);
      } else if (action == 'delete') {
        final yes = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('게시글을 삭제할까요?'),
            content: const Text('사진과 댓글도 함께 삭제돼요.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('삭제'),
              ),
            ],
          ),
        );
        if (yes != true) return;
        await ref.read(mealCommunityApiProvider).call('delete', {
          'id': post['id'],
        });
      }
      if (mounted) await load(reset: true);
    } catch (e) {
      if (mounted) mealSnack(context, e);
    }
  }

  Future<void> compose() async {
    try {
      if (await mealReady(context, ref)) {
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const MealComposePage()),
        );
        if (mounted) load(reset: true);
      }
    } catch (e) {
      if (mounted) mealSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentProfileProvider, (previous, next) {
      if (previous?.value != null &&
          next.value != null &&
          previous!.value!.id == next.value!.id &&
          previous.value!.displayName != next.value!.displayName) {
        Future.microtask(() {
          if (mounted) load(reset: true, preserve: true);
        });
      }
    });
    ref.listen(mealVisibilityRevisionProvider, (_, _) {
      Future.microtask(() {
        if (mounted) load(reset: true);
      });
    });
    ref.listen(authStateProvider, (a, b) {
      generation++;
      posts = [];
      Future.microtask(() => load(reset: true));
      Future.microtask(welcomeSchool);
    });
    final canModerate = ref.watch(analyticsAdminProvider).asData?.value == true;
    return Scaffold(
      appBar: AppBar(
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppTokens.textPrimary,
        ),
        title: Text(scope == 'mine' ? '내 급식 자랑' : '급식 자랑'),
        actions: [
          PopupMenuButton<String>(
            tooltip: '급식 자랑 메뉴',
            icon: const Icon(Icons.more_horiz),
            color: AppTokens.surface,
            shape: mealMenuShape,
            onSelected: (value) {
              if (value == 'moderate') {
                if (canModerate) context.push('/my/admin/meals');
                return;
              }
              if (value == 'guide') {
                context.push('/my/feedback');
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => switch (value) {
                    'mine' => const MealFeedPage(initialScope: 'mine'),
                    'settings' => const MealNotificationSettingsPage(),
                    _ => const MealBlocksPage(),
                  },
                ),
              );
            },
            itemBuilder: (_) => [
              if (canModerate)
                const PopupMenuItem(value: 'moderate', child: Text('급식 자랑 관리')),
              const PopupMenuItem(value: 'mine', child: Text('내 게시글')),
              const PopupMenuItem(value: 'settings', child: Text('급식 알림 설정')),
              const PopupMenuItem(value: 'blocks', child: Text('차단 관리')),
              const PopupMenuItem(value: 'guide', child: Text('운영자에게 문의')),
            ],
          ),
        ],
      ),
      floatingActionButton: posts.isEmpty && !loading && error == null
          ? null
          : FloatingActionButton.extended(
              elevation: 0,
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: compose,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('급식 자랑하기'),
            ),
      body: RefreshIndicator(
        onRefresh: () => load(reset: true, preserve: true),
        child: ListView.builder(
          controller: scroll,
          key: PageStorageKey('meal-feed-$scope-$sort'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
          itemCount: posts.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final entry in {
                      'all': '전국',
                      'school': '우리 학교',
                    }.entries)
                      ChoiceChip(
                        showCheckmark: false,
                        selectedColor: AppTokens.primarySoft,
                        padding: EdgeInsets.zero,
                        labelStyle: const TextStyle(fontSize: 13),
                        label: Text(entry.value),
                        selected: scope == entry.key,
                        onSelected: loading
                            ? null
                            : (_) {
                                setState(() => scope = entry.key);
                                load(reset: true);
                              },
                      ),
                    PopupMenuButton<String>(
                      tooltip: sort == 'newest' ? '정렬: 최신순' : '정렬: 인기순',
                      color: AppTokens.surface,
                      surfaceTintColor: Colors.transparent,
                      elevation: 3,
                      shadowColor: const Color(0x2417233B),
                      shape: mealMenuShape,
                      initialValue: sort,
                      onSelected: loading
                          ? null
                          : (value) {
                              setState(() => sort = value);
                              load(reset: true);
                            },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'newest', child: Text('최신순')),
                        PopupMenuItem(value: 'popular', child: Text('인기순')),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 14,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              sort == 'newest' ? '최신순' : '인기순',
                              style: AppTokens.caption,
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            if (index == posts.length + 1) {
              if (schoolMissing && !loading) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 48,
                    horizontal: 16,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.school_outlined,
                        size: 40,
                        color: AppTokens.primary,
                      ),
                      const SizedBox(height: 16),
                      const Text('우리 학교 급식 사진을 모아보세요.'),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: setupSchool,
                        child: const Text('학교 설정하기'),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  if (loading) const CircularProgressIndicator(),
                  if (error != null) ...[
                    Text(mealError(error!)),
                    TextButton(
                      onPressed: () => load(reset: posts.isEmpty),
                      child: const Text('다시 시도'),
                    ),
                    if (error.toString().contains('SCHOOL_REQUIRED'))
                      TextButton(
                        onPressed: setupSchool,
                        child: const Text('학교 설정하기'),
                      ),
                    if (ref.read(authStateProvider).value?.userId == null)
                      TextButton(
                        onPressed: () => context.push('/auth'),
                        child: const Text('로그인'),
                      ),
                  ],
                  if (!loading && error == null && posts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 64,
                      ),
                      child: Column(
                        children: [
                          const CircleAvatar(
                            radius: 36,
                            backgroundColor: AppTokens.primarySoft,
                            child: Icon(
                              Icons.restaurant_outlined,
                              size: 32,
                              color: AppTokens.primary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('오늘의 첫 급식 자랑', style: AppTokens.sectionTitle),
                          const SizedBox(height: 8),
                          const Text(
                            '맛있는 한 끼, 사진으로 나눠 볼까요?',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: compose,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: const Text('첫 사진 올리기'),
                          ),
                        ],
                      ),
                    ),
                  if (!loading && more && posts.isNotEmpty)
                    TextButton(onPressed: load, child: const Text('더 보기')),
                ],
              );
            }
            final post = posts[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: MealPostCard(
                post,
                onTap: () => openPost(post),
                onMenu: (action) => postMenu(post, action),
              ),
            );
          },
        ),
      ),
    );
  }
}

class MealDraftPhoto {
  MealDraftPhoto(this.bytes) : id = const Uuid().v4();
  final Uint8List bytes;
  final String id;
  bool uploaded = false;
}

class MealComposePage extends ConsumerStatefulWidget {
  const MealComposePage({this.post, super.key});
  final MealJson? post;
  @override
  ConsumerState<MealComposePage> createState() => _MealComposeState();
}

class _MealComposeState extends ConsumerState<MealComposePage> {
  late final text = TextEditingController(
    text: widget.post?['body'] as String? ?? '',
  );
  final photos = <MealDraftPhoto>[];
  late final existing = List<MealJson>.from(
    (widget.post?['images'] as List? ?? []).map(
      (e) => Map<String, dynamic>.from(e as Map),
    ),
  );
  final id = const Uuid().v4();
  bool busy = false;
  int maxImages = 3;
  bool needsRules = false;
  String? owner;
  @override
  void initState() {
    super.initState();
    // A restored edit can mount before the auth stream emits its first value.
    owner =
        (widget.post?['author_id'] as String?) ??
        ref.read(authStateProvider).value?.userId;
    Future.microtask(() async {
      try {
        final p = await ref.read(mealCommunityApiProvider).call('policy');
        if (mounted) {
          setState(() {
            maxImages = p['max_images'] as int;
            needsRules = p['accepted'] != true;
          });
        }
      } catch (e) {
        if (mounted) mealSnack(context, e);
      }
    });
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> pick(
    ImageSource source, {
    int? replace,
    int? replaceExisting,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final bytes = await ref.read(mealPhotoPickerProvider).pick(source);
      if (!mounted || owner != ref.read(authStateProvider).value?.userId) {
        return;
      }
      if (bytes != null) {
        setState(() {
          if (replace != null) {
            photos[replace] = MealDraftPhoto(bytes);
          } else if (replaceExisting != null) {
            existing.removeAt(replaceExisting);
            photos.add(MealDraftPhoto(bytes));
          } else if (photos.length + existing.length < maxImages) {
            photos.add(MealDraftPhoto(bytes));
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FormatException
                  ? '사진을 처리할 수 없어요. 다른 사진을 선택해 주세요.'
                  : '사진을 불러올 수 없어요. 사진 접근 권한을 확인해 주세요.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy) return;
    if (existing.isEmpty && photos.isEmpty) return;
    dismissKeyboard();
    setState(() => busy = true);
    try {
      final api = ref.read(mealCommunityApiProvider);
      if (owner != ref.read(authStateProvider).value?.userId) {
        throw const SignedOutException();
      }
      if (!await mealReady(
        context,
        ref,
        agree: needsRules,
        showRules: () => setState(() => needsRules = true),
      )) {
        return;
      }
      if (!mounted) return;
      setState(() => needsRules = false);
      for (final photo in photos) {
        if (!photo.uploaded) {
          await api.upload(photo.id, photo.bytes);
          photo.uploaded = true;
        }
      }
      await api.call(widget.post == null ? 'create' : 'edit', {
        'id': widget.post?['id'] ?? id,
        'body': text.text.replaceAll('\r\n', '\n').trim(),
        'images': [...existing.map((e) => e['id']), ...photos.map((p) => p.id)],
      });
      if (mounted) {
        if (widget.post == null) {
          UsageActions.record(context, AnalyticsEvents.mealPostCreate);
        }
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('등록했어요.')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) mealSnack(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final school = ref.watch(schoolSelectionProvider).value;
    ref.listen(authStateProvider, (a, b) {
      if (b.isLoading) return;
      if (owner == null && photos.isEmpty && text.text.isEmpty) {
        owner = b.value?.userId;
        return;
      }
      if (b.value?.userId != owner && mounted) Navigator.pop(context);
    });
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && keyboardOpen) dismissKeyboard();
      },
      child: Scaffold(
        appBar: AppBar(
          titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppTokens.textPrimary,
          ),
          title: Text(widget.post == null ? '급식 자랑하기' : '게시글 수정'),
          actions: [
            if (keyboardOpen)
              TextFieldTapRegion(
                child: IconButton(
                  tooltip: '키보드 내리기',
                  onPressed: dismissKeyboard,
                  icon: const Icon(Icons.keyboard_hide_outlined),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${profile?.displayName ?? ''} · ${widget.post?['school_name'] ?? school?.name ?? ''}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final image in existing)
                    MealPhotoEditor(
                      enabled: !busy,
                      onReplace: () => pick(
                        ImageSource.gallery,
                        replaceExisting: existing.indexOf(image),
                      ),
                      onDelete: () => setState(() => existing.remove(image)),
                      child: SizedBox(
                        width: 140,
                        height: 140,
                        child: MealPhoto('${image['id']}', feed: true),
                      ),
                    ),
                  for (var i = 0; i < photos.length; i++)
                    MealPhotoEditor(
                      enabled: !busy,
                      onReplace: () => pick(ImageSource.gallery, replace: i),
                      onDelete: () => setState(() => photos.removeAt(i)),
                      child: SizedBox(
                        width: 140,
                        child: Image.memory(
                          photos[i].bytes,
                          height: 140,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                ],
              ),
              if (photos.length + existing.length < maxImages)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => pick(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('촬영'),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => pick(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        '사진 선택 (${photos.length + existing.length}/$maxImages)',
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 32),
              TextField(
                controller: text,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                onTapUpOutside: (_) => FocusScope.of(context).unfocus(),
                // Keep the remaining lines, counter and post button above the IME.
                scrollPadding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  100 + MediaQuery.textScalerOf(context).scale(64),
                ),
                enabled: !busy,
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) {
                      final hint =
                          currentLength >= 180 && text.text.contains('\n');
                      return Text(
                        '${hint ? "줄바꿈 포함 · " : ""}$currentLength/$maxLength',
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.bodySmall,
                      );
                    },
                maxLength: 200,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: '오늘 급식은 어땠나요? (선택)',
                ),
              ),
              const SizedBox(height: 16),
              if (needsRules) _mealRules,
              FilledButton(
                onPressed: busy || existing.isEmpty && photos.isEmpty
                    ? null
                    : save,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      busy
                          ? '사진을 올리는 중…'
                          : needsRules
                          ? '동의하고 게시하기'
                          : widget.post == null
                          ? '게시하기'
                          : '수정 저장',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('얼굴·개인정보가 없는 급식 사진을 올려 주세요.', style: AppTokens.caption),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> mealReport(
  BuildContext context,
  WidgetRef ref,
  String id, {
  bool comment = false,
}) async {
  final reason = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('어떤 문제가 있나요?'),
            ),
            for (final e in mealReportReasons.entries)
              ListTile(
                title: Text(e.value),
                onTap: () => Navigator.pop(c, e.key),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null) return;
  await ref.read(mealCommunityApiProvider).call(
    comment ? 'report_comment' : 'report',
    {'id': id, 'reason': reason},
  );
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('신고가 접수됐어요. 관리자가 확인할게요.')));
  }
}

class MealDetailPage extends ConsumerStatefulWidget {
  const MealDetailPage({required this.id, this.moderation = false, super.key});
  final String id;
  final bool moderation;
  @override
  ConsumerState<MealDetailPage> createState() => _MealDetailState();
}

class _MealDetailState extends ConsumerState<MealDetailPage> {
  int generation = 0;
  MealJson? post;
  List<MealJson> comments = [];
  Object? error;
  bool loading = true, busy = false, more = true;
  bool needsRules = false;
  bool checkedRules = false;
  Future<void> checkCommentRules() async {
    final user = ref.read(authStateProvider).value?.userId;
    if (user == null || checkedRules || busy) return;
    checkedRules = true;
    try {
      final policy = await ref.read(mealCommunityApiProvider).call('policy');
      if (mounted &&
          !busy &&
          ref.read(authStateProvider).value?.userId == user) {
        setState(() => needsRules = policy['accepted'] != true);
      }
    } catch (_) {
      // Submission checks policy again before any write.
      checkedRules = false;
    }
  }

  final input = TextEditingController();
  String requestId = const Uuid().v4();
  @override
  void initState() {
    super.initState();
    Future.microtask(load);
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> load({bool next = false}) async {
    if (!mounted) return;
    final g = ++generation;
    try {
      final api = ref.read(mealCommunityApiProvider);
      final p = await api.call('detail', {
        'id': widget.id,
        'moderation': widget.moderation,
      });
      final rows = await api.call('comments', {
        'id': widget.id,
        'offset': next ? comments.length : 0,
        'moderation': widget.moderation,
      }) as List;
      if (!mounted || g != generation) return;
      setState(() {
        post = Map<String, dynamic>.from(p as Map);
        if (!next) comments = [];
        comments.addAll(rows.map((r) => Map<String, dynamic>.from(r as Map)));
        more = rows.length == 20;
        error = null;
      });
    } catch (e) {
      if (mounted && g == generation) setState(() => error = e);
    } finally {
      if (mounted && g == generation) setState(() => loading = false);
    }
  }

  Future<void> operation(Future<void> Function() fn) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await fn();
      if (mounted) ref.invalidate(notificationCenterProvider);
    } catch (e) {
      if (mounted) mealSnack(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> menu(String action) async {
    await operation(() async {
      final api = ref.read(mealCommunityApiProvider);
      if (action == 'edit') {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => MealComposePage(post: post)),
        );
        await load();
      } else if (action == 'report') {
        await mealReport(context, ref, widget.id);
      } else if (action == 'block') {
        await mealSetBlock(ref, post!['author_id'] as String, true);
        if (mounted) Navigator.pop(context);
      } else if (action == 'delete') {
        final yes = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('게시글을 삭제할까요?'),
            content: const Text('사진과 댓글도 함께 삭제돼요.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('삭제'),
              ),
            ],
          ),
        );
        if (yes == true) {
          await api.call('delete', {'id': widget.id});
          if (mounted) Navigator.pop(context);
        }
      }
    });
  }

  Future<void> commentAction(MealJson c, String action) async => operation(
    () async {
      final api = ref.read(mealCommunityApiProvider);
      if (action == 'report') {
        await mealReport(context, ref, c['id'] as String, comment: true);
        return;
      } else if (action == 'block') {
        await mealSetBlock(ref, c['author_id'] as String, true);
      } else if (action == 'delete') {
        await api.call('delete_comment', {'id': c['id']});
      } else if (action == 'edit') {
        final controller = TextEditingController(text: c['body'] as String);
        final text = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('댓글 수정'),
            content: TextField(
              controller: controller,
              maxLength: 300,
              maxLines: 4,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, controller.text),
                child: const Text('저장'),
              ),
            ],
          ),
        );
        if (text != null) {
          await api.call('edit_comment', {'id': c['id'], 'body': text.trim()});
        }
      }
      await load();
    },
  );
  @override
  Widget build(BuildContext context) {
    ref.listen(currentProfileProvider, (previous, next) {
      if (previous?.value != null &&
          next.value != null &&
          previous!.value!.id == next.value!.id &&
          previous.value!.displayName != next.value!.displayName) {
        Future.microtask(() {
          if (mounted) load();
        });
      }
    });
    ref.listen(mealVisibilityRevisionProvider, (_, _) {
      generation++;
      setState(() {
        post = null;
        comments = [];
        loading = true;
      });
      Future.microtask(load);
    });
    ref.listen(authStateProvider, (a, b) {
      if (a?.value?.userId != b.value?.userId) {
        generation++;
        loading = true;
        input.clear();
        needsRules = false;
        checkedRules = false;
        comments = [];
        post = null;
        Future.microtask(load);
      }
    });
    return Scaffold(
      appBar: AppBar(
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppTokens.textPrimary,
        ),
        title: const Text('급식 자랑'),
        actions: [
          if (post != null)
            PopupMenuButton<String>(
              color: AppTokens.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 3,
              shadowColor: const Color(0x2417233B),
              shape: mealMenuShape,
              key: const Key('meal-post-menu'),
              enabled: !busy,
              onSelected: menu,
              itemBuilder: (_) => [
                if (post!['mine'] == true) ...[
                  const PopupMenuItem(value: 'edit', child: Text('수정')),
                  const PopupMenuItem(value: 'delete', child: Text('삭제')),
                ] else ...[
                  const PopupMenuItem(value: 'report', child: Text('신고')),
                  const PopupMenuItem(value: 'block', child: Text('사용자 차단')),
                ],
              ],
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mealError(error!)),
                  TextButton(onPressed: load, child: const Text('다시 시도')),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      MealPostCard(
                        post!,
                        detail: true,
                        moderation: widget.moderation,
                      ),
                      const SizedBox(height: 32),
                      Text(
                        '댓글',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      if (comments.isEmpty) const Text('첫 댓글을 남겨 보세요.'),
                      for (final c in comments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MealAvatar('${c['nickname']}', size: 32),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${c['nickname']}${c['is_author'] == true ? ' · 작성자' : ''}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${c['school_name']} · ${mealTime(c['created_at'])}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    color: AppTokens.surface,
                                    surfaceTintColor: Colors.transparent,
                                    elevation: 3,
                                    shadowColor: const Color(0x2417233B),
                                    shape: mealMenuShape,
                                    enabled: !busy,
                                    onSelected: (a) => commentAction(c, a),
                                    itemBuilder: (_) => [
                                      if (c['mine'] == true) ...[
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('수정'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('삭제'),
                                        ),
                                      ] else ...[
                                        const PopupMenuItem(
                                          value: 'report',
                                          child: Text('신고'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'block',
                                          child: Text('사용자 차단'),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.only(left: 42),
                                child: Text(
                                  c['body'] as String,
                                  style: const TextStyle(height: 1.5),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 42),
                                child: MealLike(
                                  userId: ref
                                      .watch(authStateProvider)
                                      .value
                                      ?.userId,
                                  key: ValueKey(
                                    'comment-${c['id']}-${ref.watch(authStateProvider).value?.userId}',
                                  ),
                                  liked: c['liked'] == true,
                                  count: (c['likes'] as num).toInt(),
                                  change: (v) =>
                                      ref.read(mealCommunityApiProvider).call(
                                        'comment_like',
                                        {'id': c['id'], 'value': v},
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (more)
                        TextButton(
                          onPressed: () => load(next: true),
                          child: const Text('댓글 더 보기'),
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppTokens.surface,
                      border: Border(
                        top: BorderSide(color: AppTokens.groupBorder),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (needsRules) _mealRules,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: input,
                                onTap: checkCommentRules,
                                maxLength: 300,
                                maxLines: 4,
                                minLines: 1,
                                enabled: !busy,
                                buildCounter:
                                    (
                                      _, {
                                      required currentLength,
                                      required isFocused,
                                      maxLength,
                                    }) => currentLength >= 270
                                    ? Text(
                                        '$currentLength/300',
                                        style: AppTokens.caption,
                                      )
                                    : null,
                                decoration: const InputDecoration(
                                  hintText: '댓글을 남겨 주세요',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () => operation(() async {
                                      if (input.text.trim().isEmpty) return;
                                      if (!await mealReady(
                                        context,
                                        ref,
                                        agree: needsRules,
                                        showRules: () =>
                                            setState(() => needsRules = true),
                                      )) {
                                        return;
                                      }
                                      if (!mounted) return;
                                      setState(() => needsRules = false);
                                      await ref
                                          .read(mealCommunityApiProvider)
                                          .call('comment', {
                                            'id': widget.id,
                                            'request_id': requestId,
                                            'body': input.text.trim(),
                                          });
                                      if (context.mounted) {
                                        UsageActions.record(
                                          context,
                                          AnalyticsEvents.mealCommentCreate,
                                        );
                                      }
                                      generation++;
                                      loading = true;
                                      input.clear();
                                      requestId = const Uuid().v4();
                                      await load();
                                    }),
                              child: Text(needsRules ? '동의 후 등록' : '등록'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class MealBlocksPage extends ConsumerStatefulWidget {
  const MealBlocksPage({super.key});
  @override
  ConsumerState<MealBlocksPage> createState() => _MealBlocksState();
}

class _MealBlocksState extends ConsumerState<MealBlocksPage> {
  late Future<dynamic> data;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    data = ref.read(mealCommunityApiProvider).call('blocks');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (_, _) {
      setState(() => data = ref.read(mealCommunityApiProvider).call('blocks'));
    });
    return Scaffold(
      appBar: AppBar(
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppTokens.textPrimary,
        ),
        title: const Text('차단한 사용자'),
      ),
      body: FutureBuilder(
        future: data,
        builder: (c, s) {
          if (s.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mealError(s.error!)),
                  TextButton(
                    onPressed: () => setState(
                      () => data = ref
                          .read(mealCommunityApiProvider)
                          .call('blocks'),
                    ),
                    child: const Text('다시 시도'),
                  ),
                ],
              ),
            );
          }
          if (s.connectionState == ConnectionState.waiting || !s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = s.data as List;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (rows.isEmpty) const Text('차단한 사용자가 없어요.'),
              for (final r in rows)
                ListTile(
                  title: Text(r['nickname'] as String),
                  trailing: TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setState(() => busy = true);
                            try {
                              await mealSetBlock(ref, r['id'] as String, false);
                              if (mounted) {
                                setState(
                                  () => data = ref
                                      .read(mealCommunityApiProvider)
                                      .call('blocks'),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) mealSnack(context, e);
                            } finally {
                              if (mounted) setState(() => busy = false);
                            }
                          },
                    child: const Text('차단 해제'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class MealAdminPage extends ConsumerStatefulWidget {
  const MealAdminPage({super.key});
  @override
  ConsumerState<MealAdminPage> createState() => _MealAdminState();
}

class _MealAdminState extends ConsumerState<MealAdminPage> {
  late Future<dynamic> data;
  bool busy = false;
  int offset = 0;
  String query = '', school = '', state = 'all';
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    data = ref.read(mealCommunityApiProvider).call('admin_queue', {
      'query': query,
      'school': school,
      'state': state,
      'offset': offset,
    });
  }

  Future<void> act(String action, MealJson args) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref.read(mealCommunityApiProvider).call(action, args);
      if (mounted) setState(reload);
    } catch (e) {
      if (mounted) mealSnack(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppTokens.textPrimary,
      ),
      title: const Text('급식 자랑 관리'),
    ),
    body: FutureBuilder(
      future: data,
      builder: (context, s) {
        if (s.hasError) return Center(child: Text(mealError(s.error!)));
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final d = s.data as Map;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('게시글 관리', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                labelText: '내용·닉네임 검색',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => query = value,
              onSubmitted: (_) => setState(() {
                offset = 0;
                reload();
              }),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(labelText: '학교 이름'),
                    onChanged: (value) => school = value,
                    onSubmitted: (_) => setState(() {
                      offset = 0;
                      reload();
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => setState(() {
                    offset = 0;
                    reload();
                  }),
                  child: const Text('검색'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in const {
                  'all': '전체',
                  'published': '공개',
                  'hidden': '숨김',
                }.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: state == entry.key,
                    onSelected: (_) => setState(() {
                      state = entry.key;
                      offset = 0;
                      reload();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if ((d['posts'] as List).isEmpty) const Text('게시글이 없어요.'),
            for (final p in (d['posts'] as List))
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MealPostCard(
                    Map<String, dynamic>.from(p as Map),
                    detail: true,
                    moderation: true,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton(
                        onPressed: busy
                            ? null
                            : () => act('moderate', {
                                'id': p['id'],
                                'decision': p['state'] == 'hidden'
                                    ? 'restore'
                                    : 'hide',
                                'expected_updated_at': p['updated_at'],
                              }),
                        child: Text(p['state'] == 'hidden' ? '숨김 해제' : '숨기기'),
                      ),
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => act('moderate', {
                                'id': p['id'],
                                'decision': 'delete',
                              }),
                        child: const Text('삭제'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            Text('신고 검토', style: Theme.of(context).textTheme.titleLarge),
            for (final r in (d['reports'] as List))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${mealReportReasons[r['reason']] ?? '기타'} · ${mealTime(r['created_at'])}',
                    ),
                    Text('${r['body']}'),
                    if (r['post_id'] != null)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => MealDetailPage(
                              id: r['post_id'] as String,
                              moderation: true,
                            ),
                          ),
                        ),
                        child: const Text('사진·내용 확인'),
                      ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => act('resolve_report', {'id': r['id']}),
                          child: const Text('신고 종결'),
                        ),
                        if (r['post_id'] != null)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => act('moderate', {
                                    'id': r['post_id'],
                                    'decision': 'hide',
                                  }),
                            child: const Text('게시글 숨김'),
                          ),

                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => act('moderate', {
                                  'id': r['post_id'] ?? r['comment_id'],
                                  'kind': r['comment_id'] == null
                                      ? 'post'
                                      : 'comment',
                                  'decision': 'delete',
                                }),
                          child: const Text('콘텐츠 삭제'),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => act('restrict', {'id': r['author_id']}),
                          child: const Text('작성자 7일 제한'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: 12,
              children: [
                if (offset > 0)
                  TextButton(
                    onPressed: () => setState(() {
                      offset = (offset - 20).clamp(0, 10000);
                      reload();
                    }),
                    child: const Text('이전'),
                  ),
                if ((d['posts'] as List).length == 20 ||
                    (d['reports'] as List).length == 20)
                  TextButton(
                    onPressed: () => setState(() {
                      offset += 20;
                      reload();
                    }),
                    child: const Text('다음'),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
