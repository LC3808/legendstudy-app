import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import 'meal_repository.dart';
import '../notifications/application/notification_center_controller.dart';

class MealNotificationSettingsPage extends ConsumerStatefulWidget {
  const MealNotificationSettingsPage({super.key});
  @override
  ConsumerState<MealNotificationSettingsPage> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<MealNotificationSettingsPage> {
  Map<String, dynamic>? values;
  Object? error;
  bool busy = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    Future.microtask(load);
  }

  Future<void> load() async {
    final g = ++generation;
    try {
      final result = await ref
          .read(mealCommunityApiProvider)
          .call('notification_settings');
      if (mounted && g == generation) {
        setState(() {
          values = Map<String, dynamic>.from(result as Map);
          error = null;
        });
      }
    } catch (e) {
      if (mounted && g == generation) setState(() => error = e);
    }
  }

  Future<void> save(String key, bool value) async {
    if (busy) return;
    final g = generation;
    setState(() => busy = true);
    try {
      final result = await ref.read(mealCommunityApiProvider).call(
        'notification_settings',
        {key: value},
      );
      if (mounted && g == generation) {
        setState(() => values = Map<String, dynamic>.from(result as Map));
        ref.invalidate(notificationCenterProvider);
      }
    } catch (e) {
      if (mounted && g == generation) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mealError(e))));
      }
    } finally {
      if (mounted && g == generation) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (_, __) {
      generation++;
      setState(() {
        values = null;
        error = null;
        busy = false;
      });
      Future.microtask(load);
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('급식 자랑 알림'),
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppTokens.textPrimary,
        ),
      ),
      body: error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mealError(error!)),
                  TextButton(onPressed: load, child: const Text('다시 시도')),
                ],
              ),
            )
          : values == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('앱 안 알림센터에서 알려드려요.', style: AppTokens.secondary),
                const SizedBox(height: 16),
                for (final entry in const [
                  ('enabled', '급식 알림 받기', ''),
                  ('comments', '내 게시글 댓글', '새 댓글이 달리면 알려드려요.'),
                  ('likes', '좋아요 소식', '같은 글의 좋아요는 하루 한 알림으로 모아요.'),
                  ('school', '우리 학교 새 글', '등록한 학교의 공개된 사진을 알려드려요.'),
                ])
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.$2),
                    subtitle: entry.$3.isEmpty ? null : Text(entry.$3),
                    value: values![entry.$1] == true,
                    onChanged:
                        busy ||
                            (entry.$1 != 'enabled' &&
                                values!['enabled'] != true)
                        ? null
                        : (v) => save(entry.$1, v),
                  ),
              ],
            ),
    );
  }
}
