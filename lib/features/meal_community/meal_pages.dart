import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../personal/personal_providers.dart';
import '../school/school_providers.dart';
import 'meal_repository.dart';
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

const mealGuidelines =
    '급식 사진과 이야기를 나눠요. 다른 학생의 얼굴·이름·연락처, 욕설·괴롭힘, 광고·성적인 내용은 올릴 수 없어요. 신고된 내용은 검토 후 숨기거나 삭제하며 반복 위반 시 이용이 제한돼요.';
void mealSnack(BuildContext context, Object e) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mealError(e))));
Future<bool> mealReady(BuildContext context, WidgetRef ref) async {
  if (ref.read(authStateProvider).value?.userId == null) {
    await context.push('/auth');
    return false;
  }
  final profile = await ref.read(currentProfileProvider.future);
  if (!context.mounted) return false;
  if (profile?.neisSchoolCode == null) {
    await context.push('/my/school');
    return false;
  }
  if (profile?.displayName?.trim().isNotEmpty != true) {
    await context.push('/my/edit');
    return false;
  }
  final api = ref.read(mealCommunityApiProvider);
  final policy = await api.call('policy') as Map;
  if (!context.mounted) return false;
  if (policy['accepted'] != true) {
    final agree = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('함께 지키는 급식 자랑'),
        content: const Text(mealGuidelines),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('동의하고 계속'),
          ),
        ],
      ),
    );
    if (agree != true) return false;
    await api.call('accept');
  }
  await api.prepare();
  return context.mounted;
}

