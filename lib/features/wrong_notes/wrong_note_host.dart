import '../resources/data/supabase_resource_repository.dart';
import '../resources/data/trusted_resolver_client.dart';
import '../resources/domain/content_resource.dart';
import '../resources/presentation/pdf_viewer_page.dart';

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
    if (attemptId != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            foregroundColor: Theme.of(context).colorScheme.primary,
            side: BorderSide(color: Theme.of(context).colorScheme.primary),
          ),
          onPressed: () => context.push(
            Uri(
              path: '/wrong-notes',
              queryParameters: {'attempt': attemptId!},
            ).toString(),
          ),
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(label),
        ),
      );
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
            throw const _MissingPaper();
          }
          final key = await client
              .from('mock_exam_scoring_availability_v3')
              .select(
                'answer_key_version_id,exam_subject_id,paper_variant,question_count',
              )
              .eq('answer_key_version_id', n.keyId)
              .eq('exam_subject_id', n.examSubjectId)
              .eq('paper_variant', n.variant)
              .maybeSingle();
          if (!context.mounted || owner != currentOwner()) {
            return;
          }
          if (key == null || !validPaperKey(n, key)) {
            throw const _MissingPaper();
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
            throw const _MissingPaper();
          }
          final resources = await SupabaseResourceRepository(client)
              .fetchForContent(exam);
          if (!context.mounted || owner != currentOwner()) return;
          final paper = questionPaper(n, exam, resources);
          if (paper == null) throw const _MissingPaper();
          final temporary = resolverCapable(paper);
          final uri = temporary
              ? await ref.read(trustedResolverProvider).resolve(paper.id)
              : paper.openUri;
          if (!context.mounted || owner != currentOwner()) return;
          if (uri == null) throw StateError('DELIVERY');
          final slug = row['slug'] as String;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PdfViewerPage(
                args: PdfViewerRouteArgs(
                  fromWrongNote: true,
                  title: '${n.subject} · ${n.number}번',
                  resourceId: paper.id,
                  contentSlug: slug,
                  resourceType: 'question',
                  ephemeral: temporary,
                  resolverResourceId: temporary ? paper.id : null,
                  pageHint: paperPage(n, paper.id),
                  delivery: ResourceDelivery(
                    kind: ResourceDeliveryKind.externalFile,
                    uri: uri,
                    label: '문제 보기',
                    description: '',
                  ),
                ),
              ),
            ),
          );
        } on _MissingPaper {
          if (context.mounted && owner == currentOwner()) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('시험지 준비 중')));
          }
        } catch (_) {
          if (context.mounted && owner == currentOwner()) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('시험지를 불러오지 못했어요. 다시 시도해 주세요.')),
            );
          }
        }
      },
    );
  }
}

bool validPaperKey(WrongNote note, Map<String, dynamic> key) =>
    key['answer_key_version_id'] == note.keyId &&
    key['exam_subject_id'] == note.examSubjectId &&
    key['paper_variant'] == note.variant &&
    key['question_count'] is int &&
    note.number > 0 &&
    note.number <= (key['question_count'] as int);

class _MissingPaper implements Exception {
  const _MissingPaper();
}

// The occurrence, not the taxonomy subject, distinguishes elective papers.
ContentResource? questionPaper(
  WrongNote note,
  String exam,
  List<ContentResource> resources,
) {
  if (note.keyId.isEmpty ||
      note.number < 1 ||
      note.examSubjectId.isEmpty ||
      note.variant.isEmpty ||
      (note.examId != null && note.examId != exam)) {
    return null;
  }
  final matches = resources.where(
    (r) =>
        r.resourceType == 'question' &&
        r.examSubjectId == note.examSubjectId &&
        r.contentItemId == exam,
  );
  if (matches.length != 1) return null;
  final paper = matches.single;
  final title = '${paper.title} ${paper.sourceLabel ?? ''}';
  if (RegExp('정답|해설|답안').hasMatch(title)) return null;
  for (final v in ['홀수형', '짝수형']) {
    if (note.variant.contains(v) != title.contains(v)) return null;
  }
  for (final options in [
    const ['미적분', '기하', '확률과통계'],
    const ['언어와매체', '화법과작문'],
  ]) {
    final variant = note.variant.replaceAll(' ', '');
    final label = title
        .replaceAll(' ', '')
        .replaceAll('언매', '언어와매체')
        .replaceAll('화작', '화법과작문')
        .replaceAll('확통', '확률과통계');
    if (options.any(variant.contains) &&
        options.any((s) => label.contains(s) && !variant.contains(s))) {
      return null;
    }
  }
  if (!resolverCapable(paper) &&
      !(paper.isPdf &&
          paper.openUri?.scheme == 'https' &&
          resolveResourceDelivery(paper, '').kind ==
              ResourceDeliveryKind.externalFile)) {
    return null;
  }
  return paper;
}

// Public PDF pages only (one-based). Never ship review assets or signed links.
(String, int)? paperPage(WrongNote note, String resourceId) {
  final result = switch ((note.keyId, resourceId, note.variant)) {
    (
      '6749fcb9-6fa3-5a3b-9741-b1c8e4b3b679',
      'b69613e5-d099-5c23-8722-2e828ce8d405',
      '공통',
    ) =>
      (
        '99dbae411254496c2f8bb1505f04d9e7585d1232d3cc9c1c9e4b6eafaa37a5de',
        <int, int>{1: 1, 2: 1, 3: 1, 4: 1}[note.number],
      ),
    (
      'c71f4d87-36a9-5928-828d-8e658109daa6',
      '24637b2e-4768-5b45-91cf-6b9d0ae4360a',
      '언어와 매체 · 공통',
    ) =>
      (
        '729f0b7fb1861efbdfad62f1ba6ad71d44eb2f99472e77bc4c392812b098822b',
        <int, int>{38: 14, 39: 14, 40: 15, 41: 15, 42: 15}[note.number],
      ),
    (
      '009bc384-e241-57be-a64f-f9d23fb72ae3',
      '0b6233c5-2ec9-5fc4-b2cf-2f2c2dda1268',
      '공통',
    ) =>
      (
        'bee2501e1027b5af612215b7ed4882da4fcda13b906c79afb1c8f769ff4bccae',
        <int, int>{1: 1, 2: 1, 3: 1, 4: 1, 5: 1}[note.number],
      ),
    (
      '1f46111f-cec4-5ec3-9463-16aedefc06c3',
      'eba1473e-1a13-5f7b-b3e1-6a56a853363e',
      '미적분 · 홀수형',
    ) =>
      (
        'c5e0938d6de60d4f6bf8bb656490ffdb8968192beb8980747dd97479c6e66ab3',
        <int, int>{
          1: 1,
          2: 1,
          3: 1,
          4: 1,
          23: 9,
          24: 9,
          29: 12,
          30: 12,
        }[note.number],
      ),
    (
      '033cd045-f812-5337-a409-12f51c19912e',
      'f8d7e7d3-6c0e-5f35-978f-4bad5db4cdcd',
      '공통',
    ) =>
      (
        '9da5ad2e65a6b769a32ab7c34538686c2e2f9b1ab4f01a7824db089baaa7e862',
        <int, int>{
          for (var n = 1; n <= 20; n++) n: 1 + (n - 1) ~/ 5,
        }[note.number],
      ),
    _ => null,
  };
  if (result == null || result.$2 == null) return null;
  return (result.$1, result.$2!);
}
