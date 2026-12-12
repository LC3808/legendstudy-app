import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../study/study_providers.dart';
import 'wrong_notes.dart';

final wrongNoteEnabledProvider = Provider<bool>(
  (_) => const bool.fromEnvironment('WRONG_NOTE_ENABLED'),
);
final wrongNoteRepositoryProvider = Provider<WrongNoteRepository?>((ref) {
  final owner = ref.watch(authStateProvider).value?.userId;
  final client = ref.watch(supabaseClientProvider);
  return owner == null || client == null
      ? null
      : SupabaseWrongNoteRepository(client);
});

class WrongNoteEntry extends ConsumerWidget {
  const WrongNoteEntry({super.key, this.attemptId, this.label = '나의 오답노트'});
  final String? attemptId;
  final String label;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(wrongNoteEnabledProvider)) {
      return const SizedBox.shrink();
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.menu_book_outlined),
      title: Text(label),
      subtitle: attemptId == null ? const Text('누적 오답과 복습 기록을 확인해요') : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(
        Uri(
          path: '/wrong-notes',
          queryParameters: attemptId == null ? null : {'attempt': attemptId!},
        ).toString(),
      ),
    );
  }
}

class WrongNoteHost extends ConsumerWidget {
  const WrongNoteHost({super.key, this.attemptId});
  final String? attemptId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(wrongNoteEnabledProvider);
    final auth = ref.watch(authStateProvider);
    final repo = ref.watch(wrongNoteRepositoryProvider);
    if (!enabled || repo == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('오답노트')),
        body: Center(
          child: Text(
            !enabled
                ? '오답노트를 준비하고 있어요.'
                : auth.isLoading
                ? '계정을 확인하고 있어요.'
                : '로그인 후 나의 오답노트를 확인할 수 있어요.',
          ),
        ),
      );
    }
    final client = ref.watch(supabaseClientProvider);
    String? currentOwner() => client?.auth.currentSession?.isExpired == false
        ? client?.auth.currentUser?.id
        : null;
    return WrongNotesPage(
      key: ValueKey('${repo.owner}:$attemptId'),
      repository: repo,
      currentOwner: currentOwner,
      sessionChanges: ref.watch(studyControllerProvider),
      initialFilter: WrongNoteFilter(attemptId: attemptId),
      openOriginal: (n) async {
        final owner = repo.owner;
        if (client == null || owner != currentOwner()) {
          return;
        }
        try {
          String? exam = n.examId;
          if (exam == null) {
            final r = await client
                .from('exam_subjects')
                .select('content_item_id')
                .eq('id', n.examSubjectId)
                .maybeSingle();
            exam = r?['content_item_id'] as String?;
          }
          if (exam == null) {
            throw StateError('NO_SOURCE');
          }
          final row = await client
              .from('content_items')
              .select('slug')
              .eq('id', exam)
              .eq('is_active', true)
              .maybeSingle();
          if (!context.mounted || owner != currentOwner()) {
            return;
          }
          if (row == null) {
            throw StateError('NO_SOURCE');
          }
          await context.push(
            '/materials/${Uri.encodeComponent(row['slug'] as String)}',
          );
        } catch (_) {
          if (context.mounted && owner == currentOwner()) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('원본 자료를 연결하지 못했어요. 잠시 후 다시 시도해 주세요.'),
              ),
            );
          }
        }
      },
    );
  }
}