String mealTime(dynamic value) {
  final d = DateTime.tryParse('$value')?.toUtc().add(const Duration(hours: 9));
  return d == null
      ? ''
      : '${d.month}.${d.day} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class MealPhoto extends ConsumerWidget {
  const MealPhoto(
    this.id, {
    this.feed = true,
    this.moderation = false,
    super.key,
  });
  final String id;
  final bool feed;
  final bool moderation;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(mealImageProvider((id: id, feed: feed, moderation: moderation)))
      .when(
        skipLoadingOnRefresh: false,
        data: (bytes) => ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 480),
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            gaplessPlayback: false,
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
      icon: Icon(
        controller.state.liked ? Icons.favorite : Icons.favorite_border,
        color: controller.state.liked ? Colors.redAccent : null,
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
    super.key,
  });
  final MealJson post;
  final bool detail;
  final bool moderation;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.all(AppTokens.space16),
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
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${post['nickname']}',
              style: AppTokens.cardTitle.copyWith(fontSize: 17),
            ),
            subtitle: Text(
              '${post['school_name']} · ${mealTime(post['created_at'])}',
            ),
            trailing: post['state'] == 'pending' ? const Text('검토 중') : null,
            onTap: onTap,
          ),
          if ((post['images'] as List).isNotEmpty)
            GestureDetector(
              onTap: onTap,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: MealPhoto(
                  '${post['images'][0]['id']}',
                  feed: !detail,
                  moderation: moderation,
                ),
              ),
            ),
          if (detail)
            for (final image in (post['images'] as List).skip(1))
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: MealPhoto(
                  '${image['id']}',
                  feed: false,
                  moderation: moderation,
                ),
              ),
          if ('${post['body']}'.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                '${post['body']}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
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
              TextButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text('${post['comments']}'),
              ),
              if (!detail && (post['images'] as List).length > 1)
                Text('사진 ${(post['images'] as List).length}장'),
            ],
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
  @override
  void initState() {
    super.initState();
    Future.microtask(() => load(reset: true));
  }

  Future<void> load({bool reset = false}) async {
    if (!mounted) return;
    final g = ++generation;
    if (reset) posts = [];
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await ref.read(mealCommunityApiProvider).call('feed', {
        'scope': scope,
        'sort': sort,
        'offset': posts.length,
      }) as List;
      if (!mounted || g != generation) return;
      setState(() {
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
    ref.listen(mealVisibilityRevisionProvider, (_, _) {
      Future.microtask(() {
        if (mounted) load(reset: true);
      });
    });
    ref.listen(authStateProvider, (a, b) {
      generation++;
      posts = [];
      Future.microtask(() => load(reset: true));
    });
    return Scaffold(
      appBar: AppBar(
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppTokens.textPrimary,
        ),
        title: Text(scope == 'mine' ? '내 급식 자랑' : '급식 자랑'),
        actions: [
          IconButton(
            tooltip: '급식 알림 설정',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const MealNotificationSettingsPage(),
              ),
            ),
          ),
          IconButton(
            tooltip: '이용 기준·문의',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (c) => SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '함께 지키는 급식 자랑',
                        style: AppTokens.sectionTitle.copyWith(fontSize: 20),
                      ),
                      const SizedBox(height: 16),
                      const Text(mealGuidelines),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(c);
                          context.push('/my/feedback');
                        },
                        child: const Text('운영자에게 문의'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          IconButton(
            tooltip: '차단 관리',
            icon: const Icon(Icons.person_off_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const MealBlocksPage()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        onPressed: compose,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('사진 자랑하기'),
      ),
      body: RefreshIndicator(
        onRefresh: () => load(reset: true),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          itemCount: posts.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final entry in {
                      'all': '전국 학교',
                      'school': '우리 학교',
                      'mine': '내 게시글',
                    }.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: scope == entry.key,
                        onSelected: loading
                            ? null
                            : (_) {
                                setState(() => scope = entry.key);
                                load(reset: true);
                              },
                      ),
                    DropdownButton<String>(
                      value: sort,
                      items: const [
                        DropdownMenuItem(value: 'newest', child: Text('최신순')),
                        DropdownMenuItem(value: 'popular', child: Text('인기순')),
                      ],
                      onChanged: loading
                          ? null
                          : (v) {
                              setState(() => sort = v!);
                              load(reset: true);
                            },
                    ),
                  ],
                ),
              );
            }
            if (index == posts.length + 1) {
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
                        onPressed: () => context.push('/my/school'),
                        child: const Text('학교 설정'),
                      ),
                    if (ref.read(authStateProvider).value?.userId == null)
                      TextButton(
                        onPressed: () => context.push('/auth'),
                        child: const Text('로그인'),
                      ),
                  ],
                  if (!loading && error == null && posts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('첫 급식 사진을 자랑해 보세요.'),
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
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => MealDetailPage(id: post['id'] as String),
                    ),
                  );
                  if (mounted) load(reset: true);
                },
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
  String? owner;
  @override
  void initState() {
    super.initState();
    owner = ref.read(authStateProvider).value?.userId;
    Future.microtask(() async {
      try {
        final p = await ref.read(mealCommunityApiProvider).call('policy');
        if (mounted) setState(() => maxImages = p['max_images'] as int);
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

  Future<void> pick(ImageSource source, {int? replace}) async {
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
          } else if (photos.length + existing.length < maxImages) {
            photos.add(MealDraftPhoto(bytes));
          }
        });
      }
    } catch (e) {
      if (mounted) mealSnack(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy) return;
    if (existing.isEmpty && photos.isEmpty) return;
    setState(() => busy = true);
    try {
      final api = ref.read(mealCommunityApiProvider);
      if (owner != ref.read(authStateProvider).value?.userId) {
        throw const SignedOutException();
      }
      if (!await mealReady(context, ref)) return;
      for (final photo in photos) {
        if (!photo.uploaded) {
          await api.upload(photo.id, photo.bytes);
          photo.uploaded = true;
        }
      }
      await api.call(widget.post == null ? 'create' : 'edit', {
        'id': widget.post?['id'] ?? id,
        'body': text.text.trim(),
        'images': [...existing.map((e) => e['id']), ...photos.map((p) => p.id)],
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('등록했어요. 확인 후 모두에게 공개돼요.')));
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
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppTokens.textPrimary,
          ),
          title: Text(widget.post == null ? '급식 사진 자랑하기' : '게시글 수정'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${profile?.displayName ?? ''} · ${widget.post?['school_name'] ?? school?.name ?? ''}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 32),
              for (final image in existing)
                Column(
                  children: [
                    MealPhoto(image['id'] as String, feed: false),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() => existing.remove(image)),
                      child: const Text('사진 삭제'),
                    ),
                  ],
                ),
              for (var i = 0; i < photos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          photos[i].bytes,
                          height: 220,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Wrap(
                        spacing: 12,
                        children: [
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => pick(ImageSource.gallery, replace: i),
                            child: const Text('사진 교체'),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() => photos.removeAt(i)),
                            child: const Text('삭제'),
                          ),
                        ],
                      ),
                    ],
                  ),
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
                enabled: !busy,
                maxLength: 200,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: '오늘 급식은 어땠나요? (선택)',
                ),
              ),
              const SizedBox(height: 16),
              const Text('급식 사진만 올려 주세요. 얼굴과 개인정보가 보이지 않는지 확인해 주세요.'),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: busy || existing.isEmpty && photos.isEmpty
                    ? null
                    : save,
                child: Text(busy ? '등록 중…' : '등록하기'),
              ),
              TextButton(
                onPressed: () => context.push('/my/feedback'),
                child: const Text('문의하기'),
              ),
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('신고했어요. 이 내용은 숨겨지고 관리자가 확인해요.')),
    );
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
        await load();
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
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${c['nickname']}${c['is_author'] == true ? ' · 작성자' : ''}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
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
                              Text(
                                '${c['school_name']} · ${mealTime(c['created_at'])}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 8),
                              Text(c['body'] as String),
                              MealLike(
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
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: input,
                          maxLength: 300,
                          maxLines: 3,
                          minLines: 1,
                          enabled: !busy,
                          decoration: const InputDecoration(
                            hintText: '따뜻한 댓글을 남겨 주세요',
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: busy
                                ? null
                                : () => operation(() async {
                                    if (input.text.trim().isEmpty) return;
                                    if (!await mealReady(context, ref)) return;
                                    await ref
                                        .read(mealCommunityApiProvider)
                                        .call('comment', {
                                          'id': widget.id,
                                          'request_id': requestId,
                                          'body': input.text.trim(),
                                        });
                                    generation++;
                                    loading = true;
                                    input.clear();
                                    requestId = const Uuid().v4();
                                    await load();
                                  }),
                            child: const Text('댓글 등록'),
                          ),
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
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    data = ref.read(mealCommunityApiProvider).call('admin_queue', {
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
            Text('공개 전 사진 검토', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            if ((d['pending'] as List).isEmpty) const Text('검토할 사진이 없어요.'),
            for (final p in (d['pending'] as List))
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
                                'decision': 'approve',
                                'expected_updated_at': p['updated_at'],
                              }),
                        child: const Text('공개 승인'),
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
                if ((d['pending'] as List).length == 20 ||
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
